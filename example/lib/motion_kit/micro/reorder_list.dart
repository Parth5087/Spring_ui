import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/micro.dart';
import '../core/motion_button.dart';

class TaskRow {
  const TaskRow(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// 07 Drag to reorder: ek uchko, baki jagya kari aape
class ReorderStack extends StatefulWidget {
  const ReorderStack({
    super.key,
    this.rows = const [
      TaskRow('Buy flowers', Icons.local_florist_outlined),
      TaskRow('Morning run', Icons.bolt),
      TaskRow('Call the bank', Icons.account_balance_outlined),
      TaskRow('Read a chapter', Icons.menu_book_outlined),
    ],
    this.onChanged,
    this.color,
  });

  final List<TaskRow> rows;
  final ValueChanged<List<TaskRow>>? onChanged;
  final Color? color;

  @override
  State<ReorderStack> createState() => _ReorderState();
}

class _ReorderState extends State<ReorderStack> {
  late final _ReorderSim _sim = _ReorderSim(widget.rows);

  @override
  Widget build(BuildContext context) {
    _sim.onChanged = widget.onChanged;
    return MicroCanvas(
        sim: _sim,
        size: Size(300, 16 + 56.0 * widget.rows.length),
        color: widget.color ?? const Color(0xFFD63A7A),
        drag: true,
        label: 'Reorder list');
  }
}

class _ReorderSim extends MicroSim {
  _ReorderSim(this.rows)
      : order = List.generate(rows.length, (i) => i),
        y = List.generate(rows.length, (i) => Spring(8 + 56.0 * i)),
        lift = List.generate(rows.length, (_) => Spring());

  final List<TaskRow> rows;
  final List<int> order; // slot -> row
  final List<Spring> y, lift;
  ValueChanged<List<TaskRow>>? onChanged;
  int? held;
  double grab = 0;
  bool changed = false;

  @override
  void down(Offset p) {
    final slot = ((p.dy - 8) / 56).floor();
    if (slot < 0 || slot >= order.length) return;
    held = order[slot];
    grab = p.dy - y[held!].x;
    lift[held!].to = 1;
    changed = false;
    HapticFeedback.mediumImpact();
  }

  @override
  void move(Offset p) {
    final id = held;
    if (id == null) return;
    final top =
        (p.dy - grab).clamp(-4.0, 8 + 56.0 * (rows.length - 1) + 12);
    y[id].jump(top);
    final slot = ((top - 8) / 56).round().clamp(0, rows.length - 1);
    final from = order.indexOf(id);
    if (slot != from) {
      order.removeAt(from);
      order.insert(slot, id);
      changed = true;
      HapticFeedback.selectionClick();
    }
  }

  @override
  void up(Offset p) => cancel();

  @override
  void cancel() {
    final id = held;
    if (id == null) return;
    held = null;
    lift[id].to = 0;
    HapticFeedback.lightImpact();
    if (changed) onChanged?.call([for (final i in order) rows[i]]);
  }

  @override
  void step(double dt) {
    for (var slot = 0; slot < order.length; slot++) {
      final id = order[slot];
      if (id != held) {
        y[id].to = 8 + 56.0 * slot;
        y[id].step(dt, 340, 27);
      }
      lift[id].step(dt, 360, 24);
    }
  }

  @override
  bool get busy =>
      held != null || y.any((s) => !s.still) || lift.any((s) => !s.still);

  @override
  void paint(Canvas c, Size size) {
    final draw = [...order]
      ..sort((a, b) => lift[a].x.compareTo(lift[b].x));
    for (final id in draw) {
      final up = math.max(0.0, lift[id].x);
      final r = Rect.fromCenter(
          center: Offset(
              size.width / 2 +
                  60 * (1 - pop(age, .08 * order.indexOf(id))),
              y[id].x + 24),
          width: (size.width - 32) * (1 + .045 * up),
          height: 48 * (1 + .045 * up));
      c.save();
      c.translate(r.center.dx, r.center.dy);
      c.rotate(-.018 * up);
      c.translate(-r.center.dx, -r.center.dy);
      if (up > .02) {
        outerShadow(c, rounded(r, 15), style.accent.withOpacity(.30 * unit(up)),
            12, 12);
      }
      card(c, r, 15, style, lift: up);
      c.drawRRect(
          rounded(
              Rect.fromCenter(
                  center: Offset(r.left + 26, r.center.dy),
                  width: 30,
                  height: 30),
              9),
          Paint()..color = style.accent.withOpacity(.13));
      icon(c, rows[id].icon, Offset(r.left + 26, r.center.dy), 18, style.accent);
      label(c, rows[id].label, Offset(r.left + 50, r.center.dy), 14.5, style.ink,
          align: 0, font: style.font);
      final grip = Paint()
        ..color = Color.lerp(style.muted.withOpacity(.6), style.accent, unit(up))!
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      for (var k = -1; k <= 1; k += 2) {
        c.drawLine(Offset(r.right - 30, r.center.dy + 3.0 * k),
            Offset(r.right - 16, r.center.dy + 3.0 * k), grip);
      }
      c.restore();
    }
  }
}
