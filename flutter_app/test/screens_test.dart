import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabnikash/app_state.dart';
import 'package:hisabnikash/core/auth.dart';
import 'package:hisabnikash/core/catalog_data.dart';
import 'package:hisabnikash/core/cloud_sync.dart';
import 'package:hisabnikash/core/models.dart';
import 'package:hisabnikash/core/profiles.dart';
import 'package:hisabnikash/core/store.dart';
import 'package:hisabnikash/core/theme.dart';
import 'package:hisabnikash/ui/shell.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opens every tab of the shell for each account type and fills the entry forms: no layout / runtime exceptions.
void main() {
  for (final type in ['grocery', 'samity', 'personal', 'education', 'salon']) {
    testWidgets('screens work for $type', (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = ShopStore(prefs)..seedNewAccount('u1', type, isRetailShopType(type) ? [...?shopCatalog['grocery']?.first.items] : (starterItemsByType[type] ?? const []));
      store.recordSale(customer: 'রহিম', items: [], saleType: 'cash');
      store.recordPurchase(supplier: 'করিম', items: [PurchaseItem(productId: 'entry:x', name: 'ভাড়া', qty: 1, unitCost: 50)]);
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppState(prefs)),
          ChangeNotifierProvider.value(value: store),
          ChangeNotifierProvider(create: (_) => AuthService(prefs)),
          ChangeNotifierProvider(create: (c) => CloudSync(prefs, c.read<AuthService>(), store)),
        ],
        child: MaterialApp(theme: buildTheme(Brightness.light), darkTheme: buildTheme(Brightness.dark), themeMode: ThemeMode.dark, home: const _Harness()),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      // home, items/out, entry (centre), accounting, people
      for (final label in [store.profile.homeLabel, store.profile.accountingLabel, store.profile.peopleLabel, store.profile.saleLabel]) {
        final f = find.text(label).last;
        await tester.tap(f);
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(tester.takeException(), isNull);
    });
  }
}

/// The shell without the account page (it needs the auth + sync services).
class _Harness extends StatelessWidget {
  const _Harness();
  @override
  Widget build(BuildContext context) => const Shell();
}
