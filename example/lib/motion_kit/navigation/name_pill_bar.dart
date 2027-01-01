import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/glass_bar.dart';

/// 04 Name Pill: pasand icon pahoḷo thai ne naam batave
class NamePillBar extends StatelessWidget {
  const NamePillBar({
    super.key,
    this.initialIndex = 3,
    this.onChanged,
    this.accent,
    this.dark,
    this.labels = const ['Home', 'Search', 'Saved', 'Profile'],
  });
  final int initialIndex;
  final ValueChanged<int>? onChanged;
  final Color? accent;
  final bool? dark;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final font = DefaultTextStyle.of(context).style.fontFamily;
    return GlassBar(
      named: true,
      initialIndex: initialIndex,
      onChanged: onChanged,
      accent: accent,
      dark: dark,
      painter: (c, sim, s) => _paint(c, sim, s, font),
    );
  }

  void _paint(Canvas c, BarSim sim, BarStyle s, String? font) {
    paintGlass(c, Path()..addRRect(pillShape(barRect(sim.width))), s);

    final slots = sim.pills;
    final rect = Rect.fromLTRB(sim.pillL.x, slots[0].top,
        sim.pillR.x < sim.pillL.x + 40 ? sim.pillL.x + 40 : sim.pillR.x,
        slots[0].bottom);
    final pill = Path()..addRRect(pillShape(rect));
    paintShadow(c, pill, 5, 7, s.dark ? .4 : .2);
    c.drawPath(
        pill,
        Paint()
          ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter,
              [Color.lerp(s.accent, Colors.white, .22)!, s.accent]));
    paintRim(c, pill, [s.w(.8), s.w(.05), s.w(.35)], 1.2);

    for (var i = 0; i < 4; i++) {
      final a = sim.on[i].x.clamp(0.0, 1.0);
      final centre = slots[i].center;
      paintIcon(c, i, centre.translate(-24 * a, 0),
          Color.lerp(s.muted, Colors.white, a)!);
      final shown = ((a - .45) / .55).clamp(0.0, 1.0);
      if (shown <= 0) continue;
      final text = TextPainter(
        textDirection: ui.TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
              fontFamily: font,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white.withOpacity(shown)),
        ),
      )..layout(maxWidth: (slots[i].width - 46).clamp(0.0, 200.0));
      text.paint(c, centre.translate(-6, -text.height / 2));
      text.dispose();
    }
  }
}
