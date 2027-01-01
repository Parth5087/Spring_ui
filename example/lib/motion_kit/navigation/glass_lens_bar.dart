import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/glass_bar.dart';

/// 01 Glass Lens: kaach nu lens sarke, icon mota thay
class GlassLensBar extends StatelessWidget {
  const GlassLensBar(
      {super.key, this.initialIndex = 0, this.onChanged, this.accent, this.dark});
  final int initialIndex;
  final ValueChanged<int>? onChanged;
  final Color? accent;
  final bool? dark;

  @override
  Widget build(BuildContext context) => GlassBar(
        initialIndex: initialIndex,
        onChanged: onChanged,
        accent: accent,
        dark: dark,
        painter: _paint,
      );

  static void _paint(Canvas c, BarSim sim, BarStyle s) {
    paintGlass(c, Path()..addRRect(pillShape(barRect(sim.width))), s);

    final p = sim.lift.x.clamp(0.0, 1.0);
    final st = (sim.x.v.abs() / 3000).clamp(0.0, .18);
    final rect = Rect.fromCenter(
        center: Offset(sim.x.x, barCy),
        width: (66 + 14 * p) * (1 + st),
        height: (48 + 18 * p) * (1 - st * .45));
    final lens = Path()..addRRect(pillShape(rect));
    paintShadow(c, lens, 5, 7, s.dark ? .45 : .14);
    c.drawPath(
        lens,
        Paint()
          ..shader = ui.Gradient.linear(
              rect.topCenter,
              rect.bottomCenter,
              s.dark
                  ? [s.w(.17), s.w(.08)]
                  : const [Color(0xFAFFFFFF), Color(0xF0F1F4FA)]));

    for (var i = 0; i < 4; i++) {
      final near =
          (1 - (sim.slot(i) - sim.x.x).abs() / 60).clamp(0.0, 1.0);
      paintIcon(c, i, Offset(sim.slot(i), barCy),
          Color.lerp(s.muted, s.accent, near)!, 1 + (.1 + .14 * p) * near);
    }

    // kinare rainbow jevu refraction
    final a = .2 + .5 * p;
    c.drawRRect(
        pillShape(rect).deflate(2.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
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
    paintRim(c, lens,
        s.dark ? [s.w(.5), s.w(.06), s.w(.3)] : [s.w(1), s.k(.1), s.k(.14)], 1.2);
  }
}
