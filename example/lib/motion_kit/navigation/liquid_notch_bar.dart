import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/glass_bar.dart';

/// 03 Liquid Notch: bar pani ni jem upsi ne golo upade
class LiquidNotchBar extends StatelessWidget {
  const LiquidNotchBar(
      {super.key, this.initialIndex = 2, this.onChanged, this.accent, this.dark});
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
        shape: _shape,
        painter: _paint,
      );

  static Path _shape(BarSim sim) {
    final x = sim.x.x;
    final st = (sim.x.v.abs() / 900).clamp(0.0, .42);
    // kinare bump bar ni andar j rahe
    final room = math.min(x - barSide, sim.width - barSide - x) - 6;
    final half = math.min(42 * (1 + st), math.max(20.0, room));
    final rise = 17 * (1 - st * .6);
    final bump = Path()
      ..moveTo(x - half, barTop + 14)
      ..cubicTo(x - half * .62, barTop + 1, x - half * .6, barTop - rise, x,
          barTop - rise)
      ..cubicTo(x + half * .6, barTop - rise, x + half * .62, barTop + 1,
          x + half, barTop + 14)
      ..close();
    return Path.combine(PathOperation.union,
        Path()..addRRect(pillShape(barRect(sim.width))), bump);
  }

  static void _paint(Canvas c, BarSim sim, BarStyle s) {
    paintGlass(c, _shape(sim), s);
    for (var i = 0; i < 4; i++) {
      final near =
          (1 - (sim.slot(i) - sim.x.x).abs() / 55).clamp(0.0, 1.0);
      paintIcon(c, i, Offset(sim.slot(i), barCy),
          s.muted.withOpacity(s.muted.opacity * (1 - near)));
    }
    final at = Offset(sim.x.x, barTop + 2);
    final ball = Path()..addOval(Rect.fromCircle(center: at, radius: 22));
    paintShadow(c, ball, 5, 6, s.dark ? .5 : .24);
    c.drawPath(ball, Paint()..color = s.ink);
    var icon = 0;
    for (var i = 1; i < 4; i++) {
      if ((sim.slot(i) - sim.x.x).abs() < (sim.slot(icon) - sim.x.x).abs()) {
        icon = i;
      }
    }
    paintIcon(c, icon, at, s.dark ? const Color(0xFF12131A) : Colors.white);
  }
}
