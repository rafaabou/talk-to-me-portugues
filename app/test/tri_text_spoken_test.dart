import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_me_portugues/models/course_models.dart';

void main() {
  test('TriText reads the optional spoken form from JSON', () {
    final t = TriText.fromJson({
      'pt': 'Você está indo para o mercado',
      'en': 'You are going to the market',
      'ar': 'أنت ذاهب إلى السوق',
      'spoken': 'Cê tá indo pro mercado',
    });
    expect(t.spoken, 'Cê tá indo pro mercado');
    expect(t.hasSpoken, isTrue);
  });

  test('TriText without spoken data stays backwards compatible', () {
    final t = TriText.fromJson({'pt': 'Olá', 'en': 'Hi', 'ar': 'مرحبا'});
    expect(t.pt, 'Olá');
    expect(t.spoken, '');
    expect(t.hasSpoken, isFalse);
  });

  test(
    'spoken identical to the formal text is not treated as a reduced form',
    () {
      expect(TriText('oi', '', '', spoken: ' oi ').hasSpoken, isFalse);
    },
  );
}
