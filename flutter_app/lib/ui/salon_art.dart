import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/salon_menu.dart';
import '../core/salon_photos.dart';

/// The picture of a salon service: the owner's photo, else drawn in code (no image files, so it works offline and ships
/// in an update patch).
/// Everything is laid out on a 120 x 100 board and scaled to fill the box.
class SalonArt extends StatelessWidget {
  const SalonArt(this.spec, {super.key});
  final SalonArtSpec spec;

  @override
  Widget build(BuildContext context) => spec.photo != null
      ? Image.memory(salonHaircutPhotos[spec.photo!], fit: BoxFit.cover, gaplessPlayback: true)
      : CustomPaint(painter: _SalonPainter(spec, Theme.of(context).brightness == Brightness.dark), size: Size.infinite);
}

class _SalonPainter extends CustomPainter {
  _SalonPainter(this.s, this.dark);
  final SalonArtSpec s;
  final bool dark;

  static const skin = Color(0xFFE0A57A);
  static const skinShade = Color(0xFFC9885F);
  static const ink = Color(0xFF2B2320);
  static const cape = Color(0xFF34495E);

  Paint fill(Color c) => Paint()..color = c;
  Paint line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: dark ? const [Color(0xFF3B3355), Color(0xFF211C33)] : const [Color(0xFFFFF1DE), Color(0xFFFFDCC2)]).createShader(rect));
    canvas.save();
    canvas.clipRect(rect);
    final k = math.max(size.width / 120, size.height / 100);
    canvas.translate((size.width - 120 * k) / 2, size.height - 100 * k);
    canvas.scale(k);
    canvas.drawCircle(const Offset(60, 48), 40, fill(Colors.white.withValues(alpha: dark ? .07 : .45)));
    if (s.prop == SalonProp.manicure) {
      _manicure(canvas);
    } else {
      _person(canvas);
    }
    canvas.restore();
  }

  void _person(Canvas canvas) {
    final hair = Color(s.hairColor);
    final long = s.hair == HairStyle.long || s.hair == HairStyle.straight;
    // long hair falls behind the shoulders
    if (long) {
      final end = s.hair == HairStyle.long ? 86.0 : 74.0;
      canvas.drawPath(
          Path()
            ..moveTo(38, 36)
            ..cubicTo(36, 8, 84, 8, 82, 36)
            ..lineTo(85, end)
            ..lineTo(72, end)
            ..lineTo(70, 40)
            ..lineTo(50, 40)
            ..lineTo(48, end)
            ..lineTo(35, end)
            ..close(),
          fill(hair));
    }
    // neck and cape
    canvas.drawRRect(RRect.fromLTRBR(52, 62, 68, 82, const Radius.circular(6)), fill(skinShade));
    canvas.drawPath(
        Path()
          ..moveTo(22, 102)
          ..cubicTo(26, 82, 42, 77, 52, 76)
          ..quadraticBezierTo(60, 84, 68, 76)
          ..cubicTo(78, 77, 94, 82, 98, 102)
          ..close(),
        fill(cape));
    canvas.drawPath(
        Path()
          ..moveTo(52, 76)
          ..quadraticBezierTo(60, 84, 68, 76),
        line(Colors.white.withValues(alpha: .6), 1.6));
    // ears and face
    for (final x in [39.5, 80.5]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 48), width: 8, height: 12), fill(skinShade));
    }
    final face = Path()
      ..moveTo(40, 38)
      ..cubicTo(40, 18, 80, 18, 80, 38)
      ..lineTo(79.5, 52)
      ..cubicTo(78, 66, 68, 73, 60, 73)
      ..cubicTo(52, 73, 42, 66, 40.5, 52)
      ..close();
    canvas.drawPath(face, fill(skin));

    _faceCare(canvas, face);
    _beard(canvas, hair);
    _features(canvas);
    _hair(canvas, hair);
    _props(canvas);
  }

  void _features(Canvas canvas) {
    for (final x in [51.0, 69.0]) {
      canvas.drawPath(
          Path()
            ..moveTo(x - 5, 41)
            ..quadraticBezierTo(x, 38.5, x + 5, 41),
          line(ink, 2));
      if (s.prop == SalonProp.cucumber) {
        canvas.drawCircle(Offset(x, 47), 6.5, fill(const Color(0xFF4E9A45)));
        canvas.drawCircle(Offset(x, 47), 4.8, fill(const Color(0xFFCDEBB4)));
        canvas.drawCircle(Offset(x, 47), 1.6, fill(const Color(0xFFA7D48B)));
      } else if (s.prop == SalonProp.mask || s.prop == SalonProp.hands) {
        canvas.drawPath(
            Path()
              ..moveTo(x - 3.5, 47)
              ..quadraticBezierTo(x, 49.5, x + 3.5, 47),
            line(ink, 1.7));
      } else {
        canvas.drawCircle(Offset(x, 47), 2.2, fill(ink));
      }
    }
    canvas.drawPath(
        Path()
          ..moveTo(60, 47)
          ..lineTo(57.5, 56)
          ..quadraticBezierTo(60, 57.5, 62.5, 56),
        line(skinShade, 1.6));
    canvas.drawPath(
        Path()
          ..moveTo(54, 63.5)
          ..quadraticBezierTo(60, 67, 66, 63.5),
        line(const Color(0xFF9B4A3C), 1.8));
  }

  void _faceCare(Canvas canvas, Path face) {
    if (s.prop == SalonProp.mask || s.prop == SalonProp.cucumber) {
      final c = s.prop == SalonProp.cucumber ? const Color(0xFFF4F1E6) : Color(s.streak ?? 0xFFF4F1E6);
      canvas.save();
      canvas.clipPath(face);
      canvas.drawOval(const Rect.fromLTRB(42, 32, 78, 71), fill(c.withValues(alpha: .85)));
      canvas.restore();
    }
  }

  void _beard(Canvas canvas, Color hair) {
    Path jaw(double top) => Path()
      ..moveTo(40.5, top)
      ..cubicTo(42, 68, 52, 76, 60, 76)
      ..cubicTo(68, 76, 78, 68, 79.5, top)
      ..cubicTo(74, 62, 68, 58.5, 60, 59.5)
      ..cubicTo(52, 58.5, 46, 62, 40.5, top)
      ..close();
    Path moustache() => Path()
      ..moveTo(50, 63)
      ..quadraticBezierTo(54, 56.5, 60, 59.5)
      ..quadraticBezierTo(66, 56.5, 70, 63)
      ..quadraticBezierTo(65, 61, 60, 62)
      ..quadraticBezierTo(55, 61, 50, 63)
      ..close();
    switch (s.beard) {
      case BeardStyle.none:
        break;
      case BeardStyle.stubble:
        canvas.drawPath(jaw(52), fill(hair.withValues(alpha: .3)));
      case BeardStyle.short:
        canvas.drawPath(jaw(50), fill(hair.withValues(alpha: .85)));
        canvas.drawPath(moustache(), fill(hair));
      case BeardStyle.full:
        canvas.drawPath(jaw(45), fill(hair));
        canvas.drawOval(const Rect.fromLTRB(47, 66, 73, 82), fill(hair));
        canvas.drawPath(moustache(), fill(hair));
      case BeardStyle.goatee:
        canvas.drawOval(const Rect.fromLTRB(53, 66, 67, 76), fill(hair));
        canvas.drawPath(moustache(), fill(hair));
      case BeardStyle.moustache:
        canvas.drawPath(moustache(), line(hair, 2.5));
        canvas.drawPath(moustache(), fill(hair));
    }
  }

  void _hair(Canvas canvas, Color hair) {
    final p = fill(hair);
    // short sides: the shaved part of fades, undercuts and crew cuts
    void sides(double alpha, double bottom) {
      for (final left in [true, false]) {
        final x = left ? 40.0 : 80.0, d = left ? 1.0 : -1.0;
        canvas.drawPath(
            Path()
              ..moveTo(x, bottom)
              ..lineTo(x, 34)
              ..quadraticBezierTo(x + d, 27, x + d * 9, 25)
              ..lineTo(x + d * 6, 36)
              ..lineTo(x + d * 3, bottom)
              ..close(),
            fill(hair.withValues(alpha: alpha)));
      }
    }

    final cap = Path()
      ..moveTo(39.5, 46)
      ..cubicTo(34, 12, 86, 12, 80.5, 46)
      ..quadraticBezierTo(78, 34, 72, 31)
      ..quadraticBezierTo(60, 27, 48, 31)
      ..quadraticBezierTo(42, 34, 39.5, 46)
      ..close();

    switch (s.hair) {
      case HairStyle.bald:
        break;
      case HairStyle.classic:
        canvas.drawPath(cap, p);
      case HairStyle.kid:
        canvas.drawPath(
            Path()
              ..moveTo(39.5, 45)
              ..cubicTo(34, 12, 86, 12, 80.5, 45)
              ..lineTo(76, 36)
              ..lineTo(70, 38)
              ..lineTo(64, 35)
              ..lineTo(58, 38)
              ..lineTo(52, 35)
              ..lineTo(45, 38)
              ..close(),
            p);
      case HairStyle.fade:
        sides(.35, 46);
        canvas.drawPath(
            Path()
              ..moveTo(44, 30)
              ..cubicTo(44, 13, 76, 13, 76, 30)
              ..quadraticBezierTo(60, 25, 44, 30)
              ..close(),
            p);
      case HairStyle.undercut:
        sides(.25, 44);
        canvas.drawPath(
            Path()
              ..moveTo(43, 31)
              ..cubicTo(38, 6, 90, 10, 80, 33)
              ..cubicTo(70, 22, 56, 24, 43, 31)
              ..close(),
            p);
      case HairStyle.crew:
        sides(.35, 46);
        canvas.drawPath(
            Path()
              ..moveTo(42, 32)
              ..cubicTo(43, 19, 77, 19, 78, 32)
              ..quadraticBezierTo(60, 27, 42, 32)
              ..close(),
            fill(hair.withValues(alpha: .75)));
      case HairStyle.spike:
        sides(.5, 46);
        final top = Path()..moveTo(41, 33);
        const tips = [Offset(40, 16), Offset(48, 22), Offset(50, 8), Offset(58, 19), Offset(63, 5), Offset(68, 19), Offset(77, 9), Offset(74, 22), Offset(83, 18)];
        for (final t in tips) {
          top.lineTo(t.dx, t.dy);
        }
        top
          ..lineTo(79, 33)
          ..quadraticBezierTo(60, 25, 41, 33)
          ..close();
        canvas.drawPath(top, p);
      case HairStyle.pompadour:
        sides(.6, 48);
        canvas.drawPath(
            Path()
              ..moveTo(41, 34)
              ..cubicTo(30, 14, 52, 2, 70, 7)
              ..cubicTo(86, 11, 84, 26, 79, 34)
              ..cubicTo(72, 23, 52, 24, 41, 34)
              ..close(),
            p);
        canvas.drawPath(
            Path()
              ..moveTo(44, 25)
              ..quadraticBezierTo(56, 10, 76, 17),
            line(Colors.white.withValues(alpha: .18), 2));
      case HairStyle.sidePart:
        canvas.drawPath(cap, p);
        canvas.drawPath(
            Path()
              ..moveTo(49, 31)
              ..quadraticBezierTo(49.5, 26, 52, 23),
            line(skin, 1.8));
      case HairStyle.long || HairStyle.straight:
        canvas.drawPath(cap, p);
        for (final x in [38.5, 81.5]) {
          canvas.drawLine(Offset(x, 36), Offset(x, s.hair == HairStyle.long ? 70 : 62), line(hair, 5));
        }
        canvas.drawPath(
            Path()
              ..moveTo(46, 23)
              ..quadraticBezierTo(60, 15, 73, 23),
            line(Colors.white.withValues(alpha: .25), 2));
      case HairStyle.curly:
        canvas.drawPath(cap, p);
        const curls = [Offset(40, 40), Offset(40, 30), Offset(45, 22), Offset(53, 17), Offset(62, 16), Offset(71, 19), Offset(77, 26), Offset(80, 35), Offset(80, 43), Offset(51, 27), Offset(61, 25), Offset(70, 28)];
        for (final c in curls) {
          canvas.drawCircle(c, 6, p);
          canvas.drawArc(Rect.fromCircle(center: c, radius: 3), 3.4, 3.6, false, line(Colors.white.withValues(alpha: .2), 1.2));
        }
    }
    final streak = s.streak;
    if (streak != null && s.prop != SalonProp.mask) {
      for (final d in [0.0, 9.0, 18.0]) {
        canvas.drawPath(
            Path()
              ..moveTo(47 + d, 24)
              ..quadraticBezierTo(52 + d, 13, 60 + d, 14),
            line(Color(streak), 2.6));
      }
    }
  }

  void _hand(Canvas canvas, Offset at, bool left) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(left ? 1 : -1, 1);
    final p = line(const Color(0xFFF0BC93), 5);
    canvas.drawCircle(Offset.zero, 7, fill(const Color(0xFFF0BC93)));
    for (final end in const [Offset(12, -8), Offset(14, -2), Offset(14, 4), Offset(11, 10)]) {
      canvas.drawLine(const Offset(2, 0), end, p);
    }
    canvas.drawLine(const Offset(-4, 2), const Offset(-18, 14), line(Colors.white, 10));
    canvas.restore();
  }

  void _sparkle(Canvas canvas, Offset c, double r) {
    canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
          ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
          ..close(),
        fill(const Color(0xFFF5B301)));
  }

  void _drop(Canvas canvas, Offset c, Color color) {
    canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - 8)
          ..cubicTo(c.dx + 7, c.dy, c.dx + 5, c.dy + 6, c.dx, c.dy + 6)
          ..cubicTo(c.dx - 5, c.dy + 6, c.dx - 7, c.dy, c.dx, c.dy - 8)
          ..close(),
        fill(color));
  }

  void _props(Canvas canvas) {
    const metal = Color(0xFF9AA7B4);
    switch (s.prop) {
      case SalonProp.none || SalonProp.mask || SalonProp.cucumber || SalonProp.manicure:
        break;
      case SalonProp.scissors:
        canvas.drawLine(const Offset(90, 22), const Offset(108, 46), line(metal, 3));
        canvas.drawLine(const Offset(108, 22), const Offset(90, 46), line(metal, 3));
        for (final x in [89.0, 109.0]) {
          canvas.drawCircle(Offset(x, 50), 5, line(const Color(0xFFD9485F), 3));
        }
      case SalonProp.wash || SalonProp.foam:
        final foam = s.prop == SalonProp.foam
            ? const [Offset(46, 62), Offset(50, 69), Offset(57, 72), Offset(65, 71), Offset(72, 67), Offset(75, 60), Offset(44, 55), Offset(60, 75), Offset(53, 60), Offset(67, 59)]
            : const [Offset(42, 24), Offset(50, 17), Offset(60, 14), Offset(70, 17), Offset(78, 25), Offset(56, 22), Offset(67, 23)];
        for (var i = 0; i < foam.length; i++) {
          canvas.drawCircle(foam[i], 4.0 + i % 3, fill(Colors.white));
          canvas.drawCircle(foam[i], 4.0 + i % 3, line(const Color(0xFFBFD8EA), .8));
        }
        if (s.prop == SalonProp.wash) {
          for (final d in const [Offset(20, 26), Offset(29, 46), Offset(100, 32), Offset(94, 58)]) {
            _drop(canvas, d, const Color(0xFF4FA8E0));
          }
        }
      case SalonProp.razor:
        canvas.drawLine(const Offset(92, 66), const Offset(106, 42), line(const Color(0xFF8B5A3C), 5));
        canvas.drawPath(
            Path()
              ..moveTo(104, 45)
              ..lineTo(84, 32)
              ..lineTo(89, 25)
              ..lineTo(109, 38)
              ..close(),
            fill(metal));
      case SalonProp.brush:
        canvas.drawLine(const Offset(110, 62), const Offset(94, 40), line(const Color(0xFF5B6B7A), 4));
        canvas.save();
        canvas.translate(91, 35);
        canvas.rotate(-.65);
        canvas.drawRRect(RRect.fromLTRBR(-8, -8, 8, 7, const Radius.circular(3)), fill(Color(s.hairColor)));
        for (var x = -6.0; x <= 6; x += 3) {
          canvas.drawLine(Offset(x, -8), Offset(x, -13), line(Color(s.hairColor), 1.6));
        }
        canvas.restore();
      case SalonProp.sparkle:
        _sparkle(canvas, const Offset(24, 26), 9);
        _sparkle(canvas, const Offset(96, 22), 7);
        _sparkle(canvas, const Offset(100, 56), 10);
        _sparkle(canvas, const Offset(22, 60), 6);
      case SalonProp.iron:
        canvas.drawLine(const Offset(84, 52), const Offset(112, 24), line(const Color(0xFF26323E), 6));
        canvas.drawLine(const Offset(92, 62), const Offset(116, 34), line(const Color(0xFF26323E), 6));
        canvas.drawLine(const Offset(84, 52), const Offset(94, 42), line(const Color(0xFFD9485F), 6));
        canvas.drawLine(const Offset(92, 62), const Offset(101, 52), line(const Color(0xFFD9485F), 6));
      case SalonProp.drops:
        for (final d in const [Offset(24, 30), Offset(96, 24), Offset(101, 52)]) {
          _drop(canvas, d, const Color(0xFFF0A830));
        }
      case SalonProp.hands:
        _hand(canvas, const Offset(29, 40), true);
        _hand(canvas, const Offset(91, 40), false);
      case SalonProp.backHands:
        _hand(canvas, const Offset(32, 80), true);
        _hand(canvas, const Offset(88, 80), false);
        for (final x in [30.0, 90.0]) {
          canvas.drawArc(Rect.fromCircle(center: Offset(x, 64), radius: 7), 3.6, 2.2, false, line(const Color(0xFFF5B301), 2));
        }
      case SalonProp.turban:
        canvas.drawPath(
            Path()
              ..moveTo(38, 36)
              ..cubicTo(30, 6, 90, 6, 82, 36)
              ..quadraticBezierTo(60, 25, 38, 36)
              ..close(),
            fill(const Color(0xFFB3122E)));
        for (final y in [18.0, 25.0]) {
          canvas.drawPath(
              Path()
                ..moveTo(40, y + 8)
                ..quadraticBezierTo(60, y - 8, 80, y + 4),
              line(const Color(0xFFE9B949), 1.8));
        }
        canvas.drawCircle(const Offset(60, 24), 4, fill(const Color(0xFFE9B949)));
        _sparkle(canvas, const Offset(60, 10), 6);
      case SalonProp.thread:
        canvas.drawLine(const Offset(18, 30), const Offset(46, 41), line(const Color(0xFFD9485F), 1.2));
        canvas.drawLine(const Offset(18, 52), const Offset(46, 41), line(const Color(0xFFD9485F), 1.2));
        _hand(canvas, const Offset(16, 30), true);
        _hand(canvas, const Offset(16, 54), true);
    }
  }

  /// A hand with polished nails over a bowl of water.
  void _manicure(Canvas canvas) {
    const hand = Color(0xFFE0A57A);
    canvas.drawPath(
        Path()
          ..moveTo(18, 68)
          ..lineTo(102, 68)
          ..cubicTo(98, 98, 22, 98, 18, 68)
          ..close(),
        fill(const Color(0xFF4FA8E0)));
    canvas.drawOval(const Rect.fromLTRB(18, 62, 102, 75), fill(const Color(0xFFBDE3F7)));
    canvas.drawRRect(RRect.fromLTRBR(44, 44, 76, 70, const Radius.circular(12)), fill(hand));
    const fingers = [(Offset(48, 48), Offset(40, 22)), (Offset(56, 46), Offset(53, 14)), (Offset(65, 46), Offset(68, 14)), (Offset(72, 49), Offset(82, 23)), (Offset(74, 62), Offset(94, 48))];
    for (final (a, b) in fingers) {
      canvas.drawLine(a, b, line(hand, 8.5));
      canvas.drawLine(Offset.lerp(a, b, .86)!, b, line(const Color(0xFFD9485F), 5));
    }
    _sparkle(canvas, const Offset(22, 30), 8);
    _sparkle(canvas, const Offset(101, 24), 6);
  }

  @override
  bool shouldRepaint(_SalonPainter old) => old.s != s || old.dark != dark;
}
