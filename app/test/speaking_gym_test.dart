import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/screens/speaking_gym_screen.dart';
import 'package:talk_to_me_portugues/services/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('speaking gym shows the goal, shadowing and hesitation tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'ui_lang': 'en'});
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>(
          create: (_) => AppState(),
          child: const MaterialApp(home: SpeakingGymScreen()),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(find.text('Speaking gym'), findsOneWidget);
    expect(find.text('Shadowing'), findsOneWidget);
    expect(find.text('Hesitation'), findsOneWidget);
    expect(find.text("Today's speaking goal"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hesitation tab lists fillers with a save action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'ui_lang': 'en'});
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>(
          create: (_) => AppState(),
          child: const MaterialApp(home: SpeakingGymScreen()),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.tap(find.text('Hesitation'));
    await tester.pumpAndSettle();
    expect(find.text('né?'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_add_outlined), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
