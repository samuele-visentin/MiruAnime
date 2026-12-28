import 'package:miru_anime/app_theme/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  static const themeSetting = 'appTheme';
  static const anilistSetting = 'anilist';
  static const malSetting = 'mal';
  static const playerSetting = 'player';

  static Future<void> saveInt(String key, int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, value);
  }

  static Future<void> saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  static Future<bool> readBool(String key) async =>
      await _read<bool>(key) ?? false;

  /// Reads the value of an enum saved by index. The first of [values] is used if
  /// there is none, or if it no longer exists.
  static Future<T> readEnum<T extends Enum>(String key, List<T> values) async {
    final index = await _read<int>(key) ?? 0;
    return values.elementAtOrNull(index) ?? values.first;
  }

  static Future<TypeTheme> initializeTheme() =>
      readEnum(themeSetting, TypeTheme.values);

  static Future<T?> _read<T>(String key) async {
    final value = (await SharedPreferences.getInstance()).get(key);
    return value is T ? value : null;
  }
}
