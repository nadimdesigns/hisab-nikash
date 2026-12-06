import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app version shown on the account page (kept in step with pubspec.yaml).
const appVersionLabel = '২.০.০ (নেটিভ)';

/// Device-wide settings (not per account): the theme.
class AppState extends ChangeNotifier {
  AppState(this._prefs) : themeMode = _read(_prefs);
  final SharedPreferences _prefs;
  ThemeMode themeMode;

  static ThemeMode _read(SharedPreferences p) => switch (p.getString('hisab-nikash-theme')) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  void setThemeMode(ThemeMode m) {
    themeMode = m;
    _prefs.setString('hisab-nikash-theme', m.name);
    notifyListeners();
  }
}
