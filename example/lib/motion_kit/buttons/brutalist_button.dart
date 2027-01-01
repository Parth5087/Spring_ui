import 'package:flutter/material.dart';
import '../core/motion_button.dart';

/// 04 Brutalist: jadi border, sakht padchhayo, thak dai ne dabay
class BrutalistButton extends StatelessWidget {
  const BrutalistButton({
    super.key,
    this.label = 'BUY NOW',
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
    final p = s.press;
    const depth = 6.0;
    final shape = rounded(rect, 6);
    final edge = s.dark ? Colors.white : const Color(0xFF101114);
    c.drawRRect(shape.shift(const Offset(depth, depth)), Paint()..color = edge);
    c.save();
    c.translate(depth * p, depth * p);
    c.drawRRect(shape, Paint()..color = s.color);
    c.drawRRect(shape, stroke(Paint()..color = edge, 2.6));
    buttonText(c, s, rect.center, const Color(0xFF101114),
        size: 16, weight: FontWeight.w900, spacing: 1.2);
    c.restore();
  }
}
