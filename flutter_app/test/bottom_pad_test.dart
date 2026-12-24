import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabnikash/app_state.dart';
import 'package:hisabnikash/core/auth.dart';
import 'package:hisabnikash/core/catalog_data.dart';
import 'package:hisabnikash/core/cloud_sync.dart';
import 'package:hisabnikash/core/store.dart';
import 'package:hisabnikash/core/theme.dart';
import 'package:hisabnikash/ui/shell.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The last card of every tab page must end at least 20 above the bottom nav bar, with and without a system
/// navigation bar (gesture / 3-button) under it.
void main() {
  for (final inset in [0.0, 48.0, 96.0]) {
    testWidgets('last card clears the bottom nav by 20 (system inset ${inset}dp)', (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = FakeViewPadding(bottom: inset * 3);
      tester.view.viewPadding = FakeViewPadding(bottom: inset * 3);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = ShopStore(prefs)..seedNewAccount('u1', 'personal', starterItemsByType['personal'] ?? const []);
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppState(prefs)),
          ChangeNotifierProvider.value(value: store),
          ChangeNotifierProvider(create: (_) => AuthService(prefs)),
          ChangeNotifierProvider(create: (c) => CloudSync(prefs, c.read<AuthService>(), store)),
        ],
        child: MaterialApp(theme: buildTheme(Brightness.light), home: const Shell()),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      final navHeight = tester.getSize(find.byWidgetPredicate((w) => w.runtimeType.toString() == '_Nav')).height;
      var checked = 0;
      for (final lv in tester.widgetList<ListView>(find.byType(ListView, skipOffstage: false))) {
        if (lv.scrollDirection != Axis.vertical) continue;
        final bottom = (lv.padding ?? EdgeInsets.zero).resolve(TextDirection.ltr).bottom;
        if (bottom < 100) continue; // only the tab pages (they sit under the nav bar)
        checked++;
        expect(bottom - navHeight, greaterThanOrEqualTo(20), reason: 'padding $bottom vs nav $navHeight (inset $inset)');
      }
      expect(checked, greaterThanOrEqualTo(5));
    });
  }
}
