import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabnikash/core/catalog_data.dart';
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
}
