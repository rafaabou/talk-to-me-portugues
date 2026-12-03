import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/services/progress_service.dart';
import 'package:talk_to_me_portugues/services/street_cards_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('capture stores the card and queues it as a due FSRS card', () async {
    final card = await StreetCardsService.instance.add(
      pt: 'E aí, mano?',
      en: 'Hey, bro',
      ar: 'مرحبا يا صاحبي',
      note: 'heard at the padaria',
    );

    expect(card.id.startsWith(StreetCardsService.idPrefix), isTrue);
    expect(card.pt, 'E aí, mano?');

    final all = await StreetCardsService.instance.all();
    expect(all.length, 1);
    expect(all.single.note, 'heard at the padaria');

    final due = await ProgressService.instance.getDueFsrsCards();
    expect(due.containsKey(card.id), isTrue);
  });

  test('remove deletes the card but leaves other cards alone', () async {
    final first = await StreetCardsService.instance.add(pt: 'primeira');
    final second = await StreetCardsService.instance.add(pt: 'segunda');

    await StreetCardsService.instance.remove(first.id);

    final all = await StreetCardsService.instance.all();
    expect(all.map((c) => c.id), [second.id]);
    expect(await StreetCardsService.instance.get(first.id), isNull);
  });

  test('capturing twice in the same millisecond keeps both cards', () async {
    final a = await StreetCardsService.instance.add(pt: 'um');
    final b = await StreetCardsService.instance.add(pt: 'dois');
    expect(a.id, isNot(b.id));
    expect((await StreetCardsService.instance.all()).length, 2);
  });
}
