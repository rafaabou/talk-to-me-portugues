import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'audio_service.dart';

class AppState extends ChangeNotifier {
  String _lang = 'en';
  double _speed = 1.0;
  int _repeat = 1;
  ThemeMode _themeMode = ThemeMode.system;
  double _zoom = 1.0;
  bool _showEnglishTranslation = false;
  bool _immersionMode = false;
  int _speakingSecondsToday = 0;
  int _speakingGoalMinutes = 10;
  String _speakingDay = '';
  String get lang => _lang;
  double get speed => _speed;
  int get repeat => _repeat;
  ThemeMode get themeMode => _themeMode;
  double get zoom => _zoom;

  /// Whether the English line is shown under every course sentence. Arabic is
  /// always shown and is not affected by this switch.
  bool get showEnglishTranslation => _showEnglishTranslation;

  /// No-English full immersion mode (feature 49). Hides English under course
  /// text and grants the 2x XP multiplier on streaks and badges.
  bool get immersionMode => _immersionMode;

  /// Net microphone speaking seconds accumulated today (feature 22).
  int get speakingSecondsToday => _speakingSecondsToday;

  /// Daily speaking target in minutes (feature 22). Default is an achievable
  /// ten minutes; the learner can lower or raise it in Settings.
  int get speakingGoalMinutes => _speakingGoalMinutes;

  AppState() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _lang = prefs.getString('ui_lang') ?? 'en';
    _speed = prefs.getDouble('ui_speed') ?? 1.0;
    _repeat = prefs.getInt('ui_repeat') ?? 1;
    // AudioService starts at 1x once; apply the stored settings on launch too,
    // otherwise a repeat count of 10 only worked until the app was restarted.
    AudioService.instance.speed = _speed;
    AudioService.instance.repeat = _repeat;
    _zoom = prefs.getDouble('ui_zoom') ?? 1.0;
    // The stored key keeps its original name so nobody's saved setting is lost
    // when the switch changed meaning from "all languages" to "English only".
    _showEnglishTranslation = prefs.getBool('ui_all_languages') ?? false;
    _immersionMode = prefs.getBool('ui_immersion') ?? false;
    _speakingGoalMinutes = prefs.getInt('speaking_goal_minutes') ?? 10;
    _speakingDay = prefs.getString('speaking_day') ?? _dayKey();
    _speakingSecondsToday = prefs.getInt('speaking_seconds_today') ?? 0;
    if (_speakingDay != _dayKey()) {
      _speakingDay = _dayKey();
      _speakingSecondsToday = 0;
      await prefs.setString('speaking_day', _speakingDay);
      await prefs.setInt('speaking_seconds_today', 0);
    }
    final theme = prefs.getString('ui_theme') ?? 'system';
    _themeMode =
        theme == 'dark'
            ? ThemeMode.dark
            : theme == 'light'
            ? ThemeMode.light
            : ThemeMode.system;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final v =
        mode == ThemeMode.dark
            ? 'dark'
            : mode == ThemeMode.light
            ? 'light'
            : 'system';
    await prefs.setString('ui_theme', v);
  }

  Future<void> setLang(String lang) async {
    _lang = lang;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ui_lang', lang);
  }

  Future<void> setSpeed(double speed) async {
    _speed = speed;
    AudioService.instance.speed = speed;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('ui_speed', speed);
  }

  Future<void> setRepeat(int repeat) async {
    _repeat = repeat;
    AudioService.instance.repeat = repeat;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('ui_repeat', repeat);
  }

  Future<void> setZoom(double zoom) async {
    _zoom = zoom.clamp(0.8, 2.5);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('ui_zoom', _zoom);
  }

  Future<void> setShowEnglishTranslation(bool value) async {
    _showEnglishTranslation = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ui_all_languages', value);
  }

  Future<void> setImmersionMode(bool value) async {
    _immersionMode = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ui_immersion', value);
  }

  Future<void> setSpeakingGoalMinutes(int minutes) async {
    final clamped = minutes.clamp(1, 120);
    _speakingGoalMinutes = clamped;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('speaking_goal_minutes', clamped);
  }

  /// Adds net microphone speaking seconds for today, rolling over at midnight.
  Future<void> addSpeakingSeconds(int seconds) async {
    if (seconds <= 0) return;
    final today = _dayKey();
    if (_speakingDay != today) {
      _speakingDay = today;
      _speakingSecondsToday = 0;
    }
    _speakingSecondsToday += seconds;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('speaking_day', _speakingDay);
    await prefs.setInt('speaking_seconds_today', _speakingSecondsToday);
  }

  static String _dayKey([DateTime? now]) {
    final d = now ?? DateTime.now();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  bool get isRtl => _lang == 'ar';
}
