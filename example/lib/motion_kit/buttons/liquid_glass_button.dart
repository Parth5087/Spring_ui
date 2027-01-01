import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/motion_button.dart';

/// 02 Liquid glass: pani ni jem dabay, hale, kinare rainbow
class LiquidGlassButton extends StatelessWidget {
  const LiquidGlassButton({
    super.key,
    this.label = 'Continue',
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
        blur: true,
        painter: _paint,
      );

  static void _paint(Canvas c, Size size, ButtonState s) {
    final rect = Offset.zero & size;
    final p = s.press, j = s.jelly;
    scaleAt(c, rect.center, 1 + .06 * p + .28 * j, 1 - .10 * p - .34 * j);
    final shape = rounded(rect, size.height / 2);
    outerShadow(c, shape, black(s.dark ? .45 : .16), 9, 11);
    c.drawRRect(
        shape,
        vertical(
            rect,
            s.dark
                ? [white(.20), white(.05), white(.14)]
                : [white(.82), white(.42), white(.70)]));
    c.save();
    c.clipRRect(shape);
    // touch thi felato tipu
    final u = (s.since / .55).clamp(0.0, 1.0);
    final live = s.press.clamp(0.0, 1.0);
    if (live > .01 || u < 1) {
      final r = 18 + 110 * (u < 1 ? u : 0.0) + 16 * live;
      c.drawCircle(s.touch, r,
          soft(s.color.withOpacity(.34 * math.max(live, 1 - u)), 10));
    }
    c.drawRRect(
        rounded(Rect.fromLTWH(14, 4, size.width - 28, size.height * .28), 12),
        soft(white(s.dark ? .22 : .9), 3));
    c.restore();
    final a = .55 + .35 * live;
    c.drawRRect(
        shape.deflate(2.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2)
          ..shader = ui.Gradient.sweep(
              rect.center,
              [
                const Color(0x0000C8FF),
                const Color(0xFFB46CFF).withOpacity(a),
                const Color(0x00FF6B8A),
                const Color(0xFFFFC53D).withOpacity(a),
                const Color(0xFF52E08A).withOpacity(a),
                const Color(0x0000C8FF),
              ],
              const [0, .25, .5, .65, .8, 1]));
    c.drawRRect(
        shape.deflate(.6),
        stroke(
            vertical(
                rect,
                s.dark
                    ? [white(.6), white(.08), white(.35)]
                    : [white(1), black(.10), black(.16)]),
            1.2));
    buttonText(c, s, rect.center,
        s.dark ? Colors.white : const Color(0xFF12141C));
  }
}
