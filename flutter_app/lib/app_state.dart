import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/flavor.dart';

/// The app version shown on the account page (kept in step with pubspec.yaml).
const appVersionLabel = '২.০.০ (নেটিভ)';

/// Device-wide settings (not per account): the theme.
class AppState extends ChangeNotifier {
  AppState(this._prefs) : themeMode = _read(_prefs);
  final SharedPreferences _prefs;
  ThemeMode themeMode;

  static ThemeMode _read(SharedPreferences p) {
    // সমিতি জোট stayed light on a dark phone because of a saved choice: forget it once, so the app follows the
    // phone again (owner, 2026-12-29). A choice made afterwards is kept.
    if (flavor.id == 'samity' && !(p.getBool('hisab-nikash-theme-reset') ?? false)) {
      p.remove('hisab-nikash-theme');
      p.setBool('hisab-nikash-theme-reset', true);
    }
    return switch (p.getString('hisab-nikash-theme')) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  void setThemeMode(ThemeMode m) {
    themeMode = m;
    _prefs.setString('hisab-nikash-theme', m.name);
    notifyListeners();
  }
}
