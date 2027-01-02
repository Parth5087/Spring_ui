import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/motion_button.dart';

/// 05 Aurora glow: farto rangin prakash, dabavo to tej
class AuroraButton extends StatelessWidget {
  const AuroraButton({
    super.key,
    this.label = 'Generate',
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
        radius: 16,
        ambient: true,
        painter: _paint,
      );

  static void _paint(Canvas c, Size size, ButtonState s) {
    final rect = Offset.zero & size;
    final p = s.press.clamp(0.0, 1.0);
    scaleAt(c, rect.center, 1 - .045 * s.press);
    final shape = rounded(rect, 16);
    Paint aurora() => Paint()
      ..shader = ui.Gradient.sweep(
          rect.center,
          const [
            Color(0xFF5EE7FF),
            Color(0xFF7C6CFF),
            Color(0xFFFF6BD6),
            Color(0xFFFFB86B),
            Color(0xFF52F0B0),
            Color(0xFF5EE7FF),
          ],
          const [0, .2, .4, .6, .8, 1],
          TileMode.clamp,
          0,
          math.pi * 2,
          (Matrix4.identity()
                ..translate(rect.center.dx, rect.center.dy)
                ..rotateZ(s.time * 1.6)
                ..translate(-rect.center.dx, -rect.center.dy))
              .storage);
    // bahar no prakash (aakar ni bahar j)
    c.save();
    c.clipPath(Path.combine(PathOperation.difference,
        Path()..addRect(rect.inflate(50)), Path()..addRRect(shape)));
    c.drawRRect(
        shape,
        aurora()
          ..color = white(.55 + .4 * p)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 11 + 8 * p));
    c.restore();
    c.drawRRect(shape,
        Paint()..color = s.dark ? const Color(0xF20D1017) : const Color(0xF7FFFFFF));
    c.drawRRect(shape.deflate(.9), stroke(aurora(), 1.8 + p));
    buttonText(c, s, rect.center,
        s.dark ? Colors.white : const Color(0xFF12141C));
  }
}
