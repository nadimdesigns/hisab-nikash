import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';

/// The home screen's net-balance card, the same as the web app's BalanceCard: a premium blue card in the light
/// theme and a premium gold card in the dark theme (a credit-card look with chip, glowing wave lines and a soft
/// highlight). Tap to show or hide the amounts.
class BalanceCard extends StatefulWidget {
  const BalanceCard({
    super.key,
    required this.net,
    required this.income,
    required this.expense,
    this.title = 'হিসাব নিকাশ',
    this.subtitle = 'Net Balance · Tap',
    this.incomeLabel = 'আয়',
    this.expenseLabel = 'খরচ',
    this.revealed = false,
  });
  final double net;
  final double income;
  final double expense;
  final String title;
  final String subtitle;
  final String incomeLabel;
  final String expenseLabel;
  final bool revealed;

  @override
  State<BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<BalanceCard> {
  late bool revealed = widget.revealed;

  static const _amber100 = Color(0xFFFEF3C7);
  static const _amber200 = Color(0xFFFDE68A);
  static const _amber300 = Color(0xFFFCD34D);
  static const _amber400 = Color(0xFFFBBF24);
  static const _amber500 = Color(0xFFF59E0B);

  // The light-mode card: the app's own icon gradient (start -> primary -> end), darkened so white text reads well.
  static Color _shadeOf(Color c, double k) => Color.lerp(const Color(0xFF000000), Brand.deep(c, maxLum: .25), k)!;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final shadows = [
      Shadow(color: Colors.white.withValues(alpha: .28), offset: const Offset(0, 1)),
      Shadow(color: Colors.black.withValues(alpha: .35), offset: const Offset(0, 2), blurRadius: 2),
      Shadow(color: Colors.black.withValues(alpha: .25), offset: const Offset(0, 4), blurRadius: 10),
    ];
    final soft = dark ? _amber100.withValues(alpha: .8) : Colors.white.withValues(alpha: .7);

    Widget split(String emoji, String label, double v) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: dark ? Colors.black.withValues(alpha: .25) : Colors.white.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: dark ? _amber200.withValues(alpha: .12) : Colors.white.withValues(alpha: .15)),
            ),
            child: Row(children: [
              Flexible(child: Text('$emoji $label', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, color: soft))),
              const SizedBox(width: 4),
              const Spacer(),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(revealed ? currency(v) : '৳ ••••', style: ts(13, weight: FontWeight.w700, color: Colors.white).copyWith(shadows: [Shadow(color: Colors.black.withValues(alpha: .3), offset: const Offset(0, 1), blurRadius: 3)])),
                ),
              ),
            ]),
          ),
        );

    return Semantics(
      button: true,
      label: revealed ? 'ব্যালেন্স লুকান' : 'ব্যালেন্স দেখুন',
      child: GestureDetector(
        onTap: () => setState(() => revealed = !revealed),
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: dark ? null : Border.all(color: Brand.b500.withValues(alpha: .2)),
              gradient: LinearGradient(
                begin: const Alignment(-.64, -.77),
                end: const Alignment(.64, .77),
                stops: dark ? const [0, .26, .50, .72, 1] : const [0, .30, .52, .74, 1],
                colors: dark
                    ? const [Color(0xFF0F0A02), Color(0xFF4D3508), Color(0xFF8E6518), Color(0xFF7A560F), Color(0xFF0F0A02)]
                    : [_shadeOf(Brand.start, .55), _shadeOf(Brand.start, 1), _shadeOf(Brand.b500, 1), _shadeOf(Brand.end, 1), _shadeOf(Brand.end, .55)],
              ),
              boxShadow: dark ? [BoxShadow(color: const Color(0xFFD6A028).withValues(alpha: .38), blurRadius: 30, spreadRadius: -10, offset: const Offset(0, 10))] : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(children: [
              Positioned.fill(child: CustomPaint(painter: _Waves(dark))),
              Positioned(
                right: -64,
                top: -64,
                child: Container(
                  width: 192,
                  height: 192,
                  decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [(dark ? _amber200 : Colors.white).withValues(alpha: .30), (dark ? _amber200 : Colors.white).withValues(alpha: 0)])),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 40,
                      height: 28,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: dark ? const [_amber100, _amber400] : const [_amber300, _amber500]),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        for (var i = 0; i < 3; i++) Container(margin: const EdgeInsets.symmetric(vertical: 1.5), width: 24, height: 1, color: const Color(0xFF78350F).withValues(alpha: .5)),
                      ]),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: dark ? Colors.black.withValues(alpha: .30) : Colors.white.withValues(alpha: .20), borderRadius: BorderRadius.circular(20)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: dark ? _amber300 : Brand.b300)),
                        const SizedBox(width: 4),
                        Text('Active', style: ts(10, weight: FontWeight.w600, color: dark ? _amber100 : Colors.white)),
                      ]),
                    ),
                  ]),
                  Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Flexible(flex: 3, child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, weight: FontWeight.w600, color: Colors.white).copyWith(shadows: [Shadow(color: Colors.black.withValues(alpha: .35), offset: const Offset(0, 1), blurRadius: 2)]))),
                      const SizedBox(width: 8),
                      Flexible(flex: 2, child: Text(widget.subtitle.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: ts(10, color: soft))),
                    ]),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(revealed ? currency(widget.net) : '৳ ••••', style: ts(30, weight: FontWeight.w800, color: Colors.white, height: 1.15).copyWith(shadows: shadows)),
                    ),
                  ]),
                  Row(children: [
                    split('↗️', widget.incomeLabel, widget.income),
                    const SizedBox(width: 8),
                    split('↙️', widget.expenseLabel, widget.expense),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The glowing wave lines (the web card's SVG: viewBox 400x260 stretched over the card).
class _Waves extends CustomPainter {
  _Waves(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 400;
    final sy = size.height / 260;
    final base = dark ? const Color(0xFFFDE68A) : Colors.white;
    final lines = [
      (150.0, 35.0, dark ? .24 : .14, 2.5),
      (185.0, 35.0, dark ? .14 : .075, 2.0),
      (220.0, 30.0, dark ? .09 : .045, 2.0),
    ];
    for (final l in lines) {
      final y = l.$1;
      final dip = l.$2;
      final path = Path()..moveTo(0, y * sy);
      // M0 y Q 50 (y-dip), 100 y  T 200 y T 300 y T 400 y  (T mirrors the previous control point)
      var cx = 50.0, cy = y - dip;
      path.quadraticBezierTo(cx * sx, cy * sy, 100 * sx, y * sy);
      for (var x = 200.0; x <= 400; x += 100) {
        final prevEnd = x - 100;
        cx = 2 * prevEnd - cx;
        cy = 2 * y - cy;
        path.quadraticBezierTo(cx * sx, cy * sy, x * sx, y * sy);
      }
      canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = l.$4..color = base.withValues(alpha: l.$3));
    }
  }

  @override
  bool shouldRepaint(_Waves old) => old.dark != dark;
}
