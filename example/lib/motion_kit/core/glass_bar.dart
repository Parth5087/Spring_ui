// 4 glass nav bars no common paayo: physics, gesture, blur, icons.
// Widget potani bahar kai dortu nathi (clear background).
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

const double barHeight = 110, barTop = 42, barBody = 60, barSide = 6;
const double barCy = barTop + barBody / 2;

class Spring {
  Spring([this.x = 0]);
  double x, v = 0;
  void to(double target, double k, double d, double dt) {
    v += ((target - x) * k - v * d) * dt;
    x += v * dt;
  }

  bool at(double target) => (target - x).abs() < .05 && v.abs() < .5;
}

class BarSim extends ChangeNotifier {
  BarSim(this.sel, {this.named = false, this.hops = false})
      : on = List.generate(4, (i) => Spring(i == sel ? 1 : 0));

  int sel;
  final bool named, hops;
  double width = 0, hopU = 1, from = 0, dragX = 0;
  bool drag = false;
  final x = Spring(), lift = Spring(), squash = Spring();
  final pillL = Spring(), pillR = Spring();
  final List<Spring> on;

  double slot(int i) => barSide + (width - barSide * 2) * (i + .5) / 4;

  /// Name Pill: pasand thayeli jagya pahoḷi
  List<Rect> get pills {
    final raw = [for (final o in on) 1 + 1.3 * o.x.clamp(0.0, 1.0)];
    final sum = raw.reduce((a, b) => a + b);
    var left = barSide + 5;
    return [
      for (final r in raw)
        () {
          final w = r * (width - barSide * 2 - 10) / sum;
          final rect = Rect.fromLTWH(left, barTop + 6, w, barBody - 12);
          left += w;
          return rect;
        }()
    ];
  }

  int near(double px) {
    if (named) {
      final p = pills;
      for (var i = 0; i < 4; i++) {
        if (px < p[i].right) return i;
      }
      return 3;
    }
    return ((px - barSide) / ((width - barSide * 2) / 4)).floor().clamp(0, 3);
  }

  double get hopX {
    final e =
        hopU < .5 ? 2 * hopU * hopU : 1 - math.pow(-2 * hopU + 2, 2) / 2;
    return from + (slot(sel) - from) * e.toDouble();
  }

  double get hopY => barCy - 32 - 16 * math.sin(math.pi * hopU);

  void layout(double w) {
    if (w == width) return;
    width = w;
    x.x = slot(sel);
    from = x.x;
    pillL.x = pills[sel].left;
    pillR.x = pills[sel].right;
  }

  void select(int i) {
    if (i == sel) return;
    if (hops) {
      from = hopX;
      hopU = 0;
    }
    sel = i;
    HapticFeedback.selectionClick();
  }

  double get _target => drag ? dragX : slot(sel);

  bool get settled {
    if (drag || hopU < 1 || !x.at(_target) || !squash.at(0) || !lift.at(0)) {
      return false;
    }
    for (var i = 0; i < 4; i++) {
      if (!on[i].at(i == sel ? 1 : 0)) return false;
    }
    final p = pills[sel];
    return pillL.at(p.left) && pillR.at(p.right);
  }

  void advance(double seconds) {
    var left = math.min(seconds, .033);
    while (left > 0) {
      final dt = math.min(left, 1 / 240);
      left -= dt;
      final t = _target;
      x.to(t, 260, drag ? 34 : 23, dt);
      lift.to(drag || (t - x.x).abs() > 8 ? 1 : 0, 380, 28, dt);
      if (hopU < 1) {
        hopU = math.min(1, hopU + dt / .52);
        if (hopU >= 1) {
          squash.v += 6;
          HapticFeedback.lightImpact();
        }
      }
      squash.to(0, 320, 15, dt);
      for (var i = 0; i < 4; i++) {
        on[i].to(i == sel ? 1 : 0, 230, 26, dt);
      }
      final p = pills[sel];
      final right = p.center.dx > (pillL.x + pillR.x) / 2;
      pillL.to(p.left, right ? 190 : 380, right ? 24 : 31, dt);
      pillR.to(p.right, right ? 380 : 190, right ? 31 : 24, dt);
    }
    notifyListeners();
  }
}

/// Theme pramane rang
class BarStyle {
  const BarStyle(this.dark, this.accent);
  final bool dark;
  final Color accent;

  Color get ink => dark ? const Color(0xFFF4F4F6) : const Color(0xFF0E0F12);
  Color get muted => ink.withOpacity(.55);
  Color w(double a) => Colors.white.withOpacity(a.clamp(0.0, 1.0));
  Color k(double a) => Colors.black.withOpacity(a.clamp(0.0, 1.0));
}

RRect pillShape(Rect r) =>
    RRect.fromRectAndRadius(r, Radius.circular(r.height / 2));

Rect barRect(double width) =>
    Rect.fromLTWH(barSide, barTop, width - barSide * 2, barBody);

/// Aakar ni bahar j padchhayo (glass andar thi saaf rahe)
void paintShadow(
    Canvas c, Path shape, double dy, double sigma, double alpha) {
  c.save();
  c.clipPath(Path.combine(PathOperation.difference,
      Path()..addRect(shape.getBounds().inflate(40)), shape));
  c.drawPath(
      shape.shift(Offset(0, dy)),
      Paint()
        ..color = Colors.black.withOpacity(alpha.clamp(0.0, 1.0))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma));
  c.restore();
}

void paintRim(Canvas c, Path shape, List<Color> colors, double width) {
  final r = shape.getBounds();
  c.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = ui.Gradient.linear(
            r.topCenter, r.bottomCenter, colors, const [0, .5, 1]));
}

