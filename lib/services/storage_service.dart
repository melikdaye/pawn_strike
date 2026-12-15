import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_service.dart';

/// Persists player settings, high scores, language preference, and daily streak.
class StorageService extends ChangeNotifier {
  static const String _keyHighScore = 'kings';
  static const String _keyHighLevel = 'highest_level';
  static const String _keySound = 'sound';
  static const String _keyHaptics = 'haptics';
  static const String _keyLanguage = 'language_code';
  static const String _keyDailyDate = 'daily_completed_date';
  static const String _keyDailyStreak = 'daily_streak';
  static const String _keyTutorialSeen = 'tutorial_seen';

  SharedPreferences? _prefs;

  int _highScore = 0;
  int _highLevel = 1;
  bool _soundEnabled = true;
  bool _hapticsEnabled = true;
  String? _languageCode; // null = follow device locale ('tr' or 'en')
  String? _dailyCompletedDate;
  int _dailyStreak = 0;
  bool _tutorialSeen = false;

  int get highScore => _highScore;
  int get highLevel => _highLevel;
  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  String? get languageCode => _languageCode;
  int get dailyStreak => _dailyStreak;
  bool get tutorialSeen => _tutorialSeen;

  bool isDailyCompletedFor(String dateKey) => _dailyCompletedDate == dateKey;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _highScore = _prefs?.getInt(_keyHighScore) ?? 0;
    _highLevel = _prefs?.getInt(_keyHighLevel) ?? 1;
    _soundEnabled = _prefs?.getBool(_keySound) ?? true;
    _hapticsEnabled = _prefs?.getBool(_keyHaptics) ?? true;
    _languageCode = _prefs?.getString(_keyLanguage);
    _dailyCompletedDate = _prefs?.getString(_keyDailyDate);
    _dailyStreak = _prefs?.getInt(_keyDailyStreak) ?? 0;
    _tutorialSeen = _prefs?.getBool(_keyTutorialSeen) ?? false;

    AudioService.instance.soundEnabled = _soundEnabled;
    AudioService.instance.hapticsEnabled = _hapticsEnabled;
    notifyListeners();
  }

  Future<void> updateHighScore(int kings, int level) async {
    bool changed = false;
    if (kings > _highScore) {
      _highScore = kings;
      await _prefs?.setInt(_keyHighScore, kings);
      changed = true;
    }
    if (level > _highLevel) {
      _highLevel = level;
      await _prefs?.setInt(_keyHighLevel, level);
      changed = true;
    }
    if (changed) notifyListeners();
  }

  Future<void> setSoundEnabled(bool value) async {
    _soundEnabled = value;
    AudioService.instance.soundEnabled = value;
    await _prefs?.setBool(_keySound, value);
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    AudioService.instance.hapticsEnabled = value;
    await _prefs?.setBool(_keyHaptics, value);
    notifyListeners();
  }

  Future<void> setLanguageCode(String? code) async {
    _languageCode = code;
    if (code == null) {
      await _prefs?.remove(_keyLanguage);
    } else {
      await _prefs?.setString(_keyLanguage, code);
    }
    notifyListeners();
  }

  Future<void> markDailyCompleted(String todayKey, String yesterdayKey) async {
    if (_dailyCompletedDate == todayKey) return;
    if (_dailyCompletedDate == yesterdayKey) {
      _dailyStreak += 1;
    } else {
      _dailyStreak = 1;
    }
    _dailyCompletedDate = todayKey;
    await _prefs?.setString(_keyDailyDate, todayKey);
    await _prefs?.setInt(_keyDailyStreak, _dailyStreak);
    notifyListeners();
  }

  Future<void> markTutorialSeen() async {
    if (_tutorialSeen) return;
    _tutorialSeen = true;
    await _prefs?.setBool(_keyTutorialSeen, true);
    notifyListeners();
  }
}
