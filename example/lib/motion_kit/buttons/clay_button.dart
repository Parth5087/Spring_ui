import 'package:flutter/material.dart';
import '../core/motion_button.dart';

/// 06 Clay: phulelu, narm, jelly ni jem uchhale
class ClayButton extends StatelessWidget {
  const ClayButton({
    super.key,
    this.label = 'Join',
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
        painter: _paint,
      );

  static void _paint(Canvas c, Size size, ButtonState s) {
    final rect = Offset.zero & size;
    final p = s.press, j = s.jelly;
    scaleAt(c, Offset(rect.center.dx, rect.bottom),
        1 + .07 * p + .34 * j, 1 - .12 * p - .40 * j);
    final shape = rounded(rect, size.height / 2);
    final deep = Color.lerp(s.color, Colors.black, .45)!;
    outerShadow(
        c, shape, deep.withOpacity(s.dark ? .6 : .40), 12 - 8 * p.clamp(0.0, 1.0), 11);
    c.drawRRect(
        shape,
        vertical(rect, [
          Color.lerp(s.color, Colors.white, .30)!,
          s.color,
        ]));
    c.save();
    c.clipRRect(shape);
    // niche andar no gheraav ane upar ujas
    final ring = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(30))
      ..addRRect(shape.shift(const Offset(0, -7)));
    c.drawPath(ring, soft(deep.withOpacity(.55), 6));
    final top = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(30))
      ..addRRect(shape.shift(const Offset(0, 6)));
    c.drawPath(top, soft(white(.75), 5));
    c.restore();
    buttonText(c, s, rect.center, Colors.white, weight: FontWeight.w800);
  }
}
