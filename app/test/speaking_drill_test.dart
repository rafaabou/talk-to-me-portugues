import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_me_portugues/models/course_models.dart';
import 'package:talk_to_me_portugues/services/content_index.dart';
import 'package:talk_to_me_portugues/services/speaking_drill_service.dart';

IndexDialogue _d(String pt, String en) =>
    IndexDialogue('L', TriText(pt, en, ''));

void main() {
  test('shadowing picks short multi-word dialogue lines', () {
    final prompts = buildShadowingPrompts(
      [
        _d('Bom dia!', 'Good morning!'),
        _d('Não, é fácil. Escute e repita.', 'No, it is easy. Listen.'),
        _d('x', 'one word'),
        _d('Bom dia!', 'Good morning!'),
      ],
      lang: 'en',
      random: Random(1),
    );
    final texts = prompts.map((p) => p.pt).toList();
    expect(texts, contains('Bom dia!'));
    expect(texts.where((t) => t == 'Bom dia!'), hasLength(1));
    expect(texts, isNot(contains('x')));
  });

  test('shadowing respects the requested prompt count', () {
    final prompts = buildShadowingPrompts(
      [for (var i = 0; i < 30; i++) _d('Frase número $i aqui', 'Line $i')],
      lang: 'en',
      count: 5,
    );
    expect(prompts, hasLength(5));
  });

  test('speaking seconds are floored and capped', () {
    expect(speakingSecondsFor(Duration.zero), 1);
    expect(speakingSecondsFor(const Duration(seconds: 30)), 30);
    expect(speakingSecondsFor(const Duration(minutes: 5)), 60);
  });
}
