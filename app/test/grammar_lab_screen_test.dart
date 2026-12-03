import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/screens/grammar_lab_screen.dart';
import 'package:talk_to_me_portugues/services/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'ui_lang': 'en'});
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>(
          create: (_) => AppState(),
          child: const MaterialApp(home: GrammarLabScreen()),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
  }

  testWidgets('grammar lab shows the gender drill and both answers', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Grammar lab'), findsOneWidget);
    expect(find.text('Gender'), findsOneWidget);
    expect(find.text('Masculine'), findsOneWidget);
    expect(find.text('Feminine'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('false friends tab lists a curated entry', (tester) async {
    await pump(tester);
    await tester.tap(find.text('False friends'));
    await tester.pumpAndSettle();
    expect(find.text('puxar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('word-order tab offers a sentence to rebuild', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Word order'));
    await tester.pumpAndSettle();
    expect(find.text('Check'), findsOneWidget);
    expect(find.byType(ActionChip), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
