import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';

class Bar {
  Bar(this.label, this.value);
  final String label;
  final double value;
}

/// A small bar chart (income per day / month), drawn here so the app needs no chart library.
class BarChart extends StatelessWidget {
  const BarChart({super.key, required this.bars, this.height = 150});
  final List<Bar> bars;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _P(bars, c.muted, context.isDark)),
    );
  }
}

class _P extends CustomPainter {
  _P(this.bars, this.muted, this.dark);
  final List<Bar> bars;
  final Color muted;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    final maxV = bars.map((b) => b.value).fold(0.0, (a, b) => a > b ? a : b);
    const labelH = 18.0;
    final h = size.height - labelH;
    final slot = size.width / bars.length;
    final w = (slot * .6).clamp(3.0, 26.0);
    final paint = Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Brand.b400, Brand.b600]).createShader(Rect.fromLTWH(0, 0, size.width, h));
    final grid = Paint()..color = muted.withValues(alpha: .18)..strokeWidth = 1;
    canvas.drawLine(Offset(0, h), Offset(size.width, h), grid);
    canvas.drawLine(Offset(0, h / 2), Offset(size.width, h / 2), grid);
    final every = (bars.length / 6).ceil().clamp(1, 99);
    for (var i = 0; i < bars.length; i++) {
      final bh = maxV <= 0 ? 0.0 : (bars[i].value / maxV) * (h - 6);
      final x = i * slot + (slot - w) / 2;
      if (bh > 0) canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, h - bh, w, bh), const Radius.circular(4)), paint);
      if (i % every == 0) {
        final tp = TextPainter(text: TextSpan(text: bars[i].label, style: ts(10, color: muted)), textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, Offset((x + w / 2 - tp.width / 2).clamp(0, size.width - tp.width), h + 4));
      }
    }
    if (maxV > 0) {
      final tp = TextPainter(text: TextSpan(text: currencyCompact(maxV), style: ts(10, color: muted)), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, const Offset(0, 0));
    }
  }

  @override
  bool shouldRepaint(_P old) => old.bars != bars || old.dark != dark;
}
