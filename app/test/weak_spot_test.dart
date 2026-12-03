import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/services/weak_spot_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('records categories and ranks the most frequent first', () async {
    await WeakSpotService.instance.record('ser_estar');
    await WeakSpotService.instance.record('ser_estar');
    await WeakSpotService.instance.record('gender', weight: 1);
    await WeakSpotService.instance.record('preposition', weight: 3);

    final top = await WeakSpotService.instance.top();
    expect(top.first.key, 'preposition');
    expect(top.first.value, 3);
    expect(top[1].key, 'ser_estar');
  });

  test('unknown categories are ignored', () async {
    await WeakSpotService.instance.record('nope');
    expect(await WeakSpotService.instance.counts(), isEmpty);
  });

  test('reset clears all counters', () async {
    await WeakSpotService.instance.record('gender');
    await WeakSpotService.instance.reset();
    expect(await WeakSpotService.instance.counts(), isEmpty);
  });
}
