import 'package:flutter/material.dart';

import 'flavor.dart';

/// The web app's colors and gradients, so both look the same.
class Brand {
  // The "brand" scale is built from the app's own primary color (`flavor.primary`, the main color of its icon
  // gradient). Same steps as the old fixed blue: tints mix with white, shades mix with black, b500 is the color itself.
  static Color _tint(double t) => Color.lerp(flavor.primary, const Color(0xFFFFFFFF), t)!;
  static Color _shade(double k) => Color.lerp(const Color(0xFF000000), flavor.primary, k)!;
  static final b50 = _tint(.94);
  static final b100 = _tint(.86);
  static final b200 = _tint(.72);
  static final b300 = _tint(.50);
  static final b400 = _tint(.27);
  static final b500 = flavor.primary;
  static final b600 = _shade(.86);
  static final b700 = _shade(.73);
  static final b800 = _shade(.57);
  static final b900 = _shade(.45);
  static final b950 = _shade(.29);

  static const rose50 = Color(0xFFFFF1F2);
  static const rose100 = Color(0xFFFFE4E6);
  static const rose200 = Color(0xFFFECDD3);
  static const rose500 = Color(0xFFF43F5E);
  static const rose600 = Color(0xFFE11D48);
  static const rose700 = Color(0xFFBE123C);

  static const em50 = Color(0xFFECFDF5);
  static const em100 = Color(0xFFD1FAE5);
  static const em200 = Color(0xFFA7F3D0);
  static const em500 = Color(0xFF10B981);
  static const em600 = Color(0xFF059669);
  static const em700 = Color(0xFF047857);

  /// The two ends of the app's icon gradient (see `AppFlavor`): `Brand.start` -> `Brand.b500` -> `Brand.end`.
  static final start = flavor.gradStart;
  static final end = flavor.gradEnd;

  /// [c] darkened (keeping its hue) until white text on it reads well: a bright cyan or magenta end of the icon
  /// gradient becomes a deep teal / purple here. [maxLum] is the highest relative luminance allowed.
  static Color deep(Color c, {double maxLum = .2}) {
    for (var k = 1.0; k > .2; k -= .04) {
      final m = Color.lerp(const Color(0xFF000000), c, k)!;
      if (m.computeLuminance() <= maxLum) return m;
    }
    return Color.lerp(const Color(0xFF000000), c, .2)!;
  }

  /// The app's icon gradient (top-left -> bottom-right), at full brightness: bars, accents, the nav button.
  static LinearGradient get iconGradient =>
      LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [start, b500, end]);

  // The dark nav bar / sidebar: very dark shades of the icon gradient's ends (top -> bottom).
  static final navTop = Color.lerp(const Color(0xFF000000), start, .26)!;
  static final navBottom = Color.lerp(const Color(0xFF000000), end, .15)!;
  static final sidebar = _shade(.16);
}

/// A color family for cards, pills and buttons: blue (default), rose (money out) and green (money in).
enum Tone { brand, rose, green }

class ToneColors {
  const ToneColors({
    required this.cardStart,
    required this.cardEnd,
    required this.border,
    required this.fg,
    required this.solid,
    required this.ctaStart,
    required this.ctaEnd,
    required this.tabTrack,
  });
  final Color cardStart;
  final Color cardEnd;
  final Color border;
  final Color fg;
  final Color solid;
  final Color ctaStart;
  final Color ctaEnd;
  final Color tabTrack;
}

