// The five apps are one codebase built in five flavors (--dart-define=APP_FLAVOR=<id>, Gradle flavor of the same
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
    name: 'হিসাব নিকাশ',
    logo: 'assets/img/logo_dokan.png',
    primary: Color(0xFF5B33F8),
    gradStart: Color(0xFFC314FA),
    gradEnd: Color(0xFF0AB4FA),
    table: 'hisab_nikash_records',
    pushRpc: 'hisab_nikash_sync_push',
    fixedType: null,
    subtitle: 'দোকানের হিসাব',
  ),
  'samity': AppFlavor(
    id: 'samity',
    name: 'সমিতি',
    logo: 'assets/img/logo_samity.png',
    primary: Color(0xFF2A5FFF),
    gradStart: Color(0xFF11D8FF),
    gradEnd: Color(0xFFDB1EFF),
    table: 'hisab_nikash_samity_records',
    pushRpc: 'hisab_nikash_samity_sync_push',
    fixedType: 'samity',
    subtitle: 'সঞ্চয় ও সমিতি',
  ),
  'ayobyay': AppFlavor(
    id: 'ayobyay',
    name: 'আয়-ব্যয়',
    logo: 'assets/img/logo_ayobyay.png',
    primary: Color(0xFF7A62F6),
    gradStart: Color(0xFF1B9FEA),
    gradEnd: Color(0xFFD70FFF),
    table: 'hisab_nikash_ayo_byay_records',
    pushRpc: 'hisab_nikash_ayo_byay_sync_push',
    fixedType: 'personal',
    subtitle: 'ব্যক্তিগত / পারিবারিক হিসাব',
  ),
  'betanboi': AppFlavor(
    id: 'betanboi',
    name: 'বেতন বই',
    logo: 'assets/img/logo_betanboi.png',
    primary: Color(0xFF0A7BFA),
    gradStart: Color(0xFF0146FA),
    gradEnd: Color(0xFF1FD5FA),
    table: 'hisab_nikash_betan_boi_records',
    pushRpc: 'hisab_nikash_betan_boi_sync_push',
    fixedType: 'education',
    subtitle: 'স্কুল, কোচিং ও মাদ্রাসা হিসাব',
  ),
  'norsundor': AppFlavor(
    id: 'norsundor',
    name: 'নর-সুন্দর',
    logo: 'assets/img/logo_norsundor.png',
    primary: Color(0xFF1C9BFF),
    gradStart: Color(0xFF396EFF),
    gradEnd: Color(0xFF12F4FF),
    table: 'hisab_nikash_nor_sundor_records',
    pushRpc: 'hisab_nikash_nor_sundor_sync_push',
    fixedType: 'salon',
    subtitle: 'সেলুন ও পার্লার ম্যানেজমেন্ট',
  ),
};

const _flavorId = String.fromEnvironment('APP_FLAVOR', defaultValue: 'dokan');

/// The flavor this build is.
final AppFlavor flavor = flavors[_flavorId] ?? flavors['dokan']!;
