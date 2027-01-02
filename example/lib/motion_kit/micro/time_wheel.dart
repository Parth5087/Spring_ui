import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/micro.dart';
import '../core/motion_button.dart';

/// 06 Time picker: ferve, pachi khat karine jagya par bese
class TimeWheel extends StatefulWidget {
  const TimeWheel({
    super.key,
    this.initial = const TimeOfDay(hour: 17, minute: 0),
    this.minuteStep = 5,
    this.onChanged,
    this.color,
  });

  final TimeOfDay initial;
  final int minuteStep;
  final ValueChanged<TimeOfDay>? onChanged;
  final Color? color;

  @override
  State<TimeWheel> createState() => _WheelState();
}

class _WheelState extends State<TimeWheel> {
  late final _WheelSim _sim = _WheelSim(widget.initial, widget.minuteStep);

  @override
  Widget build(BuildContext context) {
    _sim.onChanged = widget.onChanged;
    return MicroCanvas(
        sim: _sim,
        size: const Size(260, 210),
        color: widget.color ??
            (Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF35C3E0)
                : const Color(0xFF036B80)),
        drag: true,
        label: 'Time picker');
  }
}

class _WheelSim extends MicroSim {
  _WheelSim(TimeOfDay t, this.minuteStep)
      : pm = t.hour >= 12,
        wheel = [
          Spring(((t.hour + 11) % 12).toDouble()),
          Spring((t.minute ~/ minuteStep).toDouble()),
        ];

  final int minuteStep;
  final List<Spring> wheel; // 0 kalak, 1 minute (index ma)
  bool pm;
  ValueChanged<TimeOfDay>? onChanged;
  int? _drag;
  double _lastY = 0, _speed = 0, _lastTime = 0, _moved = 0;
  final _seen = [0, 0];
  bool _dirty = false;
  final flip = Spring(1);

  int _count(int w) => w == 0 ? 12 : 60 ~/ minuteStep;

  @override
  void down(Offset p) {
    _moved = 0;
    if (p.dx > 184) return;
    _drag = p.dx < 112 ? 0 : 1;
    _lastY = p.dy;
    _speed = 0;
    _lastTime = time;
    wheel[_drag!].jump(wheel[_drag!].x);
  }

  @override
  void move(Offset p) {
    final w = _drag;
    if (w == null) return;
    final d = (_lastY - p.dy) / 34;
    _moved += d.abs();
    final dt = math.max(.008, time - _lastTime);
    _speed = _speed * .4 + d / dt * .6;
    _lastY = p.dy;
    _lastTime = time;
    wheel[w].jump(wheel[w].x + d);
  }

  @override
  void up(Offset p) {
    final w = _drag;
    _drag = null;
    if (w == null) {
      if (p.dx > 184) {
        pm = !pm;
        flip.x = .4;
        _dirty = true;
        HapticFeedback.selectionClick();
      }
      return;
    }
    final s = wheel[w];
    if (_moved < .15) {
      // sirf tap: upar ke niche no number
      s.to = (s.x + (p.dy - 105) / 34).roundToDouble();
    } else {
      if (time - _lastTime > .08) _speed = 0;
      s.v = _speed.clamp(-25.0, 25.0);
      s.to = (s.x + s.v * .16).roundToDouble();
    }
    _dirty = true;
  }

  @override
  void cancel() {
    final w = _drag;
    _drag = null;
    if (w != null) wheel[w].to = wheel[w].x.roundToDouble();
  }

  @override
  void step(double dt) {
    for (var w = 0; w < 2; w++) {
      if (_drag != w) wheel[w].step(dt, 150, 22);
      final at = wheel[w].x.round();
      if (at != _seen[w]) {
        _seen[w] = at;
        if (time > .1) HapticFeedback.selectionClick();
      }
    }
    flip.step(dt, 300, 18);
    if (_dirty && _drag == null && wheel.every((s) => s.still)) {
      _dirty = false;
      final h = (wheel[0].to.round() % 12) + 1;
      final m = (wheel[1].to.round() % _count(1)) * minuteStep;
      onChanged?.call(
          TimeOfDay(hour: h % 12 + (pm ? 12 : 0), minute: m));
    }
  }

  @override
  bool get busy =>
      _drag != null || _dirty || !flip.still || wheel.any((s) => !s.still);

  @override
  void paint(Canvas c, Size size) {
    card(c, Rect.fromLTWH(10, 6, size.width - 20, size.height - 24), 24, style);
    const mid = 99.0;
    c.drawRRect(rounded(const Rect.fromLTWH(24, mid - 18, 212, 36), 12),
        Paint()..color = style.accent.withOpacity(style.dark ? .24 : .13));
    c.save();
    c.clipRect(Rect.fromLTWH(10, 14, size.width - 20, size.height - 40));
    for (var w = 0; w < 2; w++) {
      final x = w == 0 ? 74.0 : 150.0;
      final pos = wheel[w].x;
      for (var k = pos.floor() - 2; k <= pos.floor() + 3; k++) {
        final off = k - pos;
        final angle = off * .46;
        if (angle.abs() > 1.45) continue;
        final near = unit(1 - off.abs());
        final n = k % _count(w);
        final text =
            w == 0 ? '${n + 1}' : (n * minuteStep).toString().padLeft(2, '0');
        c.save();
        c.translate(x, mid + math.sin(angle) * 72);
        c.scale(1, math.cos(angle));
        label(c, text, Offset.zero, 17 + 7 * near,
            Color.lerp(style.muted, style.ink, near)!
                .withOpacity(unit(math.cos(angle) * 1.3 - .2)),
            weight: near > .5 ? FontWeight.w800 : FontWeight.w600,
            font: style.font);
        c.restore();
      }
    }
    c.restore();
    label(c, ':', const Offset(112, mid - 1), 24, style.ink,
        weight: FontWeight.w800, font: style.font);
    label(c, pm ? 'PM' : 'AM', const Offset(208, mid), 15 * flip.x, style.accent,
        weight: FontWeight.w800, font: style.font);
  }
}
