import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/models/culture_note.dart';
import 'package:talk_to_me_portugues/screens/culture_screen.dart';
import 'package:talk_to_me_portugues/services/app_state.dart';
import 'package:talk_to_me_portugues/services/culture_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('CultureKit drops incomplete notes', () {
    final kit = CultureKit.fromJson({
      'notes': [
        {
          'category': 'social',
          'title': {'pt': 'Título', 'en': 'Title', 'ar': 'عنوان'},
          'body': {'pt': 'Corpo', 'en': 'Body', 'ar': 'نص'},
        },
        {
          'category': 'social',
          'title': {'pt': '', 'en': '', 'ar': ''},
          'body': {'pt': 'Corpo', 'en': 'Body', 'ar': 'نص'},
        },
      ],
    });
    expect(kit.notes, hasLength(1));
  });

  test('the bundled culture deck is complete and trilingual', () async {
    final kit = await CultureRepository.instance.load();
    expect(kit.notes.length, greaterThanOrEqualTo(8));
    for (final n in kit.notes) {
      expect(n.title.tr('en').trim(), isNotEmpty, reason: n.title.pt);
      expect(n.body.tr('en').trim(), isNotEmpty, reason: n.title.pt);
      expect(n.body.tr('ar').trim(), isNotEmpty, reason: n.title.pt);
      expect(n.category, anyOf('social', 'culture'));
    }
  });

  testWidgets('culture screen filters between social and culture notes', (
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
          child: const MaterialApp(home: CultureScreen()),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(find.text('Culture & etiquette'), findsOneWidget);
    expect(find.text('Hugs and cheek kisses'), findsOneWidget);
    await tester.tap(find.text('Culture').first);
    await tester.pumpAndSettle();
    expect(find.text('Hugs and cheek kisses'), findsNothing);
    expect(find.text('Saudade'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
