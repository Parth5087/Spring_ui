import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/micro.dart';
import '../core/motion_button.dart';

/// 04 Checklist: tick thay, chheko lage, ganatri vadhe
class CheckList extends StatefulWidget {
  const CheckList({
    super.key,
    this.title = 'Before the trip',
    this.items = const ['Book the flights', 'Charge the camera', 'Pack light'],
    this.onChanged,
    this.color,
  });

  final String title;
  final List<String> items;
  final ValueChanged<List<bool>>? onChanged;
  final Color? color;

  @override
  State<CheckList> createState() => _CheckState();
}

class _CheckState extends State<CheckList> {
  late final _CheckSim _sim = _CheckSim(widget.items.length);

  @override
  Widget build(BuildContext context) {
    _sim
      ..title = widget.title
      ..items = widget.items
      ..onChanged = widget.onChanged;
    return MicroCanvas(
        sim: _sim,
        size: Size(300, 92 + 40.0 * widget.items.length),
        color: widget.color ?? const Color(0xFFD29100),
        label: widget.title);
  }
}

class _CheckSim extends MicroSim {
  _CheckSim(int n)
      : done = List.filled(n, false),
        mark = List.generate(n, (_) => Spring());

  String title = '';
  List<String> items = const [];
  ValueChanged<List<bool>>? onChanged;
  final List<bool> done;
  final List<Spring> mark;
  final progress = Spring(), counter = Spring();
  double party = 9;

  @override
  void up(Offset p) {
    final i = ((p.dy - 72) / 40).floor();
    if (i < 0 || i >= done.length) return;
    done[i] = !done[i];
    mark[i].to = done[i] ? 1 : 0;
    progress.to = done.where((d) => d).length / done.length;
    counter.to = done.where((d) => d).length.toDouble();
    if (done.every((d) => d)) party = 0;
    HapticFeedback.lightImpact();
    onChanged?.call(List.of(done));
  }

  @override
  void step(double dt) {
    for (final s in mark) {
      s.step(dt, 300, 22);
    }
    progress.step(dt, 180, 20);
    counter.step(dt, 200, 22);
    party += dt;
  }

  @override
  bool get busy =>
      party < 1 ||
      !progress.still ||
      !counter.still ||
      mark.any((s) => !s.still);

  @override
  void paint(Canvas c, Size size) {
    card(c, Rect.fromLTWH(10, 6, size.width - 20, size.height - 22), 20, style);
    label(c, title, const Offset(28, 34), 15, style.ink,
        align: 0, weight: FontWeight.w800, font: style.font);
    final of = 'of ${done.length}';
    label(c, of, Offset(size.width - 28, 34), 12.5, style.muted,
        align: 1, font: style.font);
    rollText(
        c,
        math.max(0.0, counter.x),
        (n) => '$n',
        Offset(size.width - 38 - measure(of, 12.5, FontWeight.w600, style.font), 34),
        14,
        style.ink,
        font: style.font);
    final accent = style.accent;
    final track = Rect.fromLTWH(28, 52, size.width - 56, 5);
    c.drawRRect(rounded(track, 3), Paint()..color = style.fill);
    c.drawRRect(
        rounded(
            Rect.fromLTWH(28, 52, track.width * unit(progress.x), 5), 3),
        Paint()..color = accent);
    for (var i = 0; i < done.length; i++) {
      final y = 92.0 + 40 * i + 14 * (1 - pop(age, .15 + .09 * i));
      final u = mark[i].x;
      final at = Offset(37, y);
      c.drawCircle(at, 9, stroke(Paint()..color = style.muted.withOpacity(.5), 1.6));
      if (u > .01) {
        c.drawCircle(at, 10 * math.max(0.0, u), Paint()..color = accent);
        tick(c, at, 1, (u - .35) / .65, Colors.white);
        final burst = unit(u);
        if (burst < .98 && done[i]) {
          c.drawCircle(
              at, 10 + 10 * burst, stroke(Paint()..color = accent.withOpacity(1 - burst), 2));
        }
      }
      label(c, items[i], Offset(56, y), 14.5,
          Color.lerp(style.ink, style.muted, unit(u))!,
          align: 0, font: style.font);
      final w = measure(items[i], 14.5, FontWeight.w600, style.font);
      if (u > .01) {
        c.drawLine(
            Offset(56, y + 1),
            Offset(56 + w * unit(u), y + 1),
            stroke(Paint()..color = style.muted, 1.5)..strokeCap = StrokeCap.round);
      }
    }
    confetti(c, Offset(size.width / 2, 54), party, style.accent);
  }
}
