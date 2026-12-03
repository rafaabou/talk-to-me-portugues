import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/screens/flashcard_screen.dart';
import 'package:talk_to_me_portugues/services/app_state.dart';
import 'package:talk_to_me_portugues/services/progress_service.dart';

Future<void> _open(WidgetTester tester) async {
  // A phone-sized surface: the review card, controls and footer need ~800dp.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  await tester.runAsync(() async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => AppState())],
        child: const MaterialApp(home: FlashcardScreen()),
      ),
    );
    // The deck is built from bundled assets plus stored prefs.
    await Future<void>.delayed(const Duration(milliseconds: 600));
  });
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a fresh deck replaces the loading spinner', (tester) async {
    await _open(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('/'), findsWidgets);
  });

  testWidgets('rating a card advances the deck and stores the review', (
    tester,
  ) async {
    await _open(tester);
    final counter = find.textContaining('/');
    final before = (tester.widget<Text>(counter.first)).data;
    // Reveal by tapping the card away from the audio button in the centre.
    await tester.tapAt(
      tester.getCenter(find.byType(Card)) - const Offset(0, 90),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('I know it'));
    await tester.pumpAndSettle();

    final after = (tester.widget<Text>(find.textContaining('/').first)).data;
    expect(after, isNot(before));
    final cards = await ProgressService.instance.getFsrsCards();
    expect(cards, isNotEmpty);
    expect(
      await ProgressService.instance.getFlashcardsReviewed(),
      greaterThan(0),
    );
  });
}
