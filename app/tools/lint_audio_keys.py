#!/usr/bin/env python3
"""Verify every audio key reachable from the course content has a real clip.

Matches the Dart AudioService.audioKey contract exactly:
    audioKey(text, lang) = f'{lang}_{md5(f"{lang}:{text.strip()}")[:12]}.opus'

Usage:
    python3 tools/lint_audio_keys.py assets/course [--native pt|es] [--strict]

Exit codes: 0 clean, 1 gaps found, 2 invariant broken.
"""
import hashlib
import json
import os
import sys
import glob

NATIVE_KEYS = {'pt': 'pt', 'es': 'es', 'ar': 'ar', 'en': 'en'}


def audio_key(text, lang):
    t = text.strip()
    h = hashlib.md5(f'{lang}:{t}'.encode('utf-8')).hexdigest()
    return f'{lang}_{h[:12]}.opus'


def walk_texts(level, native, lang):
    """Yield (key, source) for every text the app actually feeds to
    AudioService.playText. Mirrors the real AudioButton placements:
    vocab words/examples, grammar content, dialogue lines, reading
    text, and exercise answers/audio. Prompts and option labels are
    rendered as text only and are intentionally NOT checked."""
    def key(t, src):
        if not t:
            return None
        t = str(t)
        yield audio_key(t, lang), f'{src}:{t[:40]!r}'

    def get(v, k, d=''):
        return v.get(k, d) if isinstance(v, dict) else d

    def localized(v, src):
        """Play the native-language field when present, else the plain value."""
        if isinstance(v, dict):
            if v.get(native):
                yield from key(v[native], src)
            else:
                yield from key(v.get('en', '') or list(v.values())[0], src)
        else:
            yield from key(v, src)

    for v in level.get('vocabulary', []):
        yield from key(get(v, native), 'vocab.word')
        ex = get(v, 'example')
        if ex:
            yield from localized(ex if isinstance(ex, dict) else {'pt': ex, 'es': ex, 'ar': ex, 'en': ex}, 'vocab.example')
    for g in level.get('grammar', []):
        yield from localized(get(g, 'explanation'), 'grammar.expl')
        for ex in get(g, 'examples', []) or []:
            yield from key(get(ex, native) or ex, 'grammar.example')
    dia = get(level, 'dialogue')
    for line in (dia.get('lines') if isinstance(dia, dict) else dia) or []:
        yield from key(get(line, native), 'dialogue.line')
    rd = get(level, 'reading')
    if isinstance(rd, dict):
        for k in (f'text_{native}', native):
            yield from key(rd.get(k), 'reading.text')
    for ex in level.get('exercises', []):
        ex_type = get(ex, 'type', '')
        for k in ('audio',):
            yield from key(get(ex, k), f'exercise.{k}')
        ans = get(ex, 'answer')
        if ans and ex_type in ('listening', 'dictation', 'listening_mcq',
                               'sentence_reorder', 'writing', 'translation'):
            if '::' not in ans:
                yield from key(ans.split('/')[0], 'exercise.answer')


def assets_dir_for(root):
    """Climb from the level dir to the asset root that holds audio/ and speech/."""
    d = os.path.abspath(root)
    while d != os.path.dirname(d):
        if os.path.isdir(os.path.join(d, 'audio')) and os.path.isdir(
            os.path.join(d, 'speech')
        ):
            return d
        d = os.path.dirname(d)
    return os.path.dirname(os.path.abspath(root))


def extra_texts(root, lang):
    """Yield (key, source) for content played outside lesson JSON: speech
    drills, the street kit and culture cards."""
    app_dir = assets_dir_for(root)

    def key(t, src):
        if isinstance(t, str) and t.strip():
            yield audio_key(t, lang), f'{src}:{t[:40]!r}'

    def load(*parts):
        path = os.path.join(app_dir, *parts)
        if not os.path.exists(path):
            return {}
        with open(path, encoding='utf-8') as fh:
            return json.load(fh)

    for name, field in (('fillers', 'fillers'), ('false_friends', 'friends')):
        for entry in load('speech', f'{name}.json').get(field, []):
            yield from key(entry.get('pt'), f'speech.{name}')
    for entry in load('speech', 'reductions.json').get('reductions', []):
        yield from key(entry.get('formal'), 'speech.reduction.formal')
        yield from key(entry.get('casual'), 'speech.reduction.casual')
    for category in load('street', 'kit.json').get('categories', []):
        for entry in category.get('items', []):
            text = entry.get('text', {})
            yield from key(
                text.get(lang) if isinstance(text, dict) else text, 'street'
            )
    for path in sorted(glob.glob(os.path.join(app_dir, 'culture', '*.json'))):
        with open(path, encoding='utf-8') as fh:
            data = json.load(fh)

        def walk(node, src):
            if isinstance(node, dict):
                yield from key(node.get('phrase'), src)
                for value in node.values():
                    yield from walk(value, src)
            elif isinstance(node, list):
                for value in node:
                    yield from walk(value, src)

        yield from walk(data, 'culture')


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    strict = '--strict' in sys.argv
    native = next((a for a in args if a in NATIVE_KEYS), None)
    lang = native
    root = next((a for a in args if os.path.isdir(a)) or args, 'assets/course')
    files = sorted(glob.glob(os.path.join(root, '**', '*.json'), recursive=True))
    files = [f for f in files if os.path.basename(f) != 'index.json']
    if not files:
        print('ERROR: no level files found in', root)
        return 2
    audio_dir = os.path.join(assets_dir_for(root), 'audio')
    text_sources = []
    for f in files:
        L = json.load(open(f, encoding='utf-8'))
        # exercise pairs nest answer sentences; collect too
        text_sources.extend((f, key, src) for key, src in walk_texts(L, native, lang))
    extras = [(None, key, src) for key, src in extra_texts(root, lang)]
    total = len(text_sources) + len(extras)
    if total == 0:
        print('ERROR: no audio-able texts found in', root)
        return 2
    missing = []
    whitespace_pains = []
    for f, key, src in text_sources + extras:
        if not os.path.isfile(os.path.join(audio_dir, key)):
            missing.append((f, key, src))
    print(f'{lang}: {total} audio-able texts, {len(missing)} missing keys')
    if whitespace_pains:
        print(f'WARN: {len(whitespace_pains)} texts have edge whitespace:')
        for f, v in whitespace_pains[:5]:
            print(f'  {f}: {v!r}')
    if missing:
        print('MISSING CLIPS:')
        for f, key, src in missing[:40]:
            print(f'  {f} :: {key} :: {src}')
        return 1
    if strict and whitespace_pains:
        return 1
    print('OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())