void paintGlass(Canvas c, Path shape, BarStyle s) {
  paintShadow(c, shape, 8, 11, s.dark ? .45 : .14);
  final r = shape.getBounds();
  c.drawPath(
      shape,
      Paint()
        ..shader = ui.Gradient.linear(
            r.topCenter,
            r.bottomCenter,
            s.dark
                ? const [Color(0xC72E2F34), Color(0xC71F2024)]
                : [s.w(.80), s.w(.62)]));
  paintRim(
      c,
      shape,
      s.dark ? [s.w(.32), s.w(.07), s.w(.17)] : [s.w(1), s.k(.08), s.k(.16)],
      1);
}

/// Icon: 0 home, 1 search, 2 bookmark, 3 person (24 x 24)
void paintIcon(Canvas c, int i, Offset at, Color color, [double scale = 1]) {
  final pen = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.1
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color;
  c.save();
  c.translate(at.dx, at.dy);
  c.scale(scale);
  c.drawPath(_icons[i], pen);
  c.restore();
}

final List<Path> _icons = [
  Path()
    ..moveTo(-9, -1.5)
    ..lineTo(0, -9.5)
    ..lineTo(9, -1.5)
    ..lineTo(9, 9)
    ..lineTo(3, 9)
    ..lineTo(3, 2.5)
    ..lineTo(-3, 2.5)
    ..lineTo(-3, 9)
    ..lineTo(-9, 9)
    ..close(),
  Path()
    ..addOval(Rect.fromCircle(center: const Offset(-2, -2), radius: 7))
    ..moveTo(3.2, 3.2)
    ..lineTo(9, 9),
  Path()
    ..moveTo(-6.5, -9.5)
    ..lineTo(6.5, -9.5)
    ..lineTo(6.5, 9.5)
    ..lineTo(0, 4.5)
    ..lineTo(-6.5, 9.5)
    ..close(),
  Path()
    ..addOval(Rect.fromCircle(center: const Offset(0, -5), radius: 4.5))
    ..moveTo(-8.5, 9.5)
    ..cubicTo(-7.5, 1, 7.5, 1, 8.5, 9.5),
];

typedef BarPaint = void Function(Canvas canvas, BarSim sim, BarStyle style);

class GlassBar extends StatefulWidget {
  const GlassBar({
    super.key,
    required this.painter,
    this.shape,
    this.named = false,
    this.hops = false,
    this.initialIndex = 0,
    this.onChanged,
    this.accent,
    this.dark,
  });

  final BarPaint painter;
  final Path Function(BarSim sim)? shape;
  final bool named, hops;
  final int initialIndex;
  final ValueChanged<int>? onChanged;
  final Color? accent;
  final bool? dark;

  @override
  State<GlassBar> createState() => _GlassBarState();
}

class _GlassBarState extends State<GlassBar>
    with SingleTickerProviderStateMixin {
  late final sim =
      BarSim(widget.initialIndex, named: widget.named, hops: widget.hops);
  late final Ticker ticker;
  Duration last = Duration.zero;

  @override
  void initState() {
    super.initState();
    ticker = createTicker((e) {
      sim.advance((e - last).inMicroseconds / 1e6);
      last = e;
      if (sim.settled) ticker.stop();
    });
  }

  @override
  void dispose() {
    ticker.dispose();
    sim.dispose();
    super.dispose();
  }

  void _wake() {
    if (!ticker.isActive) {
      last = Duration.zero;
      ticker.start();
    }
  }

  void _select(int i) {
    if (i != sim.sel) {
      sim.select(i);
      widget.onChanged?.call(i);
    }
    _wake();
  }

  void _drag(double px) {
    sim.drag = true;
    sim.dragX = px.clamp(sim.slot(0), sim.slot(3));
    _select(sim.near(px));
  }

  void _end() {
    if (!sim.drag) return;
    sim.drag = false;
    _wake();
  }

  Path _shape() =>
      widget.shape?.call(sim) ??
      (Path()..addRRect(pillShape(barRect(sim.width))));

  @override
  Widget build(BuildContext context) {
    final dark =
        widget.dark ?? Theme.of(context).brightness == Brightness.dark;
    final style = BarStyle(
        dark,
        widget.accent ??
            (dark ? const Color(0xFF2DD4BF) : const Color(0xFF0A78FF)));
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: LayoutBuilder(builder: (context, box) {
          sim.layout(box.maxWidth);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _select(sim.near(d.localPosition.dx)),
            onHorizontalDragStart: (d) => _drag(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => _drag(d.localPosition.dx),
            onHorizontalDragEnd: (_) => _end(),
            onHorizontalDragCancel: _end,
            child: SizedBox(
              width: box.maxWidth,
              height: barHeight,
              child: Stack(children: [
                // pachal je hoy tene asli blur
                Positioned.fill(
                  child: ClipPath(
                    clipper: _Clip(sim, _shape),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(
                      painter: _Painter(sim, style, widget.painter)),
                ),
              ]),
            ),
          );
        }),
      ),
    );
  }
}

class _Clip extends CustomClipper<Path> {
  _Clip(this.sim, this.build) : super(reclip: sim);
  final BarSim sim;
  final Path Function() build;

  @override
  Path getClip(Size size) => build();

  @override
  bool shouldReclip(_Clip old) => true;
}

class _Painter extends CustomPainter {
  _Painter(this.sim, this.style, this.draw) : super(repaint: sim);
  final BarSim sim;
  final BarStyle style;
  final BarPaint draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, sim, style);

  @override
  bool shouldRepaint(_Painter old) =>
      old.style.dark != style.dark || old.style.accent != style.accent;
}
