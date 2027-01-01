import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/micro.dart';
import '../core/motion_button.dart';

class HoldAction {
  const HoldAction(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// 09 Press and hold: dabavi rakho, menu tya j khule
class PressHoldMenu extends StatefulWidget {
  const PressHoldMenu({
    super.key,
    this.actions = const [
      HoldAction('Add to album', Icons.add_box_outlined),
      HoldAction('Pin to top', Icons.push_pin_outlined),
      HoldAction('Hide', Icons.visibility_off_outlined),
    ],
    this.onSelected,
    this.color,
  });

  final List<HoldAction> actions;
  final ValueChanged<int>? onSelected;
  final Color? color;

  @override
  State<PressHoldMenu> createState() => _HoldState();
}

class _HoldState extends State<PressHoldMenu> {
  final _sim = _HoldSim();

  @override
  Widget build(BuildContext context) {
    _sim
      ..actions = widget.actions
      ..onSelected = widget.onSelected;
    return MicroCanvas(
        sim: _sim,
        size: Size(220, 156 + 40.0 * widget.actions.length),
        color: widget.color ?? const Color(0xFF5A62D8),
        drag: true,
        label: 'Press and hold');
  }
}

class _HoldSim extends MicroSim {
  List<HoldAction> actions = const [];
  ValueChanged<int>? onSelected;
  bool pressing = false, open = false, opening = false;
  double held = 0;
  int hover = -1;
  Offset finger = Offset.zero;
  final menu = Spring(), scale = Spring(1);

  static const tile = Rect.fromLTWH(55, 14, 110, 110);

  int _row(Offset p) {
    if (p.dx < 20 || p.dx > 200) return -1;
    final i = ((p.dy - 114) / 40).floor();
    return i >= 0 && i < actions.length ? i : -1;
  }

  @override
  void down(Offset p) {
    finger = p;
    if (open) {
      hover = _row(p);
    } else if (tile.contains(p)) {
      pressing = true;
      held = 0;
      scale.to = .93;
    }
  }

  @override
  void move(Offset p) {
    if (open) {
      final i = _row(p);
      if (i != hover && i >= 0) HapticFeedback.selectionClick();
      hover = i;
    } else if (pressing && !tile.inflate(20).contains(p)) {
      cancel();
    }
  }

  @override
  void up(Offset p) {
    pressing = false;
    if (!open) {
      scale.to = 1;
      return;
    }
    final i = _row(p);
    if (i >= 0) {
      HapticFeedback.lightImpact();
      onSelected?.call(i);
      _close();
    } else if (!opening) {
      _close();
    }
    opening = false;
  }

  @override
  void cancel() {
    pressing = false;
    if (!open) scale.to = 1;
  }

  void _close() {
    open = false;
    hover = -1;
    menu.to = 0;
    scale.to = 1;
  }

  @override
  void step(double dt) {
    if (pressing && !open) {
      held += dt;
      if (held > .42) {
        open = opening = true;
        menu.to = 1;
        scale.to = .74;
        HapticFeedback.heavyImpact();
      }
    }
    menu.step(dt, 300, 22);
    scale.step(dt, 380, 20);
  }

  @override
  bool get busy => (pressing && !open) || !menu.still || !scale.still;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    // menu khule tyare photo nano thai ne upar khase
    final m = menu.x;
    c.translate(0, -15 * m);
    scaleAt(c, tile.center, scale.x);
    final shape = rounded(tile, 22);
    outerShadow(c, shape, black(style.dark ? .5 : .2), 9, 11);
    c.save();
    c.clipRRect(shape);
    c.drawRect(tile, vertical(tile, const [Color(0xFF97A6FF), Color(0xFF8C9AF5)]));
    c.drawCircle(const Offset(133, 44), 12, Paint()..color = white(.95));
    Path wave(double top, double a) => Path()
      ..moveTo(55, top + a)
      ..cubicTo(80, top - a, 105, top - a, 122, top + 4)
      ..cubicTo(137, top + 14, 150, top + 6, 165, top - 4)
      ..lineTo(165, 124)
      ..lineTo(55, 124)
      ..close();
    c.drawPath(wave(78, 10), Paint()..color = const Color(0xFF5459DC));
    c.drawPath(wave(98, 4), Paint()..color = const Color(0xFF1E1F44));
    c.restore();
    c.restore();
    if (pressing && !open && held > .06) {
      // aangli ni aaspaas bharati ring
      final u = unit((held - .06) / .36);
      c.drawCircle(finger, 17, stroke(Paint()..color = white(.35), 3));
      c.drawArc(Rect.fromCircle(center: finger, radius: 17), -math.pi / 2,
          math.pi * 2 * u, false,
          stroke(Paint()..color = Colors.white, 3)..strokeCap = StrokeCap.round);
    }
    if (m < .02) return;
    c.save();
    scaleAt(c, const Offset(110, 104), .6 + .4 * m);
    final h = 40.0 * actions.length + 12;
    final box = Rect.fromLTWH(20, 108, 180, h);
    if (m < .99) {
      c.saveLayer(box.inflate(40), Paint()..color = black(unit(m)));
    }
    card(c, box, 18, style, lift: 1);
    for (var i = 0; i < actions.length; i++) {
      final y = 134.0 + 40 * i + math.max(0.0, 1 - m) * 10 * i;
      if (hover == i) {
        c.drawRRect(rounded(Rect.fromLTWH(26, y - 18, 168, 36), 12),
            Paint()..color = style.accent.withOpacity(.16));
      }
      final color = hover == i ? style.accent : style.ink;
      icon(c, actions[i].icon, Offset(46, y), 18, color);
      label(c, actions[i].label, Offset(66, y), 14, color,
          align: 0, font: style.font);
    }
    if (m < .99) c.restore();
    c.restore();
  }
}
