import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/screens/dictation_screen.dart';
import 'package:talk_to_me_portugues/services/app_state.dart';
import 'package:talk_to_me_portugues/services/sentence_listening_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('dictation matching ignores case, spacing and final punctuation', () {
    expect(
      dictationMatches(
        '  bom   DIA! vamos aprender o alfabeto ',
        'Bom dia! Vamos aprender o alfabeto.',
      ),
      isTrue,
    );
    expect(dictationMatches('bom dia', 'Boa noite.'), isFalse);
  });

  testWidgets('checking a typed answer scores it and moves on', (tester) async {
    SharedPreferences.setMockInitialValues({'ui_lang': 'pt'});
    final sentences = [
      SentencePair(
        level: 'A1',
        lesson: 'A1-01',
        pt: 'Bom dia! Vamos aprender o alfabeto.',
        en: "Good morning! Let's learn the alphabet.",
        ar: 'صباح الخير! دعونا نتعلم الأبجدية.',
      ),
      SentencePair(
        level: 'A1',
        lesson: 'A1-01',
        pt: 'Não, é fácil.',
        en: "No, it's easy.",
        ar: 'لا، إنه سهل.',
      ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>(
        create: (_) => AppState(),
        child: MaterialApp(
          home: DictationScreen(sentences: sentences, shuffle: false),
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(
      find.byType(TextField),
      'bom dia! vamos aprender o alfabeto',
    );
    await tester.tap(find.text('Verificar'));
    await tester.pump();
    expect(find.text('Correto!'), findsOneWidget);
    expect(find.text('Bom dia! Vamos aprender o alfabeto.'), findsOneWidget);

    await tester.tap(find.text('Próxima frase'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.tap(find.text('Verificar'));
    await tester.pump();
    expect(find.text('Não é isso.'), findsOneWidget);
  });
}
