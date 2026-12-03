import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_me_portugues/models/course_models.dart';
import 'package:talk_to_me_portugues/models/grammar_lab.dart';
import 'package:talk_to_me_portugues/services/content_index.dart';
import 'package:talk_to_me_portugues/services/gender_drill_service.dart';
import 'package:talk_to_me_portugues/services/speech_drill_repository.dart';

IndexVocab _v(String pt, String en) => IndexVocab('L', 0, TriText(pt, en, ''));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('gender comes from the stored article', () {
    final prompts = buildGenderPrompts(
      [
        _v('o livro', 'the book'),
        _v('a casa', 'the house'),
        _v('o gato', 'the cat'),
        _v('a mesa', 'the table'),
      ],
      lang: 'en',
      random: Random(1),
    );
    final byWord = {for (final p in prompts) p.pt: p.feminine};
    expect(byWord['livro'], isFalse);
    expect(byWord['casa'], isTrue);
    expect(prompts.every((p) => !p.pt.startsWith('o ')), isTrue);
  });

  test('gender drill skips words without an o/a article', () {
    final prompts = buildGenderPrompts(
      [
        _v('você', 'you'),
        _v('o pão', 'the bread'),
        _v('a água', 'the water'),
        _v('um carro', 'a car'),
      ],
      lang: 'en',
      random: Random(2),
    );
    expect(prompts.map((p) => p.pt), isNot(contains('você')));
    expect(prompts.map((p) => p.pt), isNot(contains('carro')));
    expect(prompts, hasLength(2));
  });

  test('gender prompts stay balanced between the two answers', () {
    final vocab = [
      for (var i = 0; i < 20; i++) _v('o item$i', 'm$i'),
      for (var i = 0; i < 20; i++) _v('a coisa$i', 'f$i'),
    ];
    final prompts = buildGenderPrompts(
      vocab,
      lang: 'en',
      count: 10,
      random: Random(3),
    );
    expect(prompts.where((p) => p.feminine), hasLength(5));
    expect(prompts.where((p) => !p.feminine), hasLength(5));
  });

  test('FalseFriendKit drops entries with no meaning', () {
    final kit = FalseFriendKit.fromJson({
      'friends': [
        {
          'pt': 'puxar',
          'looksLike': 'to push',
          'means': {'pt': 'sacar', 'en': 'pull', 'ar': 'x'},
          'note': {'pt': 'nota', 'en': 'note', 'ar': 'x'},
        },
        {
          'pt': '',
          'looksLike': 'x',
          'means': {'pt': 'x', 'en': 'x', 'ar': 'x'},
          'note': {},
        },
      ],
    });
    expect(kit.friends, hasLength(1));
  });

  test('the bundled false-friends deck is complete', () async {
    final kit = await SpeechDrillRepository.instance.loadFalseFriends();
    expect(kit.friends.length, greaterThanOrEqualTo(8));
    for (final f in kit.friends) {
      expect(f.pt.trim(), isNotEmpty);
      expect(f.looksLike.trim(), isNotEmpty);
      expect(f.means.tr('en').trim(), isNotEmpty, reason: f.pt);
      expect(f.note.tr('en').trim(), isNotEmpty, reason: f.pt);
    }
  });
}
