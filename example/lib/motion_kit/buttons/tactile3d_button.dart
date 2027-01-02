import 'package:flutter/material.dart';
import '../core/motion_button.dart';

/// 07 Tactile 3D: asli key ni jem andar utre
class Tactile3dButton extends StatelessWidget {
  const Tactile3dButton({
    super.key,
    this.label = 'Start',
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
        radius: 14,
        painter: _paint,
      );

  static void _paint(Canvas c, Size size, ButtonState s) {
    final p = s.press.clamp(-.2, 1.0);
    const depth = 8.0;
    final face = Rect.fromLTWH(0, 0, size.width, size.height - depth);
    final side = face.shift(const Offset(0, depth));
    outerShadow(c, rounded(side, 14), black(s.dark ? .5 : .22), 6 - 4 * p, 7);
    c.drawRRect(rounded(side, 14),
        Paint()..color = Color.lerp(s.color, Colors.black, .42)!);
    final top = face.shift(Offset(0, (depth - 1) * p));
    final shape = rounded(top, 14);
    c.drawRRect(
        shape,
        vertical(top, [
          Color.lerp(s.color, Colors.white, .28)!,
          s.color,
        ]));
    c.drawRRect(shape.deflate(.7),
        stroke(vertical(top, [white(.8), white(0), white(.2)]), 1.4));
    buttonText(c, s, top.center, Colors.white, weight: FontWeight.w800);
  }
}
