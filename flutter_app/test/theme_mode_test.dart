import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabnikash/app.dart';
import 'package:hisabnikash/app_state.dart';
import 'package:hisabnikash/core/auth.dart';
import 'package:hisabnikash/core/cloud_sync.dart';
import 'package:hisabnikash/core/flavor.dart';
import 'package:hisabnikash/core/store.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'shots_test.dart' show loadFonts;

void main() {
  testWidgets('with no choice made the app follows the phone theme, system bar icons included', (tester) async {
    await tester.runAsync(loadFonts); // the real fonts: the test font does not fit the signup cards
    tester.view.physicalSize = const Size(1080, 3600); // tall: the test font is wider than the real one
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = ShopStore(prefs);
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider(create: (_) => AppState(prefs)),
      ChangeNotifierProvider(create: (_) => AuthService(prefs)),
      ChangeNotifierProvider.value(value: store),
      ChangeNotifierProvider(create: (c) => CloudSync(prefs, c.read<AuthService>(), store)),
    ], child: const HisabApp()));

    for (final phone in [Brightness.light, Brightness.dark, Brightness.light]) {
      tester.platformDispatcher.platformBrightnessTestValue = phone;
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(Theme.of(tester.element(find.byType(Scaffold).first)).brightness, phone);
      final icons = phone == Brightness.light ? Brightness.dark : Brightness.light;
      expect(SystemChrome.latestStyle?.statusBarIconBrightness, icons, reason: 'phone is ${phone.name}');
    }
  });

  test('a saved theme: সমিতি জোট forgets it once, the other apps keep it', () async {
    SharedPreferences.setMockInitialValues({'hisab-nikash-theme': 'light'});
    final prefs = await SharedPreferences.getInstance();
    final first = AppState(prefs);
    expect(first.themeMode, flavor.id == 'samity' ? ThemeMode.system : ThemeMode.light);
    first.setThemeMode(ThemeMode.dark); // chosen afterwards: kept
    expect(AppState(prefs).themeMode, ThemeMode.dark);
  });
}
