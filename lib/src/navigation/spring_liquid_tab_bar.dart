import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'navigation.dart' show NavItem;

// The updated supplied Liquid Tab Bar, kept as close to the original
// single-file code as possible. It needs no package and no shader:
// the bar, glass lens and vector icons are painted in Dart, with a
// real backdrop blur behind the bar. It sits on the host app's own
// background and follows its light/dark theme unless [dark] overrides
// it. Only the public name/API shell and English comments are added
// for the package; look, motion and touch are the supplied ones.

const double _height = 84, _barH = 64, _side = 8, _cy = 42;

/// Liquid-glass tab bar with a clear lens you can tap or drag.
///
/// The lens lifts and stretches with its spring velocity while it
/// travels, magnifying the icon underneath, then settles back into
/// the bar as a resting pill. The ticker stops once the lens has
/// settled, so an idle bar costs no frames.
class SpringLiquidTabBar extends StatefulWidget {
  /// Creates a liquid tab bar.
  const SpringLiquidTabBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height = _height,
    this.enableHaptics = true,
    this.dark,
  }) : assert(items.length == 5, 'SpringLiquidTabBar needs five items');

  /// The five tabs. Labels feed accessibility; the icons are the
  /// designed chat/news/bulb/tick/group vector glyphs, exactly as
  /// supplied.
  final List<NavItem> items;

  /// Selected tab index (controlled).
  final int index;

  /// Called with the new index on tap, and live while the lens drags.
  final ValueChanged<int> onChanged;

  /// Overrides the resting pill tint. Null keeps the original tint
  /// for the current theme.
  final Color? color;

  /// Overall height in logical pixels. The supplied design is 84
  /// tall (a 64 bar with room for the lifted lens and shadow);
  /// other heights scale the whole bar uniformly, keeping the
  /// original proportions.
  final double height;

  /// Whether selection changes may trigger haptic feedback.
  final bool enableHaptics;

  /// Forces the dark or light glass. Null follows the host app theme.
  final bool? dark;

  @override
  State<SpringLiquidTabBar> createState() => _SpringLiquidTabBarState();
}

class _Sim extends ChangeNotifier {
  _Sim(this.sel);
  int sel;
  double x = -1, v = 0, press = 0, pv = 0, hold = 0, dragX = 0, width = 360;
  bool drag = false;

  double get spacing => (width - _side * 2 - 8) / 5.3;
  double get pillW => spacing * 1.3;
  double slot(int i) => _side + 4 + pillW / 2 + i * spacing;
  int near(double px) => ((px - slot(0)) / spacing).round().clamp(0, 4);
  double get target => drag ? dragX : slot(sel);

  bool get settled =>
      !drag &&
      hold <= 0 &&
      (target - x).abs() < .05 &&
      v.abs() < .5 &&
      press.abs() < .002 &&
      pv.abs() < .02;

  void layout(double w) {
    if (w == width && x >= 0) return;
    width = w;
    x = slot(sel);
    v = 0;
  }

  void step(double dt) {
    final t = target;
    v += ((t - x) * (drag ? 520 : 260) - v * (drag ? 40 : 25)) * dt;
    x += v * dt;
    if (hold > 0) hold -= dt;
    final lifted = drag || hold > 0 || (t - x).abs() > 8;
    pv += (((lifted ? 1 : 0) - press) * 380 - pv * 28) * dt;
    press += pv * dt;
  }

  void advance(double dt) {
    var left = math.min(dt, .033);
    while (left > 0) {
      final h = math.min(left, 1 / 240);
      step(h);
      left -= h;
    }
    notifyListeners();
  }

  Rect get bar {
    final s = 1 + .03 * press;
    return Rect.fromCenter(
        center: Offset(width / 2, _cy),
        width: (width - _side * 2) * s,
        height: _barH * s);
  }
}

