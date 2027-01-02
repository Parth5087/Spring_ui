import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/motion_button.dart';

/// 08 Morphing: button gol thai ne loading, pachi tick (ke bhul hoy to cross)
/// onPressed Future aape; error throw thay to cross dekhay.
class MorphingButton extends StatelessWidget {
  const MorphingButton({
    super.key,
    this.label = 'Send',
    this.onPressed,
    this.color,
    this.dark,
    this.width = 180,
  });

  final String label;
  final Future<void> Function()? onPressed;
  final Color? color;
  final bool? dark;
  final double width;

  @override
  Widget build(BuildContext context) => MotionButton(
        label: label,
        onPressedAsync: onPressed ??
            () => Future<void>.delayed(const Duration(milliseconds: 1600)),
        color: color,
        dark: dark,
        width: width,
        painter: _paint,
      );

  static void _paint(Canvas c, Size size, ButtonState s) {
    final h = size.height;
    final m = s.morph;
    final w = ui.lerpDouble(size.width, h, m.clamp(0.0, 1.06))!;
    var centre = Offset(size.width / 2, h / 2);
    if (s.phase == 3 && s.phaseTime < .5) {
      centre = centre.translate(
          math.sin(s.phaseTime * 40) * 9 * (1 - s.phaseTime * 2), 0);
    }
    final rect = Rect.fromCenter(center: centre, width: w, height: h);
    scaleAt(c, centre, 1 - .05 * s.press);
    final target = s.phase == 2
        ? const Color(0xFF1FB76A)
        : s.phase == 3
            ? const Color(0xFFE5484D)
            : s.color;
    final fill = Color.lerp(
        s.color, target, (s.phaseTime / .25).clamp(0.0, 1.0))!;
    final shape = rounded(rect, h / 2);
    outerShadow(c, shape, fill.withOpacity(.42), 8, 10);
    c.drawRRect(shape,
        vertical(rect, [Color.lerp(fill, Colors.white, .22)!, fill]));
    c.drawRRect(shape.deflate(.6),
        stroke(vertical(rect, [white(.7), white(0), white(.2)]), 1.2));

    final textAlpha = (1 - m * 2.4).clamp(0.0, 1.0);
    if (textAlpha > 0) {
      buttonText(c, s, centre, white(textAlpha));
    }
    final pen = stroke(Paint()..color = Colors.white, 3)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (s.phase == 1 && m > .5) {
      final t = s.time;
      c.drawArc(Rect.fromCircle(center: centre, radius: h * .24), t * 6,
          1.4 + 1.2 * (.5 + .5 * math.sin(t * 4)), false, pen);
    } else if (s.phase >= 2) {
      final u = Curves.easeOutCubic
          .transform(((s.phaseTime - .08) / .32).clamp(0.0, 1.0));
      final mark = Path();
      if (s.phase == 2) {
        mark
          ..moveTo(-10, 1)
          ..lineTo(-3, 8)
          ..lineTo(11, -7);
      } else {
        mark
          ..moveTo(-8, -8)
          ..lineTo(8, 8)
          ..moveTo(8, -8)
          ..lineTo(-8, 8);
      }
      c.save();
      c.translate(centre.dx, centre.dy);
      final lengths = mark.computeMetrics().toList();
      final total = lengths.fold<double>(0, (a, e) => a + e.length);
      var left = total * u;
      for (final metric in mark.computeMetrics()) {
        if (left <= 0) break;
        c.drawPath(
            metric.extractPath(0, math.min(left, metric.length)), pen);
        left -= metric.length;
      }
      c.restore();
    }
  }
}
