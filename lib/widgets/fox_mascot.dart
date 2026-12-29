import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

enum FoxMood { happy, worried }

/// A 3D-styled fox mascot drawn in code: sphere-style shading, gloss
/// highlights, a drop shadow and a perspective tilt. It floats and waves on
/// its own, and tilts when dragged (then springs back).
class FoxMascot extends StatefulWidget {
  final double size;
  final FoxMood mood;
  const FoxMascot({super.key, this.size = 140, this.mood = FoxMood.happy});

  @override
  State<FoxMascot> createState() => _FoxMascotState();
}

class _FoxMascotState extends State<FoxMascot> with TickerProviderStateMixin {
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  late final AnimationController _back =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  Offset _drag = Offset.zero; // x = rotateY, y = rotateX (radians)
  Offset _dragFrom = Offset.zero;

  @override
  void initState() {
    super.initState();
    _back.addListener(() {
      final k = Curves.elasticOut.transform(_back.value);
      setState(() => _drag = _dragFrom * (1 - k));
    });
  }

  @override
  void dispose() {
    _loop.dispose();
    _back.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (_) => _back.stop(),
      onPanUpdate: (d) => setState(() {
        _drag = Offset(
          (_drag.dx + d.delta.dx * 0.012).clamp(-0.7, 0.7),
          (_drag.dy - d.delta.dy * 0.012).clamp(-0.5, 0.5),
        );
      }),
      onPanEnd: (_) {
        _dragFrom = _drag;
        _back.forward(from: 0);
      },
      child: AnimatedBuilder(
        animation: _loop,
        builder: (context, _) {
          final t = _loop.value;
          final sway = 0.12 * math.sin(t * 2 * math.pi);
          final bob = 3 * math.sin(t * 2 * math.pi * 2);
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..translateByDouble(0, bob, 0, 1)
              ..rotateX(_drag.dy)
              ..rotateY(_drag.dx + sway),
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: CustomPaint(painter: FoxPainter(t, widget.mood)),
            ),
          );
        },
      ),
    );
  }
}

class FoxPainter extends CustomPainter {
  final bool ledge;
  final double t;
  final FoxMood mood;
  FoxPainter(this.t, this.mood, {this.ledge = true});

  static const _orangeHi = Color(0xFFFFBE6B);
  static const _orange = Color(0xFFF58220);
  static const _orangeLo = Color(0xFFC94F0C);
  static const _brown = Color(0xFF7A4030);
  static const _brownDark = Color(0xFF4A2318);
  static const _cream = Color(0xFFFFE9D2);

