import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabnikash/app_state.dart';
import 'package:hisabnikash/core/auth.dart';
import 'package:hisabnikash/core/cloud_sync.dart';
import 'package:hisabnikash/ui/shell.dart';
import 'package:hisabnikash/core/catalog_data.dart';
import 'package:hisabnikash/core/catalog_more.dart';
import 'package:hisabnikash/core/store.dart';
import 'package:hisabnikash/core/theme.dart';
import 'package:hisabnikash/pages/items_page.dart';
import 'package:hisabnikash/ui/item_art.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('item pictures follow the name, then the category', () {
    expect(itemEmoji('মিনিকেট চাল', 'চাল'), '🍚');
    expect(itemEmoji('সার্জিক্যাল মাস্ক', 'বেবি ও পার্সোনাল কেয়ার'), '😷');
    expect(itemEmoji('প্যারাসিটামল ৫০০ মিগ্রা (পাতা)', 'ব্যথা ও জ্বর'), '💊');
    expect(itemEmoji('অজানা জিনিস', ''), '📦');
  });

  testWidgets('shop items are a card grid with the add button after it; delete is in the ⋮ menu', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final s = ShopStore(await SharedPreferences.getInstance())..seedNewAccount('u1', 'grocery', starterItemsByType['grocery']!);
    await tester.pumpWidget(ChangeNotifierProvider.value(value: s, child: MaterialApp(theme: buildTheme(Brightness.dark), home: const Scaffold(body: ItemsPage()))));
    final cards = find.byType(ItemCard);
    expect(cards, findsNWidgets(s.products.length));
    expect(tester.getTopLeft(cards.at(0)).dy, tester.getTopLeft(cards.at(1)).dy); // two in a row
    expect(tester.getTopLeft(find.textContaining('যোগ').last).dy, greaterThan(tester.getBottomLeft(cards.last).dy));

    final first = s.products.first;
    await tester.tap(find.byKey(ValueKey('item-${first.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('মুছুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('মুছুন').last);
    await tester.pumpAndSettle();
    expect(s.products.any((m) => m.id == first.id), isFalse);
  });

  testWidgets('a catalog card adds with its ➕ and the stock page opens that category', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final s = ShopStore(await SharedPreferences.getInstance())..seedNewAccount('u1', 'grocery', starterItemsByType['grocery']!);
    await tester.pumpWidget(ChangeNotifierProvider.value(value: s, child: MaterialApp(theme: buildTheme(Brightness.dark), home: const Scaffold(body: ItemsPage()))));
    await tester.tap(find.text('পণ্য যোগ'));
    await tester.pumpAndSettle();
    final have = s.products.map((m) => m.name).toSet();
    final category = shopCatalog['grocery']!.first;
    await tester.tap(find.text(category.category).last);
    await tester.pumpAndSettle();
    final item = category.items.firstWhere((t) => !have.contains(t.name));
    final card = find.byKey(ValueKey('catalog-${item.id}'));
    await tester.tap(find.descendant(of: card, matching: find.byIcon(Icons.add)));
    await tester.pumpAndSettle();
    expect(s.products.where((m) => m.name == item.name).length, 1);
    expect(find.descendant(of: card, matching: find.byIcon(Icons.check)), findsOneWidget);
    await tester.tap(find.text('হয়ে গেছে'));
    await tester.pumpAndSettle();
    final shown = tester.widgetList<ItemCard>(find.byType(ItemCard)).toList();
    expect(shown.map((c) => c.category).toSet(), {category.category});
    expect(shown.map((c) => c.name), contains(item.name));
  });

  testWidgets('Clothing is the first tab in the catalog and shows clothing products in a grid', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final s = ShopStore(await SharedPreferences.getInstance())..seedNewAccount('u1', 'grocery', const []);
    await tester.pumpWidget(ChangeNotifierProvider.value(value: s, child: MaterialApp(theme: buildTheme(Brightness.dark), home: const Scaffold(body: ItemsPage()))));
    await tester.tap(find.text('পণ্য যোগ'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Clothing'), findsOneWidget);
    final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)).toList();
    expect(chips.first.selected, isTrue);
    final first = find.byKey(ValueKey('catalog-${clothingCategory.items[0].id}'));
    final second = find.byKey(ValueKey('catalog-${clothingCategory.items[1].id}'));
    expect(first, findsOneWidget);
    expect(second, findsOneWidget);
    expect(tester.getTopLeft(first).dy, tester.getTopLeft(second).dy); // two in a row
  });

  testWidgets('a swipe down on the catalog cards closes the sheet; further down it scrolls first', (tester) async {
    tester.view.physicalSize = const Size(1080, 2100);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final s = ShopStore(await SharedPreferences.getInstance())..seedNewAccount('u1', 'grocery', starterItemsByType['grocery']!);
    await tester.pumpWidget(ChangeNotifierProvider.value(value: s, child: MaterialApp(theme: buildTheme(Brightness.dark), home: const Scaffold(body: ItemsPage()))));
    await tester.scrollUntilVisible(find.text('পণ্য যোগ'), 500, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('পণ্য যোগ'));
    await tester.pumpAndSettle();
    final card = find.byKey(ValueKey('catalog-${clothingCategory.items.first.id}'));
    final middle = tester.getCenter(card);

    await tester.dragFrom(middle, const Offset(0, -300)); // scroll the cards up
    await tester.pumpAndSettle();
    await tester.dragFrom(middle, const Offset(0, 500)); // back to the top: the sheet stays
    await tester.pumpAndSettle();
    expect(find.text('হয়ে গেছে'), findsOneWidget);

    await tester.dragFrom(middle, const Offset(0, 200)); // at the top: it closes
    await tester.pumpAndSettle();
    expect(find.text('হয়ে গেছে'), findsNothing);
  });

  testWidgets('a new shop lands on an empty stock page whose add button opens the catalog', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = ShopStore(prefs)..seedNewAccount('u1', 'grocery', const [], openStock: true);
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider(create: (_) => AppState(prefs)),
      ChangeNotifierProvider.value(value: s),
      ChangeNotifierProvider(create: (_) => AuthService(prefs)),
      ChangeNotifierProvider(create: (c) => CloudSync(prefs, c.read<AuthService>(), s)),
    ], child: MaterialApp(theme: buildTheme(Brightness.dark), home: const Shell())));
    await tester.pump();
    expect(find.text('এখনো কিছু যোগ করা হয়নি।'), findsOneWidget);
    expect(find.text('ক্যাটালগ'), findsNothing);
    expect(tester.getSize(find.ancestor(of: find.text('পণ্য যোগ'), matching: find.bySubtype<FilledButton>())).width, 360 - 32);
    await tester.tap(find.text('পণ্য যোগ'));
    await tester.pumpAndSettle();
    expect(find.text('হয়ে গেছে'), findsOneWidget);
    expect(find.text('তালিকায় নেই? নিজে লিখে যোগ করুন'), findsOneWidget);
  });
}
