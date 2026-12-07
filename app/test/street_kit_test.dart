import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/models/street_kit.dart';
import 'package:talk_to_me_portugues/screens/street_kit_screen.dart';
import 'package:talk_to_me_portugues/services/app_state.dart';
import 'package:talk_to_me_portugues/services/street_kit_repository.dart';

Future<void> _open(
  WidgetTester tester, {
  bool emergency = false,
  String? initialCategoryId,
  Map<String, Object> prefs = const {},
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  await tester.runAsync(() async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => AppState())],
        child: MaterialApp(
          home: StreetKitScreen(
            emergencyOnly: emergency,
            initialCategoryId: initialCategoryId,
          ),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));
  });
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('street categories and emergency cards offer a speaker', (
    tester,
  ) async {
    await _open(tester);
    expect(tester.takeException(), isNull);
    // Every phrase had a save button but no way to hear it; the audio button
    // must be rendered for the normal street tabs too.
    expect(find.byIcon(Icons.volume_up), findsWidgets);
  });

  testWidgets('emergency deck offers a speaker', (tester) async {
    await _open(tester, emergency: true);
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.volume_up), findsWidgets);
  });

  testWidgets('emergency cards show the English and Arabic lines', (
    tester,
  ) async {
    await _open(tester, emergency: true);
    expect(tester.takeException(), isNull);
    expect(find.text('I need help.'), findsOneWidget);
    expect(find.text('أحتاج مساعدة.'), findsOneWidget);
  });

  testWidgets('emergency cards follow the Arabic interface language', (
    tester,
  ) async {
    await _open(tester, emergency: true, prefs: {'ui_lang': 'ar'});
    expect(tester.takeException(), isNull);
    expect(find.text('أحتاج مساعدة.'), findsOneWidget);
    expect(find.text('I need help.'), findsNothing);
  });

  test('StreetKit parses categories and separates emergency decks', () {
    final kit = StreetKit.fromJson({
      'categories': [
        {
          'id': 'survival',
          'emoji': '🚇',
          'title': {'pt': 'Metrô', 'en': 'Metro', 'ar': 'المترو'},
          'items': [
            {'pt': 'Onde compro o bilhete?', 'en': 'Where?', 'ar': 'أين؟'},
          ],
        },
        {
          'id': 'emergency',
          'emoji': '🚨',
          'emergency': true,
          'title': {'pt': 'Emergência', 'en': 'Emergency', 'ar': 'طوارئ'},
          'items': [
            {'pt': 'Preciso de ajuda.', 'en': 'Help.', 'ar': 'مساعدة.'},
          ],
        },
      ],
    });

    expect(kit.categories.length, 2);
    expect(kit.byId('survival')!.title.tr('en'), 'Metro');
    expect(kit.emergencyCategories.single.id, 'emergency');
    expect(kit.emergencyItems.single.text.pt, 'Preciso de ajuda.');
  });

  testWidgets('rental deck opens on the requested tab', (tester) async {
    await _open(tester, initialCategoryId: 'rental_call');
    expect(tester.takeException(), isNull);
    expect(find.text('Olá, bom dia / boa tarde.'), findsOneWidget);
  });

  test('the bundled street kit loads with usable content', () async {
    final kit = await StreetKitRepository.instance.load();
    expect(kit.categories, isNotEmpty);
    expect(kit.emergencyItems.length, greaterThanOrEqualTo(5));
    expect(kit.byId('survival_padaria'), isNotNull);
    expect(kit.byId('whatsapp'), isNotNull);
    expect(kit.byId('rental_call'), isNotNull);
    expect(kit.byId('rental_visit'), isNotNull);
    expect(kit.byId('rental_deal'), isNotNull);
    expect(kit.byId('rental_home'), isNotNull);
    expect(kit.byId('rental_terms'), isNotNull);
    for (final category in kit.categories) {
      expect(category.items, isNotEmpty, reason: category.id);
      for (final item in category.items) {
        expect(item.text.pt.trim(), isNotEmpty, reason: category.id);
        expect(item.text.en.trim(), isNotEmpty, reason: category.id);
        expect(item.text.ar.trim(), isNotEmpty, reason: category.id);
      }
    }
  });
}
