import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'core/auth.dart';
import 'core/cloud_sync.dart';
import 'core/flavor.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'pages/login_page.dart';
import 'ui/shell.dart';

class HisabApp extends StatelessWidget {
  const HisabApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return MaterialApp(
      title: flavor.name,
      debugShowCheckedModeBanner: false,
      themeMode: app.themeMode,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      // The status bar follows the theme (dark icons on the light page); there is no AppBar to do it. The system
      // navigation bar stays dark in light and dark mode, like the app's own bottom bar.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Theme.of(context).brightness == Brightness.dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: Theme.of(context).brightness,
          systemNavigationBarColor: Brand.navBottom,
          systemNavigationBarDividerColor: Brand.navBottom,
          systemNavigationBarIconBrightness: Brightness.light,
          systemNavigationBarContrastEnforced: false,
        ),
        child: child!,
      ),
      home: const _Root(),
    );
  }
}

/// Decides between the sign-in screen and the shop, and keeps the store and cloud sync on the signed-in account.
class _Root extends StatefulWidget {
  const _Root();
  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  late final AuthService _auth = context.read<AuthService>();
  late final ShopStore _store = context.read<ShopStore>();
  late final CloudSync _sync = context.read<CloudSync>();
  String? _active;
  bool _signedOutByUser = false;

  @override
  void initState() {
    super.initState();
    _sync; // read now: dispose() may not look it up, and nothing else does while signed out
    _auth.addListener(_onAuth);
    _onAuth();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuth);
    _sync.stop();
    super.dispose();
  }

  void _onAuth() {
    final id = _auth.userId;
    if (id == _active) return;
    if (_active != null && id == null) _signedOutByUser = true;
    _active = id;
    if (id == null) {
      _sync.stop();
      _store.load(null);
    } else {
      if (_store.accountId != id) _store.load(id);
      if (flavor.fixedType != null) _store.setShopType(flavor.fixedType!);
      _sync.start();
      _settleType(id);
    }
    if (mounted) setState(() {});
  }

  /// The account's type belongs to the account: the server's value wins; only when it has none is the local one stored.
  Future<void> _settleType(String id) async {
    // The other four apps are for one kind of account each: no server lookup, the app decides.
    final fixed = flavor.fixedType;
    if (fixed != null) {
      _store.setShopType(fixed);
      return;
    }
    final server = await _auth.serverShopType();
    if (!mounted || _auth.userId != id) return;
    if (server != null) {
      _store.setShopType(server);
    } else if (_store.shopType != null) {
      await _auth.saveShopType(_store.shopType!);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AuthService>();
    if (_auth.userId == null) return LoginPage(skipOnboarding: _signedOutByUser, key: ValueKey('login-$_signedOutByUser'));
    return const Shell();
  }
}
