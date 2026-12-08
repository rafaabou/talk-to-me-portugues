import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/screens/study_kit_screen.dart';
import 'package:talk_to_me_portugues/services/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pump(WidgetTester tester, {String? tab}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'ui_lang': 'en'});
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>(
          create: (_) => AppState(),
          child: MaterialApp(home: StudyKitScreen(initialTabId: tab)),
        ),
      );
      // VerbRepository parses a 2.5 MB asset; give it room in the test VM.
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    });
    await tester.pump();
  }

  testWidgets('study kit shows every module tab and the player bar', (
    tester,
  ) async {
    await pump(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Study kit'), findsOneWidget);
    expect(find.text('🃏 Flashcards'), findsOneWidget);
    expect(find.text('📚 Grammar'), findsOneWidget);
    expect(find.text('🔤 Verbs'), findsOneWidget);
    expect(find.text('🎧 Listening'), findsOneWidget);
    expect(find.text('🗣️ Speaking'), findsOneWidget);
    expect(find.text('🌎 Culture'), findsOneWidget);
    expect(find.byIcon(Icons.volume_up), findsWidgets);
    expect(find.byIcon(Icons.bookmark_add_outlined), findsWidgets);
  });

  testWidgets('study kit opens a requested tab with its cards', (tester) async {
    await pump(tester, tab: 'culture');
    expect(tester.takeException(), isNull);
    expect(find.text('Prazer em te conhecer!'), findsWidgets);
    expect(find.byIcon(Icons.volume_up), findsWidgets);
  });
}
