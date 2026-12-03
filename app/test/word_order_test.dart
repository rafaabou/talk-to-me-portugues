import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_me_portugues/models/course_models.dart';
import 'package:talk_to_me_portugues/services/content_index.dart';
import 'package:talk_to_me_portugues/services/word_order_service.dart';

IndexVocab _v(String sentence) => IndexVocab(
  'L',
  0,
  TriText('word', 'word', ''),
  example: TriText(sentence, 'meaning', ''),
);

IndexDialogue _d(String sentence) =>
    IndexDialogue('L', TriText(sentence, 'meaning', ''));

void main() {
  test('word order keeps the original words and shuffles them', () {
    final prompts = buildWordOrderPrompts(
      [_v('Eu quero um café com leite agora'), _v('Ela mora em São Paulo')],
      [_d('Vamos almoçar juntos hoje ao meio-dia')],
      lang: 'en',
      random: Random(1),
    );
    expect(prompts, isNotEmpty);
    for (final p in prompts) {
      expect(p.words..sort(), equals([...p.answer]..sort()));
      expect(p.words, isNot(equals(p.answer)));
      expect(p.answer.length, inInclusiveRange(4, 9));
    }
  });

  test('word order skips sentences that are too short or too long', () {
    final prompts = buildWordOrderPrompts(
      [
        _v('Bom dia'),
        _v(
          'Esta é uma frase longa demais para o exercício de ordenar palavras',
        ),
      ],
      const [],
      lang: 'en',
      count: 5,
      random: Random(2),
    );
    expect(prompts, isEmpty);
  });

  test('word order respects the requested count', () {
    final prompts = buildWordOrderPrompts(
      [for (var i = 0; i < 40; i++) _v('Eu quero café número $i hoje')],
      const [],
      lang: 'en',
      count: 3,
      random: Random(3),
    );
    expect(prompts, hasLength(3));
  });
}
