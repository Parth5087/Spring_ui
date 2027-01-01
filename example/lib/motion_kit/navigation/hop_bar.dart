import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/glass_bar.dart';

/// 02 Hop: golo kudi ne nava icon par jay
class HopBar extends StatelessWidget {
  const HopBar(
      {super.key, this.initialIndex = 1, this.onChanged, this.accent, this.dark});
  final int initialIndex;
  final ValueChanged<int>? onChanged;
  final Color? accent;
  final bool? dark;

  @override
  Widget build(BuildContext context) => GlassBar(
        hops: true,
        initialIndex: initialIndex,
        onChanged: onChanged,
        accent: accent,
        dark: dark,
        painter: _paint,
      );

  static void _paint(Canvas c, BarSim sim, BarStyle s) {
    paintGlass(c, Path()..addRRect(pillShape(barRect(sim.width))), s);

    final u = sim.hopU;
    final ball = Offset(sim.hopX, sim.hopY);
    for (var i = 0; i < 4; i++) {
      // golo jya besvano hoy tya no icon gayab
      final hide = i == sim.sel ? ((u - .7) / .3).clamp(0.0, 1.0) : 0.0;
      paintIcon(c, i, Offset(sim.slot(i), barCy),
          s.muted.withOpacity(s.muted.opacity * (1 - hide)));
    }

    final q = sim.squash.x.clamp(-.4, .5);
    const r = 24.0;
    c.save();
    c.translate(ball.dx, ball.dy + r);
    c.scale(1 + q * .35, 1 - q * .35);
    c.translate(0, -r);
    final circle = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
    paintShadow(c, circle, 7, 8, s.dark ? .5 : .22);
    c.drawPath(
        circle,
        Paint()
          ..shader = ui.Gradient.linear(
              const Offset(-r, -r), const Offset(r, r), [
            Color.lerp(s.accent, Colors.white, .28)!,
            s.accent,
          ]));
    paintRim(c, circle, [s.w(.9), s.w(.05), s.w(.4)], 1.4);
    var icon = sim.sel;
    if (u < .5) {
      var best = 1e9;
      for (var i = 0; i < 4; i++) {
        final d = (sim.slot(i) - sim.from).abs();
        if (d < best) {
          best = d;
          icon = i;
        }
      }
    }
    paintIcon(c, icon, Offset.zero, Colors.white);
    c.restore();
  }
}
