import 'package:flutter/material.dart';
import '../core/motion_button.dart';

/// 03 Neumorphic: surface mathi upselu, dabavo to andar jay.
/// Rang `color` na aapo to page no background rang levay.
class NeumorphicButton extends StatelessWidget {
  const NeumorphicButton({
    super.key,
    this.label = 'Play',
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
        color: color ?? Theme.of(context).scaffoldBackgroundColor,
        dark: dark,
        width: width,
        height: 56,
        radius: 18,
        painter: _paint,
      );

  static void _paint(Canvas c, Size size, ButtonState s) {
    final rect = Offset.zero & size;
    final p = s.press.clamp(0.0, 1.0);
    final shape = rounded(rect, 18);
    final base = s.color;
    final light = Color.lerp(base, Colors.white, s.dark ? .09 : 1)!;
    final shade = Color.lerp(base, Colors.black, s.dark ? .55 : .16)!;
    final up = 1 - p;
    if (up > .01) {
      outerShadow(c, shape.shift(Offset(-6 * up, -6 * up)),
          light.withOpacity(up), 0, 7);
      outerShadow(
          c, shape.shift(Offset(6 * up, 6 * up)), shade.withOpacity(up), 0, 7);
    }
    c.drawRRect(shape, Paint()..color = base);
    if (p > .01) {
      // andar no padchhayo
      c.save();
      c.clipRRect(shape);
      for (final e in [
        (const Offset(4, 4), shade),
        (const Offset(-4, -4), light)
      ]) {
        final ring = Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(30))
          ..addRRect(shape.shift(e.$1 * p));
        c.drawPath(ring, soft(e.$2.withOpacity(p), 5));
      }
      c.restore();
    }
    final ink = s.dark ? const Color(0xFFE8ECF5) : const Color(0xFF3A4256);
    scaleAt(c, rect.center, 1 - .045 * p);
    buttonText(c, s, rect.center, Color.lerp(ink, const Color(0xFF2F7DF6), p)!);
  }
}