class _SpringLiquidTabBarState extends State<SpringLiquidTabBar>
    with SingleTickerProviderStateMixin {
  late final _Sim sim = _Sim(widget.index.clamp(0, 4));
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
  void didUpdateWidget(SpringLiquidTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = widget.index.clamp(0, 4);
    if (index != sim.sel) {
      sim.sel = index;
      sim.hold = .2;
      _wake();
    }
  }

  @override
  void dispose() {
    ticker.dispose();
    sim.dispose();
    super.dispose();
  }

  void _wake() {
    if (MediaQuery.disableAnimationsOf(context)) {
      // Reduced motion: settle on the selected tab without animating.
      sim.x = sim.target;
      sim.v = 0;
      sim.press = 0;
      sim.pv = 0;
      sim.hold = 0;
      sim.notifyListeners();
      return;
    }
    if (!ticker.isActive) {
      last = Duration.zero;
      ticker.start();
    }
  }

  void _select(int i) {
    if (i == sim.sel) return;
    sim.sel = i;
    if (widget.enableHaptics) HapticFeedback.selectionClick();
    widget.onChanged(i);
  }

  void _down(double px) {
    sim.hold = .2;
    _select(sim.near(px));
    _wake();
  }

  void _drag(double px) {
    sim.drag = true;
    sim.dragX = px.clamp(sim.slot(0), sim.slot(4));
    _select(sim.near(px));
    _wake();
  }

  void _end() {
    if (!sim.drag) return;
    sim.drag = false;
    sim.hold = .1;
    _wake();
  }

  @override
  Widget build(BuildContext context) {
    final dark =
        widget.dark ?? Theme.of(context).brightness == Brightness.dark;
    final scale = widget.height / _height;
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 400 * scale),
        child: LayoutBuilder(builder: (context, box) {
          final width = box.maxWidth.isFinite ? box.maxWidth / scale : 400.0;
          sim.layout(width);
          return SizedBox(
            width: box.maxWidth.isFinite ? box.maxWidth : 400 * scale,
            height: widget.height,
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: width,
                height: _height,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _down(d.localPosition.dx),
                  onHorizontalDragStart: (d) => _drag(d.localPosition.dx),
                  onHorizontalDragUpdate: (d) => _drag(d.localPosition.dx),
                  onHorizontalDragEnd: (_) => _end(),
                  onHorizontalDragCancel: _end,
                child: Stack(clipBehavior: Clip.none, children: [
                  // Real blur behind the bar.
                  AnimatedBuilder(
                    animation: sim,
                    builder: (context, child) =>
                        Positioned.fromRect(rect: sim.bar, child: child!),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(40),
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _Painter(sim, dark, widget.color),
                    ),
                  ),
                  ..._semantics(),
                ]),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  /// Accessibility buttons over the five slots, using the item
  /// labels. They do not intercept touch; the gesture detector
  /// underneath keeps the supplied tap/drag behaviour.
  List<Widget> _semantics() {
    return [
      for (var i = 0; i < 5; i++)
        Positioned(
          left: sim.slot(i) - sim.spacing / 2,
          top: _cy - _barH / 2,
          width: sim.spacing,
          height: _barH,
          child: IgnorePointer(
            ignoringSemantics: false,
            child: AnimatedBuilder(
              animation: sim,
              builder: (context, child) => Semantics(
                button: true,
                selected: i == sim.sel,
                label: widget.items[i].label,
                onTap: () {
                  sim.hold = .2;
                  _select(i);
                  _wake();
                },
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
    ];
  }
}

class _Painter extends CustomPainter {
  _Painter(this.sim, this.dark, this.color) : super(repaint: sim);
  final _Sim sim;
  final bool dark;
  final Color? color;

  static RRect _pill(Rect r) =>
      RRect.fromRectAndRadius(r, Radius.circular(r.height / 2));

  // Shadow only outside the shape.
  void _shadow(Canvas c, RRect shape, double dy, double sigma, double alpha) {
    c.save();
    c.clipPath(Path.combine(
        PathOperation.difference,
        Path()..addRect(shape.outerRect.inflate(40)),
        Path()..addRRect(shape)));
    c.drawRRect(
        shape.shift(Offset(0, dy)),
        Paint()
          ..color = Colors.black.withValues(alpha: alpha.clamp(0.0, 1.0))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma));
    c.restore();
  }

  void _rim(Canvas c, RRect shape, List<Color> colors, List<double> stops,
      double w) {
    c.drawRRect(
        shape.deflate(w / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..shader = ui.Gradient.linear(shape.outerRect.topCenter,
              shape.outerRect.bottomCenter, colors, stops));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final p = sim.press.clamp(0.0, 1.0);
    final on = (p * 2.2).clamp(0.0, 1.0);
    final bar = _pill(sim.bar);
    Color w(double a) =>
        Colors.white.withValues(alpha: a.clamp(0.0, 1.0));
    Color k(double a) =>
        Colors.black.withValues(alpha: a.clamp(0.0, 1.0));

    // ---- bar ----
    _shadow(canvas, bar, 8, 12, dark ? .45 : .10);
    canvas.drawRRect(
        bar,
        Paint()
          ..shader = ui.Gradient.linear(
              bar.outerRect.topCenter, bar.outerRect.bottomCenter, [
            dark
                ? Color.lerp(const Color(0xD92A2A2E), const Color(0xE6393A3E), p)!
                : w(.86),
            dark
                ? Color.lerp(const Color(0xD9222225), const Color(0xE6323337), p)!
                : w(.74),
          ]));
    _rim(
        canvas,
        bar,
        dark ? [w(.30), w(.06), w(.16)] : [w(1), k(.07), k(.14)],
        const [0, .5, 1],
        1);

    // ---- resting grey pill while the lens is not lifted ----
    final ctr = Offset(sim.x, _cy);
    if (p < .5) {
      final alpha = ((dark ? .48 : .085) * (1 - p * 2)).clamp(0.0, 1.0);
      canvas.drawRRect(
          _pill(Rect.fromCenter(center: ctr, width: sim.pillW, height: 54)),
          Paint()
            ..color = color?.withValues(alpha: alpha) ?? k(alpha));
    }

    // ---- glass lens ----
    final st = (sim.v.abs() / 3200).clamp(0.0, .18);
    final lens = _pill(Rect.fromCenter(
        center: ctr,
        width: ui.lerpDouble(sim.pillW, sim.pillW * 1.24, p)! * (1 + st),
        height: ui.lerpDouble(54, 74, p)! * (1 - st * .45)));
    if (on > 0) {
      _shadow(canvas, lens, 7, 9, (dark ? .50 : .14) * on);
      final r = lens.outerRect;
      canvas.drawRRect(
          lens,
          Paint()
            ..shader = ui.Gradient.linear(
                r.topCenter,
                r.bottomCenter,
                dark
                    ? [
                        const Color(0xFF303034).withValues(alpha: on),
                        const Color(0xFF3C3D42).withValues(alpha: on),
                        const Color(0xFF303034).withValues(alpha: on),
                      ]
                    : [
                        const Color(0xFFF6F7F9).withValues(alpha: .97 * on),
                        const Color(0xFFFFFFFF).withValues(alpha: .97 * on),
                        const Color(0xFFF3F4F7).withValues(alpha: .97 * on),
                      ],
                const [0, .5, 1]));
    }

    // ---- icons (vector, so always sharp) ----
    final ink = dark ? const Color(0xFFF4F4F6) : const Color(0xFF0E0F12);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = ink;
    final s = 1 + .03 * sim.press;
    for (var i = 0; i < 5; i++) {
      final ix = size.width / 2 + (sim.slot(i) - size.width / 2) * s;
      final near = (1 - (ix - sim.x).abs() / sim.spacing).clamp(0.0, 1.0);
      final zoom = 1 + .17 * p * near * near * (3 - 2 * near);
      canvas.save();
      canvas.translate(ix, _cy);
      canvas.scale(zoom * 1.05);
      for (final path in _icons[i]) {
        canvas.drawPath(path, pen);
      }
      canvas.restore();
    }

    // ---- glass rim, on top ----
    if (on > 0) {
      final r = lens.outerRect;
      canvas.save();
      canvas.clipRRect(lens);
      // Soft inner rim, so the glass thickness shows.
      canvas.drawRRect(
          lens.deflate(1.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5)
            ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, [
              k((dark ? .75 : .09) * on),
              k(0),
              k((dark ? .70 : .08) * on),
            ], const [
              0,
              .5,
              1
            ]));
      // Rainbow-like refraction.
      final a = (dark ? .55 : .6) * on;
      canvas.drawRRect(
          lens.deflate(3),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2)
            ..shader = ui.Gradient.sweep(
                r.center,
                [
                  const Color(0x0000C8FF),
                  const Color(0xFF00C8FF).withValues(alpha: a * .8),
                  const Color(0xFFB46CFF).withValues(alpha: a),
                  const Color(0xFFFF6B8A).withValues(alpha: a * .8),
                  const Color(0x00FFB000),
                  const Color(0xFFFFC53D).withValues(alpha: a * .8),
                  const Color(0xFF52E08A).withValues(alpha: a),
                  const Color(0xFF00C8FF).withValues(alpha: a * .8),
                  const Color(0x0000C8FF),
                ],
                const [0, .12, .25, .38, .5, .62, .75, .88, 1]));
      canvas.restore();
      _rim(
          canvas,
          lens,
          dark
              ? [w(.42 * on), w(.04 * on), w(.28 * on)]
              : [k(.16 * on), k(.10 * on), k(.20 * on)],
          const [0, .5, 1],
          1);
      _rim(
          canvas,
          lens.deflate(1),
          [w((dark ? .14 : 1) * on), w(0), w((dark ? .10 : .9) * on)],
          const [0, .45, 1],
          1.2);
    }
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.dark != dark || old.sim != sim || old.color != color;
}

// ---- icons : 24 x 24, center (0,0) ----
RRect _rr(double l, double t, double r, double b, double rad) =>
    RRect.fromLTRBR(l, t, r, b, Radius.circular(rad));

final List<List<Path>> _icons = [
  // chat
  [
    Path()
      ..moveTo(-8.4, 5.6)
      ..cubicTo(-9.9, 3.8, -10.8, 1.6, -10.8, -.8)
      ..cubicTo(-10.8, -6.4, -5.9, -10.6, .3, -10.6)
      ..cubicTo(6.5, -10.6, 11.4, -6.4, 11.4, -.8)
      ..cubicTo(11.4, 4.8, 6.5, 9, .3, 9)
      ..cubicTo(-1.3, 9, -2.8, 8.8, -4.1, 8.3)
      ..lineTo(-10, 10.4)
      ..close()
  ],
  // news
  [
    Path()..addRRect(_rr(-6.5, -11, 11.5, 11, 3.4)),
    Path()
      ..moveTo(-6.5, -4.5)
      ..lineTo(-8.2, -4.5)
      ..quadraticBezierTo(-11.2, -4.5, -11.2, -1.5)
      ..lineTo(-11.2, 7.6)
      ..quadraticBezierTo(-11.2, 11, -7.8, 11)
      ..lineTo(-4, 11),
    Path()
      ..moveTo(-1.6, -5)
      ..lineTo(6.6, -5)
      ..moveTo(-1.6, -.2)
      ..lineTo(2.4, -.2),
  ],
  // bulb
  [
    Path()
      ..moveTo(-4, 8.6)
      ..lineTo(-4, 6)
      ..cubicTo(-4, 3.6, -8.2, 1.6, -8.2, -3.2)
      ..cubicTo(-8.2, -7.6, -4.6, -11.2, 0, -11.2)
      ..cubicTo(4.6, -11.2, 8.2, -7.6, 8.2, -3.2)
      ..cubicTo(8.2, 1.6, 4, 3.6, 4, 6)
      ..lineTo(4, 8.6)
      ..close(),
    Path()
      ..moveTo(-2.6, 11.4)
      ..lineTo(2.6, 11.4),
  ],
  // tick box
  [
    Path()..addRRect(_rr(-10.5, -10.5, 10.5, 10.5, 4)),
    Path()
      ..moveTo(-4.8, .4)
      ..lineTo(-1.4, 3.8)
      ..lineTo(5, -3.4),
  ],
  // group
  [
    Path()
      ..moveTo(-2.2, 9.2)
      ..cubicTo(-5, 8.4, -5.8, 4.6, -3.4, 1.6)
      ..cubicTo(-4.6, -3, -2.6, -10, 3.2, -10)
      ..cubicTo(9, -10, 11, -3, 9.8, 1.6)
      ..cubicTo(12.2, 4.6, 11.4, 8.4, 8.6, 9.2)
      ..quadraticBezierTo(8, 11.6, 6.2, 11.2)
      ..quadraticBezierTo(4.8, 10.9, 4.8, 9.4)
      ..lineTo(1.6, 9.4)
      ..quadraticBezierTo(1.6, 10.9, .2, 11.2)
      ..quadraticBezierTo(-1.6, 11.6, -2.2, 9.2)
      ..close(),
    Path()
      ..moveTo(-5.4, 9.8)
      ..quadraticBezierTo(-6.4, 11.8, -7.8, 11)
      ..quadraticBezierTo(-8.6, 10.4, -8.4, 9)
      ..cubicTo(-11.2, 8, -12, 4.6, -9.6, 1.6)
      ..cubicTo(-10.8, -2.6, -9.2, -9, -4.4, -9.8),
  ],
];
