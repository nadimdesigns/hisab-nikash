import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabnikash/core/catalog_data.dart';
import 'package:hisabnikash/core/salon_menu.dart';
import 'package:hisabnikash/core/store.dart';
import 'package:hisabnikash/core/theme.dart';
import 'package:hisabnikash/pages/items_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<ShopStore> salon() async {
    SharedPreferences.setMockInitialValues({});
    return ShopStore(await SharedPreferences.getInstance())..seedNewAccount('u1', 'salon', starterItemsByType['salon']!);
  }

  test('the starting services are menu services, so none shows twice', () async {
    final tabs = salonTabs((await salon()).products);
    expect(tabs.keys, [for (final c in salonMenu) c.name]);
    expect(tabs.values.expand((e) => e).where((e) => e.product != null).length, starterItemsByType['salon']!.length - 2); // the kids' cut and hair wash are retired
  });

  test("the owner's price and own services win", () async {
    final s = await salon();
    final cut = s.products.firstWhere((p) => p.name == 'চুল কাটা / হেয়ারকাট');
    s.updateProduct(cut.id, (m) => m.sellPrice = 200);
    s.updateProduct(s.products.last.id, (m) {
      m.name = 'নিজের সেবা';
      m.category = '';
    });
    final tabs = salonTabs(s.products);
    expect(tabs['চুল কাটা']!.first.price, 200);
    expect(tabs.length, salonMenu.length); // no tab of its own
    expect(tabs['চুল কাটা']!.last.name, 'নিজের সেবা');
    expect(salonPrice('চুল কাটা / হেয়ারকাট', s.products), 200);
    expect(salonPrice('ফেড কাট', s.products), 150);
  });

  testWidgets('grid of picture cards with category pills, no search box', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = await salon();
    await tester.pumpWidget(ChangeNotifierProvider.value(value: s, child: MaterialApp(theme: buildTheme(Brightness.dark), home: const Scaffold(body: ItemsPage()))));
    expect(find.byType(TextField), findsNothing);
    expect(find.text('ফেড কাট'), findsOneWidget);
    await tester.ensureVisible(find.textContaining('ফেশিয়াল').first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('ফেশিয়াল').first);
    await tester.pumpAndSettle();
    expect(find.text('চারকোল মাস্ক'), findsOneWidget);
    // Setting a price on a menu service saves it to the account.
    await tester.tap(find.text('চারকোল মাস্ক'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('সংরক্ষণ'));
    await tester.pumpAndSettle();
    final added = s.products.firstWhere((p) => p.name == 'চারকোল মাস্ক');
    expect((added.sellPrice, added.category), (300, 'ফেশিয়াল'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the ⋮ menu of a service deletes it, also a menu service never saved', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = await salon();
    await tester.pumpWidget(ChangeNotifierProvider.value(value: s, child: MaterialApp(theme: buildTheme(Brightness.dark), home: const Scaffold(body: ItemsPage()))));
    expect(find.text('বাচ্চাদের চুল কাটা'), findsNothing);
    for (final name in ['ফেড কাট', 'চুল কাটা / হেয়ারকাট']) {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('মুছুন').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('মুছুন').last); // the confirm dialog
      await tester.pumpAndSettle();
      expect(find.text(name), findsNothing);
    }
    expect(s.hiddenServices, {'ফেড কাট', 'চুল কাটা / হেয়ারকাট'});
    expect(s.products.any((p) => p.name == 'চুল কাটা / হেয়ারকাট'), false);
    s.load('u1');
    expect(s.hiddenServices.length, 2);
    expect(tester.takeException(), isNull);
  });
}
