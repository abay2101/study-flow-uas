import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  static const String _nameKey = 'user_name';
  static const String _darkModeKey = 'is_dark_mode';
  static const String _accentColorKey = 'accent_color';
  static const String _pomodoroWorkMinutesKey = 'pomodoro_work_minutes';
  static const String _pomodoroRestMinutesKey = 'pomodoro_rest_minutes';
  static const String _pomodoroLoopCountKey = 'pomodoro_loop_count';

  // Warna biru default StudyFlow.
  static const int defaultAccentColor = 0xFF356AE6;

  Future<String> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_nameKey) ?? 'Abay';
  }

  Future<void> saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, name);
  }

  Future<bool> getDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_darkModeKey) ?? false;
  }

  Future<void> saveDarkMode(bool isDarkMode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, isDarkMode);
  }

  Future<int> getAccentColor() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_accentColorKey) ?? defaultAccentColor;
  }

  Future<void> saveAccentColor(int colorValue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_accentColorKey, colorValue);
  }

  Future<int> getPomodoroWorkMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_pomodoroWorkMinutesKey) ?? 25;
  }

  Future<void> savePomodoroWorkMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pomodoroWorkMinutesKey, minutes.clamp(0, 60).toInt());
  }

  Future<int> getPomodoroRestMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_pomodoroRestMinutesKey) ?? 5;
  }

  Future<void> savePomodoroRestMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pomodoroRestMinutesKey, minutes.clamp(0, 60).toInt());
  }

  Future<int> getPomodoroLoopCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_pomodoroLoopCountKey) ?? 0;
  }

  Future<void> savePomodoroLoopCount(int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pomodoroLoopCountKey, count.clamp(0, 10).toInt());
  }
}
