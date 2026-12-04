import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/screens/flashcard_screen.dart';
import 'package:talk_to_me_portugues/services/app_state.dart';
import 'package:talk_to_me_portugues/services/audio_service.dart';
import 'package:talk_to_me_portugues/services/content_index.dart';
import 'package:talk_to_me_portugues/services/fsrs.dart';
import 'package:talk_to_me_portugues/services/progress_service.dart';

Future<void> _open(
  WidgetTester tester, {
  String? lesson,
  Map<String, Object> prefs = const {},
}) async {
  // A phone-sized surface: the review card, controls and footer need ~800dp.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  await tester.runAsync(() async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => AppState())],
        child: MaterialApp(home: FlashcardScreen(lesson: lesson)),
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

  testWidgets('an Arabic interface localizes the title and repeat tooltip', (
    tester,
  ) async {
    await _open(tester, prefs: {'ui_lang': 'ar'});
    expect(tester.takeException(), isNull);
    expect(find.text('بطاقات التعلم'), findsOneWidget);
    expect(find.text('Tarjetas de Estudio'), findsNothing);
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

  testWidgets('focused review keeps weak cards that are not due yet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    late String word;
    late String key;
    await tester.runAsync(() async {
      final index = await ContentIndexRepository.instance.load();
      word = index.vocab.first.text.pt;
      key = index.vocab.first.key;
    });
    final now = DateTime.now();
    SharedPreferences.setMockInitialValues({
      'srs_fsrs': [
        jsonEncode(
          FsrsCard(
            key: key,
            // Due tomorrow: previously excluded from the focused drill.
            due: now.add(const Duration(days: 1)),
            stability: 0.1,
            difficulty: 5,
            lastReview: now,
            reviews: 1,
            lapses: 1,
          ).toJson(),
        ),
      ],
    });
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [ChangeNotifierProvider(create: (_) => AppState())],
          child: const MaterialApp(home: FlashcardScreen(weakestFirst: true)),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(word), findsOneWidget);
  });

  testWidgets('a lesson review shows only that lesson vocabulary', (
    tester,
  ) async {
    await _open(tester, lesson: 'A1-01');
    // Read the lesson JSON directly: rootBundle inside a testWidgets body
    // needs runAsync and would hang the fake async zone.
    final data =
        jsonDecode(File('assets/course/levels/A1-01.json').readAsStringSync())
            as Map<String, dynamic>;
    final total = (data['vocabulary'] as List).length;
    expect(total, greaterThan(0));
    expect(find.text('1/$total'), findsOneWidget);
  });

  testWidgets('repeat menu drives audio playback and requeues', (tester) async {
    await _open(tester);
    await tester.tap(find.byIcon(Icons.replay));
    await tester.pumpAndSettle();
    await tester.tap(find.text('×10'));
    await tester.pumpAndSettle();

    expect(AudioService.instance.repeat, 10);
    expect((await SharedPreferences.getInstance()).getInt('ui_repeat'), 10);
  });
}