ToneColors toneColors(Tone t, bool dark) {
  switch (t) {
    case Tone.rose:
      return ToneColors(
        cardStart: dark ? Brand.rose500.withValues(alpha: .15) : Brand.rose100,
        cardEnd: dark ? Brand.rose500.withValues(alpha: .05) : Brand.rose50,
        border: dark ? Brand.rose500.withValues(alpha: .28) : Brand.rose200,
        fg: dark ? const Color(0xFFFDA4AF) : Brand.rose600,
        solid: Brand.rose600,
        ctaStart: Brand.rose500,
        ctaEnd: const Color(0xFFDC2626),
        tabTrack: dark ? Brand.rose500.withValues(alpha: .15) : Brand.rose100.withValues(alpha: .7),
      );
    case Tone.green:
      return ToneColors(
        cardStart: dark ? Brand.em500.withValues(alpha: .15) : Brand.em100,
        cardEnd: dark ? Brand.em500.withValues(alpha: .05) : Brand.em50,
        border: dark ? Brand.em500.withValues(alpha: .125) : Brand.em200,
        fg: dark ? const Color(0xFF6EE7B7) : Brand.em700,
        solid: Brand.em700,
        ctaStart: Brand.em500,
        ctaEnd: const Color(0xFF16A34A),
        tabTrack: dark ? Brand.em500.withValues(alpha: .15) : Brand.em100.withValues(alpha: .7),
      );
    case Tone.brand:
      return ToneColors(
        cardStart: dark ? Brand.b500.withValues(alpha: .15) : Brand.b100,
        cardEnd: dark ? Brand.b500.withValues(alpha: .05) : Brand.b50,
        border: dark ? Brand.b500.withValues(alpha: .28) : Brand.b200,
        fg: dark ? Brand.b300 : Brand.b700,
        solid: Brand.b900,
        ctaStart: Brand.deep(Brand.start, maxLum: .26),
        ctaEnd: Brand.deep(Brand.end, maxLum: .20),
        tabTrack: dark ? Brand.b500.withValues(alpha: .15) : Brand.b100.withValues(alpha: .6),
      );
  }
}

class AppColors {
  AppColors(this.dark);
  final bool dark;
  Color get background => dark ? const Color(0xFF050810) : Colors.white;
  Color get foreground => dark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  Color get muted => dark ? const Color(0xFFA3B1C6) : const Color(0xFF64748B);
  Color get field => dark ? Colors.white.withValues(alpha: .10) : Colors.white;
  Color get border => dark ? const Color(0xFF1E293B) : const Color(0xFFE5E5E5);
  Color get surface => dark ? const Color(0xFF0B1020) : Colors.white;
}

extension ThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  AppColors get colors => AppColors(isDark);
  ToneColors tone(Tone t) => toneColors(t, isDark);
}

const _fontFamily = 'AnekBangla';
const _fallback = ['AnekBanglaLatin'];

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final c = AppColors(dark);
  final tint = toneColors(Tone.brand, dark);
  final base = ThemeData(
    brightness: b,
    useMaterial3: true,
    fontFamily: _fontFamily,
    colorScheme: ColorScheme.fromSeed(seedColor: Brand.b500, brightness: b).copyWith(
      primary: dark ? Brand.b400 : Brand.b500,
      surface: c.surface,
    ),
    scaffoldBackgroundColor: c.background,
  );
  final text = base.textTheme.apply(fontFamily: _fontFamily, bodyColor: c.foreground, displayColor: c.foreground);
  return base.copyWith(
    textTheme: text,
    primaryTextTheme: text,
    // Primary-tinted lines (like the web tint cards) for dividers and secondary buttons.
    dividerColor: tint.border,
    dividerTheme: DividerThemeData(color: tint.border, thickness: 1),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: tint.fg,
        side: BorderSide(color: tint.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.field,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: TextStyle(color: c.muted.withValues(alpha: .8), fontFamily: _fontFamily, fontFamilyFallback: _fallback),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: dark ? c.border : const Color(0xFFEDEDED))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Brand.b500, width: 1.5)),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: dark ? const Color(0xFF1E293B) : Colors.white, contentTextStyle: TextStyle(color: c.foreground, fontFamily: _fontFamily)),
    dialogTheme: DialogThemeData(backgroundColor: c.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
  );
}

/// Text with the Bengali font and the Latin fallback.
TextStyle ts(double size, {FontWeight weight = FontWeight.w400, Color? color, double? height}) =>
    TextStyle(fontFamily: _fontFamily, fontFamilyFallback: _fallback, fontSize: size, fontWeight: weight, color: color, height: height);
