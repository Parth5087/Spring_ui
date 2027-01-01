import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/motion_button.dart';

/// 01 Glass: frosted kaach, aangli pachal prakash, chhodo tyare chamak
class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    this.label = 'Get started',
    this.onPressed,
    this.color,
    this.dark,
    this.width = 180,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final bool? dark;
  final double width;

  @override
  Widget build(BuildContext context) => MotionButton(
        label: label,
        onPressed: onPressed,
        color: color,
        dark: dark,
        width: width,
        height: 56,
        radius: 18,
        blur: true,
        painter: _paint,
      );

  static void _paint(Canvas c, Size size, ButtonState s) {
    final rect = Offset.zero & size;
    final p = s.press;
    scaleAt(c, rect.center, 1 - .05 * p);
    final shape = rounded(rect, 18);
    outerShadow(c, shape, black(s.dark ? .45 : .14), 10 - 5 * p, 12);
    c.drawRRect(
        shape,
        vertical(
            rect,
            s.dark
                ? [white(.16), white(.07)]
                : [white(.78), white(.52)]));
    c.save();
    c.clipRRect(shape);
    // aangli niche no prakash
    final glow = p.clamp(0.0, 1.0);
    if (glow > .01) {
      c.drawCircle(s.touch, 46, soft(s.color.withOpacity(.45 * glow), 22));
    }
    // chhodya pachi chamak pasar thay
    final u = (s.since / .6).clamp(0.0, 1.0);
    if (u < 1) {
      final x = -40 + (size.width + 80) * u;
      c.drawPath(
          Path()
            ..moveTo(x, 0)
            ..lineTo(x + 26, 0)
            ..lineTo(x + 6, size.height)
            ..lineTo(x - 20, size.height)
            ..close(),
          soft(white((s.dark ? .28 : .9) * math.sin(math.pi * u)), 6));
    }
    c.restore();
    c.drawRRect(
        shape.deflate(.6),
        stroke(
            vertical(
                rect,
                s.dark
                    ? [white(.55), white(.08), white(.25)]
                    : [white(1), black(.08), black(.14)]),
            1.2));
    buttonText(c, s, rect.center,
        s.dark ? Colors.white : const Color(0xFF12141C));
  }
}
