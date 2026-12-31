// The four apps are one codebase built in four flavors (--dart-define=APP_FLAVOR=<id>, Gradle flavor of the same
// name). A flavor fixes the app's name, icon, the kind of account it keeps (its profile) and its own cloud table.
// Accounts (phone + PIN) are shared by all apps; each app only reads and writes its own table.
import 'dart:ui' show Color;

class AppFlavor {
  const AppFlavor({
    required this.id,
    required this.name,
    required this.logo,
    required this.primary,
    required this.gradStart,
    required this.gradEnd,
    required this.table,
    required this.pushRpc,
    required this.fixedType,
    required this.subtitle,
  });

  final String id;
  final String name;
  final String logo;

  /// The app's branding colors, read from the rounded box (background gradient) of its launcher icon / logo:
  /// the two ends of the gradient (`gradStart` top-left / first half, `gradEnd` bottom-right / second half) and
  /// `primary`, the color the gradient passes through in the middle. `Brand` in `theme.dart` builds the whole
  /// scale (b50..b950), the nav bar, buttons, balance card and charts from these three.
  final Color primary;
  final Color gradStart;
  final Color gradEnd;

  /// The Supabase table with this app's records and the function that pushes into it.
  final String table;
  final String pushRpc;

  /// The account type this app is for. Null = the shop app (the user picks the kind of shop at signup).
  final String? fixedType;
  final String subtitle;

  bool get isShop => fixedType == null;
}

const flavors = <String, AppFlavor>{
  'dokan': AppFlavor(
    id: 'dokan',
    name: 'দোকানদার',
    logo: 'assets/img/logo_dokan.png',
    primary: Color(0xFF17C70F),
    gradStart: Color(0xFF24D813),
    gradEnd: Color(0xFF3DEE1B),
    table: 'hisab_nikash_records',
    pushRpc: 'hisab_nikash_sync_push',
    fixedType: null,
    subtitle: 'দোকানের হিসাব',
  ),
  'samity': AppFlavor(
    id: 'samity',
    name: 'সমিতি জোট',
    logo: 'assets/img/logo_samity.png',
    primary: Color(0xFF24C417),
    gradStart: Color(0xFF30D11B),
    gradEnd: Color(0xFF59F12E),
    table: 'hisab_nikash_samity_records',
    pushRpc: 'hisab_nikash_samity_sync_push',
    fixedType: 'samity',
    subtitle: 'সঞ্চয় ও সমিতি',
  ),
  'ayobyay': AppFlavor(
    id: 'ayobyay',
    name: 'আয় ব্যয়',
    logo: 'assets/img/logo_ayobyay.png',
    primary: Color(0xFF15C510),
    gradStart: Color(0xFF1CD111),
    gradEnd: Color(0xFF3AEC1B),
    table: 'hisab_nikash_ayo_byay_records',
    pushRpc: 'hisab_nikash_ayo_byay_sync_push',
    fixedType: 'personal',
    subtitle: 'ব্যক্তিগত / পারিবারিক হিসাব',
  ),
  'norsundor': AppFlavor(
    id: 'norsundor',
    name: 'ঘ্যাচাং',
    logo: 'assets/img/logo_norsundor.png',
    primary: Color(0xFF33B705),
    gradStart: Color(0xFF41C506),
    gradEnd: Color(0xFF60DF09),
    table: 'hisab_nikash_nor_sundor_records',
    pushRpc: 'hisab_nikash_nor_sundor_sync_push',
    fixedType: 'salon',
    subtitle: 'সেলুন ও পার্লার ম্যানেজমেন্ট',
  ),
};

const _flavorId = String.fromEnvironment('APP_FLAVOR', defaultValue: 'dokan');

/// The flavor this build is.
final AppFlavor flavor = flavors[_flavorId] ?? flavors['dokan']!;
