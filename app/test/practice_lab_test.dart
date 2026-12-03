import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/screens/listening_lab_screen.dart';
import 'package:talk_to_me_portugues/screens/weak_spots_screen.dart';
import 'package:talk_to_me_portugues/services/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'ui_lang': 'en'});
    // Screens that read bundled assets need real async time, so build and
    // settle them inside runAsync before the assertions.
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>(
          create: (_) => AppState(),
          child: MaterialApp(home: child),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
  }

  testWidgets('listening lab shows both drills and connected-speech cards', (
    tester,
  ) async {
    await pump(tester, const ListeningLabScreen());
    expect(find.text('Connected speech'), findsOneWidget);
    expect(find.text('Ear training'), findsOneWidget);
    expect(find.text('Você está indo para o mercado?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('weak spots explains the empty state before any review', (
    tester,
  ) async {
    await pump(tester, const WeakSpotsScreen());
    expect(find.text('Weak spots'), findsOneWidget);
    expect(find.text('Start a focused review'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
