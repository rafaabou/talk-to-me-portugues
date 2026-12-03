import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talk_to_me_portugues/services/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('immersion mode persists', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await Future<void>.delayed(Duration.zero);

    expect(state.immersionMode, isFalse);
    await state.setImmersionMode(true);
    expect(state.immersionMode, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('ui_immersion'), isTrue);
  });

  test('speaking seconds accumulate and persist', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await Future<void>.delayed(Duration.zero);

    await state.addSpeakingSeconds(30);
    await state.addSpeakingSeconds(15);
    expect(state.speakingSecondsToday, 45);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('speaking_seconds_today'), 45);
  });

  test('speaking goal persists and is clamped', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await Future<void>.delayed(Duration.zero);

    expect(state.speakingGoalMinutes, 10);
    await state.setSpeakingGoalMinutes(20);
    expect(state.speakingGoalMinutes, 20);
    await state.setSpeakingGoalMinutes(0);
    expect(state.speakingGoalMinutes, 1);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('speaking_goal_minutes'), 1);
  });

  test('speaking timer rolls over on a new day', () async {
    SharedPreferences.setMockInitialValues({
      'speaking_day': '2000-01-01',
      'speaking_seconds_today': 900,
    });
    final state = AppState();
    await Future<void>.delayed(Duration.zero);

    expect(state.speakingSecondsToday, 0);
    await state.addSpeakingSeconds(5);
    expect(state.speakingSecondsToday, 5);
  });
}
