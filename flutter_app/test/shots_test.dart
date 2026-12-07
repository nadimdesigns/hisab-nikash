import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabnikash/app_state.dart';
import 'package:hisabnikash/core/auth.dart';
import 'package:hisabnikash/core/catalog_data.dart';
import 'package:hisabnikash/core/cloud_sync.dart';
import 'package:hisabnikash/core/models.dart';
import 'package:hisabnikash/core/store.dart';
import 'package:hisabnikash/core/theme.dart';
import 'package:hisabnikash/pages/login_page.dart';
import 'package:hisabnikash/ui/balance_card.dart';
import 'package:hisabnikash/ui/shell.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> loadFonts() async {
  for (final f in {'AnekBangla': ['400', '500', '600', '700', '800'], 'AnekBanglaLatin': ['400', '500', '700']}.entries) {
    final l = FontLoader(f.key);
    for (final w in f.value) {
      final file = File('assets/fonts/${f.key}-$w.ttf');
      if (file.existsSync()) l.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await l.load();
  }
}

void main() {
  testWidgets('screenshots', (tester) async {
    final out = Platform.environment['SHOTS_DIR'];
    if (out == null) return;
    await loadFonts();
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = ShopStore(prefs)..seedNewAccount('u1', 'personal', starterItemsByType['personal'] ?? const []);
    store.recordSale(customer: 'অজানা', items: [SaleItem(productId: 'entry:বেতন', name: 'বেতন', qty: 1, unitPrice: 25000)]);
    store.recordPurchase(supplier: 'করিম', items: [PurchaseItem(productId: 'entry:বাজার', name: 'বাজার', qty: 1, unitCost: 4200)]);
    final key = GlobalKey();
    Future<void> shot(String name) async {
      await tester.pump(const Duration(milliseconds: 400));
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await tester.runAsync(() => b.toImage(pixelRatio: 1));
      final data = await tester.runAsync(() => img!.toByteData(format: ui.ImageByteFormat.png));
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    }

    Widget app(Widget home) => MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AppState(prefs)),
            ChangeNotifierProvider.value(value: store),
            ChangeNotifierProvider(create: (_) => AuthService(prefs)),
            ChangeNotifierProvider(create: (c) => CloudSync(prefs, c.read<AuthService>(), store)),
          ],
          child: RepaintBoundary(key: key, child: MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(Brightness.light), home: home)),
        );
    Widget themed(ThemeMode m) => MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AppState(prefs)),
            ChangeNotifierProvider.value(value: store),
            ChangeNotifierProvider(create: (_) => AuthService(prefs)),
            ChangeNotifierProvider(create: (c) => CloudSync(prefs, c.read<AuthService>(), store)),
          ],
          child: RepaintBoundary(key: key, child: MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(Brightness.light), darkTheme: buildTheme(Brightness.dark), themeMode: m, home: const Shell())),
        );
    await tester.pumpWidget(themed(ThemeMode.light));
    await tester.tap(find.byType(BalanceCard));
    await shot('home_light');
    await tester.pumpWidget(themed(ThemeMode.dark));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await shot('home_dark');
  });
}