  ui.Gradient _radial(Offset c, double r, List<Color> colors, [List<double>? stops]) =>
      ui.Gradient.radial(c, r, colors, stops);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200, size.height / 200);
    final happy = mood == FoxMood.happy;

    final head = Path()
      ..moveTo(30, 105)
      ..cubicTo(30, 55, 60, 38, 100, 38)
      ..cubicTo(140, 38, 170, 55, 170, 105)
      ..cubicTo(170, 140, 140, 152, 100, 152)
      ..cubicTo(60, 152, 30, 140, 30, 105)
      ..close();

    // ---- ears (behind head) ----
    void ear() {
      final outer = Path()
        ..moveTo(40, 82)
        ..cubicTo(28, 45, 38, 20, 52, 10)
        ..cubicTo(75, 18, 92, 34, 100, 48)
        ..close();
      canvas.drawPath(
        outer,
        Paint()..shader = _radial(const Offset(55, 30), 70, [_orangeHi, _orange, _orangeLo], [0, .55, 1]),
      );
      canvas.save();
      canvas.clipPath(outer);
      canvas.drawRect(const Rect.fromLTWH(0, 0, 200, 30),
          Paint()..shader = ui.Gradient.linear(const Offset(0, 8), const Offset(0, 30), [_brownDark, _brown]));
      canvas.restore();
      final inner = Path()
        ..moveTo(50, 72)
        ..cubicTo(44, 48, 48, 32, 55, 26)
        ..cubicTo(68, 32, 80, 40, 86, 50)
        ..close();
      canvas.drawPath(inner, Paint()..shader = _radial(const Offset(62, 48), 36, [Colors.white, _cream]));
    }

    ear();
    canvas.save();
    canvas.translate(200, 0);
    canvas.scale(-1, 1);
    ear();
    canvas.restore();

    // ---- chest, hidden below the ledge ----
    canvas.save();
    canvas.clipRect(const Rect.fromLTWH(0, 0, 200, 164));
    final chest = Rect.fromCenter(center: const Offset(100, 168), width: 84, height: 70);
    canvas.drawOval(chest, Paint()..shader = _radial(const Offset(92, 150), 50, [Colors.white, _cream]));
    canvas.restore();

    // ---- head drop shadow (depth) ----
    canvas.drawPath(
      head.shift(const Offset(0, 5)),
      Paint()
        ..color = Colors.black.withAlpha(60)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // ---- head: sphere shading ----
    canvas.drawPath(
      head,
      Paint()..shader = _radial(const Offset(78, 68), 118, [_orangeHi, _orange, _orangeLo], [0, .5, 1]),
    );

    // ---- white muzzle and cheek tufts, clipped to head ----
    canvas.save();
    canvas.clipPath(head);
    final muzzle = Path()
      ..moveTo(28, 112)
      ..cubicTo(60, 100, 80, 114, 100, 114)
      ..cubicTo(120, 114, 140, 100, 172, 112)
      ..lineTo(172, 160)
      ..lineTo(28, 160)
      ..close();
    canvas.drawPath(muzzle, Paint()..shader = _radial(const Offset(92, 124), 70, [Colors.white, _cream], [.4, 1]));
    canvas.restore();
    for (final flip in [false, true]) {
      canvas.save();
      if (flip) {
        canvas.translate(200, 0);
        canvas.scale(-1, 1);
      }
      final tuft = Path()
        ..moveTo(34, 104)
        ..lineTo(12, 120)
        ..lineTo(36, 126)
        ..close();
      canvas.drawPath(tuft, Paint()..color = Colors.white);
      canvas.restore();
    }

    // ---- gloss highlight (makes it look like glossy 3D) ----
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(76, 58), width: 56, height: 22),
      Paint()
        ..color = Colors.white.withAlpha(110)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // ---- blush ----
    for (final x in [56.0, 144.0]) {
      canvas.drawCircle(
        Offset(x, 118),
        10,
        Paint()
          ..color = const Color(0xFFFF7A8A).withAlpha(happy ? 110 : 60)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    // ---- eyes ----
    for (final x in [72.0, 128.0]) {
      final eye = Rect.fromCenter(center: Offset(x, 99), width: 17, height: 21);
      canvas.drawOval(eye, Paint()..shader = _radial(Offset(x - 2, 94), 14, [const Color(0xFF6A3426), const Color(0xFF1E0B06)]));
      canvas.drawCircle(Offset(x - 3.5, 93), 3.4, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(x + 3, 104), 1.7, Paint()..color = Colors.white.withAlpha(220));
    }

    // ---- brows ----
    final brow = Paint()
      ..color = _brownDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    if (happy) {
      canvas.drawArc(Rect.fromCenter(center: const Offset(72, 84), width: 16, height: 8), math.pi, math.pi, false, brow);
      canvas.drawArc(Rect.fromCenter(center: const Offset(128, 84), width: 16, height: 8), math.pi, math.pi, false, brow);
    } else {
      canvas.drawLine(const Offset(64, 80), const Offset(79, 84), brow);
      canvas.drawLine(const Offset(136, 80), const Offset(121, 84), brow);
    }

    // ---- nose and mouth ----
    canvas.drawOval(Rect.fromCenter(center: const Offset(100, 113), width: 13, height: 9),
        Paint()..shader = _radial(const Offset(98, 111), 8, [const Color(0xFF6A3426), const Color(0xFF1E0B06)]));
    canvas.drawCircle(const Offset(97.5, 111), 1.6, Paint()..color = Colors.white.withAlpha(200));
    if (happy) {
      final mouth = Path()
        ..moveTo(87, 120)
        ..quadraticBezierTo(100, 146, 113, 120)
        ..quadraticBezierTo(100, 126, 87, 120)
        ..close();
      canvas.drawPath(mouth, Paint()..shader = ui.Gradient.linear(const Offset(0, 120), const Offset(0, 140), [const Color(0xFFE0394A), const Color(0xFFA81A2C)]));
      canvas.save();
      canvas.clipPath(mouth);
      canvas.drawOval(Rect.fromCenter(center: const Offset(100, 136), width: 18, height: 12), Paint()..color = const Color(0xFFFF8FA0));
      canvas.restore();
    } else {
      final line = Paint()
        ..color = _brownDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      final m = Path()
        ..moveTo(91, 128)
        ..quadraticBezierTo(100, 120, 109, 128);
      canvas.drawPath(m, line);
    }

    // ---- ledge ----
    if (ledge) {
      canvas.drawLine(
        const Offset(8, 165),
        const Offset(192, 165),
        Paint()
          ..color = const Color(0xFF5A2E22)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }

    // ---- left paw resting on the ledge ----
    final paw = Rect.fromCenter(center: const Offset(66, 160), width: 30, height: 18);
    canvas.drawOval(paw, Paint()..shader = _radial(const Offset(62, 154), 22, [const Color(0xFFA0614A), _brownDark]));
    final toe = Paint()
      ..color = _brownDark
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(62, 156), const Offset(62, 162), toe);
    canvas.drawLine(const Offset(70, 156), const Offset(70, 162), toe);

    // ---- waving arm (right) ----
    final wave = happy ? math.sin(t * 2 * math.pi * 2) : 0.0;
    canvas.save();
    canvas.translate(166, 160);
    canvas.rotate(0.35 + 0.28 * wave);
    final arm = Path()
      ..moveTo(-12, 6)
      ..cubicTo(-12, -14, -10, -30, -8, -40)
      ..lineTo(8, -40)
      ..cubicTo(10, -30, 12, -14, 12, 6)
      ..close();
    canvas.drawPath(arm, Paint()..shader = ui.Gradient.linear(const Offset(-12, 0), const Offset(12, 0), [_orangeHi, _orange, _orangeLo], [0, .45, 1]));
    // round paw
    canvas.drawCircle(const Offset(0, -46), 14, Paint()..shader = _radial(const Offset(-4, -50), 18, [const Color(0xFFB36E55), _brown, _brownDark], [0, .55, 1]));
    final pad = Paint()..color = const Color(0xFFFFF3E8);
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, -43), width: 11, height: 9), pad);
    for (final dx in [-6.0, 0.0, 6.0]) {
      canvas.drawCircle(Offset(dx, -52 + (dx == 0 ? -2 : 0)), 2.5, pad);
    }
    canvas.drawCircle(const Offset(-5, -52), 4, Paint()..color = Colors.white.withAlpha(45)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    canvas.restore();

    // ---- floating heart (happy) or sweat drop (worried) ----
    if (happy) {
      final lift = (t * 2 % 1);
      final c = Offset(176, 52 - 10 * lift);
      final s = 1.2 + 0.25 * math.sin(t * 2 * math.pi * 2);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(s, s);
      final heart = Path()
        ..moveTo(0, 5)
        ..cubicTo(-9, -1, -6, -9, 0, -4)
        ..cubicTo(6, -9, 9, -1, 0, 5)
        ..close();
      canvas.drawPath(heart, Paint()..shader = _radial(const Offset(-2, -3), 10, [const Color(0xFFFF6B7D), const Color(0xFFD01E3A)]));
      canvas.restore();
    } else {
      final drop = Path()
        ..moveTo(166, 52)
        ..cubicTo(160, 62, 160, 70, 166, 70)
        ..cubicTo(172, 70, 172, 62, 166, 52)
        ..close();
      canvas.drawPath(drop, Paint()..shader = ui.Gradient.linear(const Offset(160, 52), const Offset(172, 70), [const Color(0xFFBFE9FF), const Color(0xFF3DB5FF)]));
    }
  }

  @override
  bool shouldRepaint(FoxPainter old) => old.t != t || old.mood != mood;
}
