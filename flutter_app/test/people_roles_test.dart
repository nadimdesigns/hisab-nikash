import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabnikash/app_state.dart';
import 'package:hisabnikash/core/auth.dart';
import 'package:hisabnikash/core/cloud_sync.dart';
import 'package:hisabnikash/core/models.dart';
import 'package:hisabnikash/core/roles.dart';
import 'package:hisabnikash/core/store.dart';
import 'package:hisabnikash/core/theme.dart';
import 'package:hisabnikash/pages/people_page.dart';
import 'package:hisabnikash/pages/role_people.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The shop app's people page: three pill tabs (সদস্য, কর্মচারী, সরবরাহকারী), each with its own list and add form.
void main() {
  for (final dark in [false, true]) {
    testWidgets('people tabs of the shop app (${dark ? 'dark' : 'light'})', (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = ShopStore(prefs)..seedNewAccount('u1', 'grocery', const []);
      store.recordSale(customer: 'রহিম', items: [], saleType: 'cash');
      store.recordPurchase(supplier: 'আলম', items: [PurchaseItem(productId: 'entry:x', name: 'চাল', qty: 2, unitCost: 100)]);
      store.upsertPerson(RolePerson(role: AccountRole.employee, name: 'রফিক', title: 'সেলসম্যান', phone: '01711111111'));
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppState(prefs)),
          ChangeNotifierProvider.value(value: store),
          ChangeNotifierProvider(create: (_) => AuthService(prefs)),
          ChangeNotifierProvider(create: (c) => CloudSync(prefs, c.read<AuthService>(), store)),
        ],
        child: MaterialApp(theme: buildTheme(Brightness.light), darkTheme: buildTheme(Brightness.dark), themeMode: dark ? ThemeMode.dark : ThemeMode.light, home: const Scaffold(body: PeoplePage())),
      ));
      await tester.pump(const Duration(milliseconds: 300));

      // customers tab: the customer, under the word সদস্য
      expect(find.text('সদস্য'), findsWidgets);
      expect(find.text('রহিম'), findsOneWidget);
      expect(find.text('রফিক'), findsNothing);

      await tester.tap(find.textContaining('কর্মচারী (')); // employees
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('রফিক'), findsOneWidget);
      expect(find.text('রহিম'), findsNothing);
      expect(find.text('নতুন কর্মচারী'), findsOneWidget);

      await tester.tap(find.textContaining('সরবরাহকারী (')); // suppliers
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('আলম'), findsOneWidget);
      expect(find.text('রফিক'), findsNothing);
      expect(find.text('নতুন সরবরাহকারী'), findsOneWidget);

      // add a supplier through the form
      await tester.tap(find.text('নতুন সরবরাহকারী'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.enterText(find.byType(TextField).last, 'হাসান');
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a supplier and an employee page open', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = ShopStore(prefs)..seedNewAccount('u1', 'grocery', const []);
    store.recordPurchase(supplier: 'আলম', items: [PurchaseItem(productId: 'entry:x', name: 'চাল', qty: 2, unitCost: 100)]);
    store.upsertPerson(RolePerson(role: AccountRole.employee, name: 'রফিক', title: 'সেলসম্যান'));
    Widget app(AccountRole role, String name) => ChangeNotifierProvider.value(
          value: store,
          child: MaterialApp(theme: buildTheme(Brightness.light), home: RolePersonPage(role: role, name: name)),
        );
    await tester.pumpWidget(app(AccountRole.supplier, 'আলম'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('আলম'), findsWidgets);
    expect(find.textContaining('ক্রয় (১)'), findsOneWidget);
    await tester.pumpWidget(app(AccountRole.employee, 'রফিক'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('সেলসম্যান'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
