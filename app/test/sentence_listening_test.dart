import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_me_portugues/services/audio_service.dart';
import 'package:talk_to_me_portugues/services/playlist_audio_controller.dart';
import 'package:talk_to_me_portugues/services/sentence_listening_service.dart';

SentencePair _pair(String pt, String en) =>
    SentencePair(level: 'A1', lesson: 'A1-01', pt: pt, en: en);

List<String> _kinds(List<PlaylistTrack> tracks) => [
  for (final track in tracks)
    track.asset.startsWith('assets/audio/en_') ? 'en' : 'pt',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled sentence list covers every level', () async {
    final all = await SentenceListeningRepository.instance.load();
    expect(all, hasLength(1803));
    for (final level in ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
      expect(sentencesForLevel(all, level), isNotEmpty, reason: level);
    }
    for (final sentence in all) {
      expect(sentence.pt.trim(), isNotEmpty);
      expect(sentence.en.trim(), isNotEmpty);
    }
  });

  test('every sentence has both Portuguese and English audio', () async {
    final all = await SentenceListeningRepository.instance.load();
    final missing = <String>[];
    for (final sentence in all) {
      for (final (lang, text) in [('pt', sentence.pt), ('en', sentence.en)]) {
        final asset = 'assets/audio/${AudioService.audioKey(text, lang)}';
        if (!File(asset).existsSync()) missing.add(asset);
      }
    }
    expect(missing, isEmpty, reason: missing.take(10).join('\n'));
  });

  test('one repeat plays English, Portuguese, English', () {
    expect(_kinds(buildSentencePlaylist([_pair('Olá', 'Hello')], repeats: 1)), [
      'en',
      'pt',
      'en',
    ]);
  });

  test('two repeats put English half-way and at the end', () {
    expect(_kinds(buildSentencePlaylist([_pair('Olá', 'Hello')], repeats: 2)), [
      'en',
      'pt',
      'en',
      'pt',
      'en',
    ]);
  });

  test('three repeats put English after the second Portuguese pass', () {
    expect(_kinds(buildSentencePlaylist([_pair('Olá', 'Hello')], repeats: 3)), [
      'en',
      'pt',
      'pt',
      'en',
      'pt',
      'en',
    ]);
  });

  test('ten repeats put English at the fifth pass and at the end', () {
    final kinds = _kinds(
      buildSentencePlaylist([_pair('Olá', 'Hello')], repeats: 10),
    );
    expect(kinds, hasLength(13));
    expect(kinds, [
      'en',
      ...List.filled(5, 'pt'),
      'en',
      ...List.filled(5, 'pt'),
      'en',
    ]);
  });

  test('each sentence keeps its own pattern', () {
    final tracks = buildSentencePlaylist([
      _pair('Olá', 'Hello'),
      _pair('Tchau', 'Bye'),
    ], repeats: 1);
    expect(tracks.map((t) => t.title), [
      'Hello',
      'Olá',
      'Hello',
      'Bye',
      'Tchau',
      'Bye',
    ]);
  });

  test('repeat count is clamped to one..ten', () {
    final one = buildSentencePlaylist([_pair('Olá', 'Hello')], repeats: 0);
    expect(one, hasLength(3));
    final ten = buildSentencePlaylist([_pair('Olá', 'Hello')], repeats: 99);
    expect(ten, hasLength(13));
  });

  test('pattern length matches the built playlist', () {
    for (final n in [1, 2, 3, 7, 10]) {
      final tracks = buildSentencePlaylist([_pair('Olá', 'Hello')], repeats: n);
      expect(tracks, hasLength(sentencePatternLength(n)), reason: '$n');
    }
  });

  test('listening resets a deck repeat and shuffle', () {
    final controller = PlaylistAudioController();
    controller.cycleRepeat();
    controller.cycleRepeat();
    controller.toggleShuffle();
    expect(controller.repeat, RepeatMode.one);
    expect(controller.shuffle, isTrue);

    controller.resetModes();
    expect(controller.repeat, RepeatMode.off);
    expect(controller.shuffle, isFalse);
  });

  test('level filter only keeps that level', () async {
    final all = await SentenceListeningRepository.instance.load();
    final a1 = sentencesForLevel(all, 'A1');
    expect(a1, hasLength(296));
    expect(a1.every((s) => s.level == 'A1'), isTrue);
    expect(sentencesForLevel(all, null), same(all));
  });
}
