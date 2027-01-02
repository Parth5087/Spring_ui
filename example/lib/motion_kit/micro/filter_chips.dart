import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/micro.dart';
import '../core/motion_button.dart';

/// 08 Filters: pasand karo, ganatri sathe badlay
class FilterCloud extends StatefulWidget {
  const FilterCloud({
    super.key,
    this.chips = const ['Pizza', 'Sushi', 'Vegan', 'Tacos', 'Open now', 'Near me'],
    this.count,
    this.onChanged,
    this.onApply,
    this.color,
  });

  final List<String> chips;
  final int Function(Set<String> selected)? count;
  final ValueChanged<Set<String>>? onChanged;
  final VoidCallback? onApply;
  final Color? color;

  @override
  State<FilterCloud> createState() => _FilterState();
}

class _FilterState extends State<FilterCloud> {
  late final _FilterSim _sim = _FilterSim(widget.chips.length);

  @override
  Widget build(BuildContext context) {
    _sim
      ..chips = widget.chips
      ..count = widget.count
      ..onChanged = widget.onChanged
      ..onApply = widget.onApply;
    return MicroCanvas(
        sim: _sim,
        size: const Size(300, 172),
        color: widget.color ?? const Color(0xFF567A00),
        label: 'Filters');
  }
}

class _FilterSim extends MicroSim {
  _FilterSim(int n)
      : mark = List.generate(n, (_) => Spring()),
        squash = List.generate(n, (_) => Spring()),
        rects = List.filled(n, Rect.zero);

  List<String> chips = const [];
  int Function(Set<String>)? count;
  ValueChanged<Set<String>>? onChanged;
  VoidCallback? onApply;
  final selected = <String>{};
  final List<Spring> mark, squash;
  final List<Rect> rects;
  final press = Spring();
  Spring? _shown;
  Rect button = Rect.zero;

  static const _demo = [48, 21, 7, 4, 2, 1, 1];

  int get total =>
      count?.call(selected) ?? _demo[math.min(selected.length, 6)];

  Spring get shown => _shown ??= Spring(total.toDouble());

  @override
  void down(Offset p) {
    if (button.contains(p)) press.to = 1;
  }

  @override
  void cancel() => press.to = 0;

  @override
  void up(Offset p) {
    press.to = 0;
    if (button.contains(p)) {
      HapticFeedback.mediumImpact();
      onApply?.call();
      return;
    }
    for (var i = 0; i < chips.length; i++) {
      if (!rects[i].inflate(4).contains(p)) continue;
      final on = !selected.remove(chips[i]);
      if (on) selected.add(chips[i]);
      mark[i].to = on ? 1 : 0;
      squash[i].v += 6;
      shown.to = total.toDouble();
      HapticFeedback.selectionClick();
      onChanged?.call({...selected});
    }
  }

  @override
  void step(double dt) {
    for (var i = 0; i < mark.length; i++) {
      mark[i].step(dt, 300, 22);
      squash[i].step(dt, 420, 17);
    }
    press.step(dt, 500, 24);
    shown.step(dt, 90, 19);
  }

  @override
  bool get busy =>
      !press.still ||
      !shown.still ||
      mark.any((s) => !s.still) ||
      squash.any((s) => !s.still);

  @override
  void paint(Canvas c, Size size) {
    final base = [
      for (final t in chips) measure(t, 13, FontWeight.w700, style.font) + 24
    ];
    // row nu vibhajan moti size thi, etle chip kudke nahi
    final rows = <List<int>>[[]];
    var used = 0.0;
    for (var i = 0; i < chips.length; i++) {
      final w = base[i];
      // ek row ma be chip pasand thay etli jagya
      if (used + w > size.width - 36 && rows.last.isNotEmpty) {
        rows.add([]);
        used = 0;
      }
      rows.last.add(i);
      used += w + 8;
    }
    var y = 24.0;
    for (final row in rows) {
      final widths = [
        for (final i in row) base[i] + 16 * math.max(0.0, mark[i].x)
      ];
      var x = (size.width -
              widths.fold<double>(0, (a, b) => a + b) -
              8 * (row.length - 1)) /
          2;
      for (var k = 0; k < row.length; k++) {
        final i = row[k];
        final u = unit(mark[i].x);
        rects[i] = Rect.fromLTWH(x, y - 17, widths[k], 34);
        final enter = pop(age, .06 * i);
        c.save();
        scaleAt(c, rects[i].center, (1 + .07 * squash[i].x) * enter,
            (1 - .09 * squash[i].x) * enter);
        final shape = rounded(rects[i], 17);
        outerShadow(c, shape, black(style.dark ? .4 : .11), 5, 6);
        c.drawRRect(shape, Paint()..color = Color.lerp(style.card, style.accent, u)!);
        final text = Color.lerp(style.ink, Colors.white, u)!;
        if (u > .05) {
          tick(c, Offset(x + 18, y), .85 * u, u, text, 2);
        }
        label(c, chips[i], rects[i].center.translate(8 * u, 0), 13, text,
            weight: FontWeight.w700, font: style.font);
        c.restore();
        x += widths[k] + 8;
      }
      y += 42;
    }
    button = Rect.fromCenter(
        center: Offset(size.width / 2, y + 16), width: 180, height: 44);
    c.save();
    scaleAt(c, button.center, 1 - .05 * press.x);
    final shape = rounded(button, 14);
    final dark = style.dark ? style.accent : const Color(0xFF1A2200);
    outerShadow(c, shape, black(.3), 7, 9);
    c.drawRRect(shape, Paint()..color = dark);
    final n = math.max(0.0, shown.x);
    double wide(String t, double size) =>
        measure(t, size, FontWeight.w700, style.font);
    final number = '${n.round()}';
    final left = button.center.dx -
        (wide('Show ', 14) + wide(number, 14.5) + wide(' places', 14)) / 2;
    final y0 = button.center.dy;
    label(c, 'Show ', Offset(left, y0), 14, Colors.white,
        align: 0, weight: FontWeight.w700, font: style.font);
    final mid = left + wide('Show ', 14) + wide(number, 14.5) / 2;
    rollText(c, n, (v) => '$v', Offset(mid, y0), 14.5, Colors.white,
        font: style.font);
    label(c, ' places', Offset(mid + wide(number, 14.5) / 2, y0), 14,
        Colors.white,
        align: 0, weight: FontWeight.w700, font: style.font);
    c.restore();
  }
}
