import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_me_portugues/models/street_kit.dart';
import 'package:talk_to_me_portugues/services/street_kit_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  test('the bundled street kit loads with usable content', () async {
    final kit = await StreetKitRepository.instance.load();
    expect(kit.categories, isNotEmpty);
    expect(kit.emergencyItems.length, greaterThanOrEqualTo(5));
    expect(kit.byId('survival_padaria'), isNotNull);
    expect(kit.byId('whatsapp'), isNotNull);
    for (final category in kit.categories) {
      expect(category.items, isNotEmpty, reason: category.id);
      for (final item in category.items) {
        expect(item.text.pt.trim(), isNotEmpty, reason: category.id);
      }
    }
  });
}
