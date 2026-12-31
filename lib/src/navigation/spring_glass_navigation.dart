import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/glass.dart';
import '../theme/spring_palettes.dart';
import 'navigation.dart' show NavItem;

// The four liquid-glass navigation bars (Glass Lens, Hop, Liquid
// Notch, Name Pill), painted in Dart in the same glass family as
// SpringLiquidTabBar: a 64 tall bar over a real backdrop blur
// (sigma 18), a clean translucent white (light) / smoked (dark)
// gradient, a thin rim and a soft shadow, with crisp vector icons.
// There is no background, feed or colour blob of their own — the
// bars sit directly on the host app's background and follow its
// light/dark theme and selected palette. No shader, no package.

const double _barH = 64, _side = 8;

enum _GlassNavKind { lens, hop, notch, pill }

extension on _GlassNavKind {
  /// Overall height: the 84 of the Liquid Tab Bar, plus headroom
  /// above the bar for the travelling ball / bump.
  double get naturalHeight => switch (this) {
        _GlassNavKind.lens => 84,
        _GlassNavKind.hop => 124,
        _GlassNavKind.notch => 108,
        _GlassNavKind.pill => 84,
      };

  /// Bar centre line inside the widget.
  double get cy => naturalHeight - 42;
}

class _Spring {
  _Spring([this.x = 0]);

  double x;
  double v = 0;

  void to(double target, double k, double d, double dt) {
    v += ((target - x) * k - v * d) * dt;
    x += v * dt;
  }

  bool near(double target) => (target - x).abs() < 0.05 && v.abs() < 0.5;
}

/// Spring simulation for one bar. Only the springs its mechanism
/// needs move; the ticker stops once everything has settled.
class _Sim extends ChangeNotifier {
  _Sim(this.kind, this.sel);

  final _GlassNavKind kind;
  int sel;
  double width = 390;
  bool drag = false;
  double dragX = 0;
  double hold = 0;

  final lens = _Spring();
  final press = _Spring();
  final squash = _Spring();
  final notch = _Spring();
  final pillL = _Spring();
  final pillR = _Spring();
  final on4 = [_Spring(), _Spring(), _Spring(), _Spring()];
  double _hopFrom = 0;
  double _hopTo = 0;
  double hopU = 1;
  bool _placed = false;

  /// Set for one frame when the hop ball lands (landing haptic).
  bool landed = false;

  double get barW => width - _side * 2;
  double slot(int i) => _side + barW * (i + 0.5) / 4;
  int near(double px) =>
      ((px - slot(0)) / (barW / 4)).round().clamp(0, 3).toInt();

  double get hopX {
    final u = hopU;
    final e = u < 0.5 ? 2 * u * u : 1 - math.pow(-2 * u + 2, 2) / 2;
    return _hopFrom + (_hopTo - _hopFrom) * e;
  }

  /// Name pill: each tab's left edge, width and "on" amount (0..1).
  List<({double left, double width, double on})> pillSlots() {
    final w = [for (final s in on4) s.x.clamp(0.0, 1.0).toDouble()];
    final raw = [for (final v in w) 64 + 99 * v];
    final sum = raw.reduce((a, b) => a + b);
    var x = _side + 6;
    final result = <({double left, double width, double on})>[];
    for (var i = 0; i < 4; i++) {
      final slotWidth = raw[i] * (barW - 12) / sum;
      result.add((left: x, width: slotWidth, on: w[i]));
      x += slotWidth;
    }
    return result;
  }

  void layout(double w) {
    if (_placed && w == width) return;
    width = w;
    _placed = true;
    snap();
  }

  void select(int i) {
    if (i == sel) return;
    if (kind == _GlassNavKind.hop) {
      _hopFrom = hopX;
      _hopTo = slot(i);
      hopU = 0;
    }
    sel = i;
    hold = 0.2;
  }

  /// Snaps every spring onto the selected tab (reduced motion,
  /// first layout, width change).
  void snap() {
    lens.x = slot(sel);
    lens.v = 0;
    press.x = 0;
    press.v = 0;
    squash.x = 0;
    squash.v = 0;
    notch.x = slot(sel);
    notch.v = 0;
    _hopFrom = slot(sel);
    _hopTo = slot(sel);
    hopU = 1;
    for (var i = 0; i < 4; i++) {
      on4[i].x = i == sel ? 1 : 0;
      on4[i].v = 0;
    }
    final s = pillSlots();
    pillL.x = s[sel].left;
    pillL.v = 0;
    pillR.x = s[sel].left + s[sel].width;
    pillR.v = 0;
    hold = 0;
    drag = false;
    notifyListeners();
  }

  bool get settled {
    if (drag || hold > 0) return false;
    return switch (kind) {
      _GlassNavKind.lens =>
        lens.near(slot(sel)) && press.x.abs() < 0.002 && press.v.abs() < 0.02,
      _GlassNavKind.hop =>
        hopU >= 1 && squash.x.abs() < 0.002 && squash.v.abs() < 0.02,
      _GlassNavKind.notch => notch.near(slot(sel)),
      _GlassNavKind.pill => pillSlots().indexed.every(
            (e) => on4[e.$1].near(e.$1 == sel ? 1 : 0),
          ) &&
          pillL.near(pillSlots()[sel].left) &&
          pillR.near(pillSlots()[sel].left + pillSlots()[sel].width),
    };
  }

  void advance(double frame) {
    var dt = math.min(frame, 0.033);
    while (dt > 0) {
      final h = math.min(dt, 1 / 240);
      _step(h);
      dt -= h;
    }
    notifyListeners();
  }

  void _step(double dt) {
    if (hold > 0) hold -= dt;
    switch (kind) {
      case _GlassNavKind.lens:
        final target = drag ? dragX : slot(sel);
        lens.to(target, drag ? 520 : 260, drag ? 30 : 22, dt);
        final lifted = drag || hold > 0 || (target - lens.x).abs() > 8;
        press.to(lifted ? 1 : 0, 380, 28, dt);
      case _GlassNavKind.hop:
        if (hopU < 1) {
          hopU = math.min(1, hopU + dt / 0.56);
          if (hopU >= 1) {
            squash.v += 7;
            landed = true;
          }
        }
        squash.to(0, 320, 15, dt);
      case _GlassNavKind.notch:
        notch.to(slot(sel), 170, 19, dt);
      case _GlassNavKind.pill:
        for (var i = 0; i < 4; i++) {
          on4[i].to(sel == i ? 1 : 0, 230, 26, dt);
        }
        final target = pillSlots()[sel];
        final l = target.left;
        final r = target.left + target.width;
        final right = (l + r) / 2 > (pillL.x + pillR.x) / 2;
        pillL.to(l, right ? 190 : 380, right ? 24 : 31, dt);
        pillR.to(r, right ? 380 : 190, right ? 31 : 24, dt);
    }
  }
}

/// Shared base for the four liquid-glass bars.
abstract class _GlassNavBarBase extends StatefulWidget {
  const _GlassNavBarBase({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    required this.height,
    this.enableHaptics = true,
  }) : assert(items.length == 4, 'Glass nav bars need four items');

  /// The four tabs (icon + label).
  final List<NavItem> items;

  /// Selected tab index (controlled).
  final int index;

  /// Called with the new index on tap, and live while dragging.
  final ValueChanged<int> onChanged;

  /// Accent colour (selected icon, hop ball, name pill). Null uses
  /// the selected palette's primary colour.
  final Color? color;

  /// Overall height in logical pixels; other heights scale the
  /// whole bar uniformly, keeping the designed proportions.
  final double height;

  /// Whether selection changes and landings may trigger haptics.
  final bool enableHaptics;

  _GlassNavKind get kind;

  @override
  State<_GlassNavBarBase> createState() => _GlassNavBarState();
}

/// Liquid-glass bar with a clear lens you can tap or drag between
/// tabs. The lens lifts and stretches with its spring velocity, the
/// selected icon stays visible through the glass in the accent
/// colour, and it settles back into the bar. It sits on the host
/// app's background and follows its theme; no shader, no package.
class SpringGlassLensNavBar extends _GlassNavBarBase {
  /// Creates a glass lens navigation bar.
  const SpringGlassLensNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height = 84,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.lens;
}

/// Liquid-glass bar whose accent ball hops between tabs, arcing up
/// out of the bar and squashing on landing with a light haptic. It
/// sits on the host app's background and follows its theme; no
/// shader, no package.
class SpringHopGlassNavBar extends _GlassNavBarBase {
  /// Creates a hop glass navigation bar.
  const SpringHopGlassNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height = 124,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.hop;
}

/// Liquid-glass bar with a liquid bump that melts along its top
/// edge from tab to tab, carrying a clean disc with the selected
/// icon. It sits on the host app's background and follows its
/// theme; no shader, no package.
class SpringLiquidNotchNavBar extends _GlassNavBarBase {
  /// Creates a liquid notch navigation bar.
  const SpringLiquidNotchNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height = 108,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.notch;
}

/// Liquid-glass bar whose selected tab expands into an accent name
/// pill showing its icon and label; the pill's edges spring at
/// different rates so it stretches toward the new tab. It sits on
/// the host app's background and follows its theme; no shader, no
/// package.
class SpringNamePillNavBar extends _GlassNavBarBase {
  /// Creates a name pill navigation bar.
  const SpringNamePillNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height = 84,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.pill;
}

class _GlassNavBarState extends State<_GlassNavBarBase>
    with SingleTickerProviderStateMixin {
  late final _Sim _sim = _Sim(widget.kind, _clampedIndex);
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  int get _clampedIndex => widget.index.clamp(0, 3).toInt();

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _sim.advance((elapsed - _last).inMicroseconds / 1e6);
      _last = elapsed;
      if (_sim.landed) {
        _sim.landed = false;
        if (widget.enableHaptics) HapticFeedback.lightImpact();
      }
      if (_sim.settled) _ticker.stop();
    });
  }

  @override
  void didUpdateWidget(_GlassNavBarBase oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_clampedIndex != _sim.sel) {
      _sim.select(_clampedIndex);
      _wake();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _sim.dispose();
    super.dispose();
  }

  void _wake() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _sim.snap();
      return;
    }
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _select(int i) {
    if (i == _sim.sel) return;
    _sim.select(i);
    if (widget.enableHaptics) HapticFeedback.selectionClick();
    widget.onChanged(i);
  }

  int _tabAt(double px) {
    if (widget.kind == _GlassNavKind.pill) {
      final slots = _sim.pillSlots();
      for (var i = 0; i < 4; i++) {
        if (px >= slots[i].left && px < slots[i].left + slots[i].width) {
          return i;
        }
      }
    }
    return _sim.near(px);
  }

  void _down(double px) {
    _sim.hold = 0.2;
    if (widget.kind == _GlassNavKind.lens) {
      _sim.drag = true;
      _sim.dragX = px.clamp(_sim.slot(0), _sim.slot(3)).toDouble();
    }
    _select(_tabAt(px));
    _wake();
  }

  void _drag(double px) {
    if (widget.kind == _GlassNavKind.lens) {
      _sim.drag = true;
      _sim.dragX = px.clamp(_sim.slot(0), _sim.slot(3)).toDouble();
    }
    _select(_tabAt(px));
    _wake();
  }

  void _end() {
    if (!_sim.drag) return;
    _sim.drag = false;
    _sim.hold = 0.1;
    _wake();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.springIsDark;
    final accent = widget.color ?? context.springPrimary;
    final natural = widget.kind.naturalHeight;
    final scale = widget.height / natural;
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 400 * scale),
        child: LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth.isFinite
                ? math.min(box.maxWidth / scale, 400.0)
                : 400.0;
            _sim.layout(width);
            return SizedBox(
              width: width * scale,
              height: widget.height,
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: width,
                  height: natural,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) => _down(d.localPosition.dx),
                    onHorizontalDragStart: (d) => _drag(d.localPosition.dx),
                    onHorizontalDragUpdate: (d) => _drag(d.localPosition.dx),
                    onHorizontalDragEnd: (_) => _end(),
                    onHorizontalDragCancel: _end,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Real blur behind the bar, same as the
                        // Liquid Tab Bar.
                        Positioned(
                          left: _side,
                          top: widget.kind.cy - _barH / 2,
                          width: width - _side * 2,
                          height: _barH,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(40),
                            child: BackdropFilter(
                              filter:
                                  ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _GlassNavPainter(
                              sim: _sim,
                              dark: dark,
                              accent: accent,
                              items: widget.items,
                            ),
                          ),
                        ),
                        ..._semantics(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _semantics() {
    final slotW = _sim.barW / 4;
    return [
      for (var i = 0; i < 4; i++)
        Positioned(
          left: _sim.slot(i) - slotW / 2,
          top: widget.kind.cy - _barH / 2,
          width: slotW,
          height: _barH,
          child: IgnorePointer(
            ignoringSemantics: false,
            child: AnimatedBuilder(
              animation: _sim,
              builder: (context, child) => Semantics(
                button: true,
                selected: i == _sim.sel,
                label: widget.items[i].label,
                onTap: () {
                  _sim.hold = 0.2;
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

/// Paints the bar and its indicator in the Liquid Tab Bar's glass
/// family: same gradient, rim, shadow and icon ink.
class _GlassNavPainter extends CustomPainter {
  _GlassNavPainter({
    required this.sim,
    required this.dark,
    required this.accent,
    required this.items,
  }) : super(repaint: sim);

  final _Sim sim;
  final bool dark;
  final Color accent;
  final List<NavItem> items;

  static RRect _pill(Rect r) =>
      RRect.fromRectAndRadius(r, Radius.circular(r.height / 2));

  Color _w(double a) => Colors.white.withValues(alpha: a.clamp(0.0, 1.0));
  Color _k(double a) => Colors.black.withValues(alpha: a.clamp(0.0, 1.0));
  Color get _ink => dark ? const Color(0xFFF4F4F6) : const Color(0xFF0E0F12);

  // Shadow only outside the shape (same as the Liquid Tab Bar).
  void _shadow(Canvas c, RRect shape, double dy, double sigma, double alpha) {
    c.save();
    c.clipPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(shape.outerRect.inflate(40)),
        Path()..addRRect(shape),
      ),
    );
    c.drawRRect(
      shape.shift(Offset(0, dy)),
      Paint()
        ..color = Colors.black.withValues(alpha: alpha.clamp(0.0, 1.0))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
    );
    c.restore();
  }

  void _rim(Canvas c, RRect shape, List<Color> colors, double w) {
    c.drawRRect(
      shape.deflate(w / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..shader = ui.Gradient.linear(
          shape.outerRect.topCenter,
          shape.outerRect.bottomCenter,
          colors,
          const [0, 0.5, 1],
        ),
    );
  }

  /// The bar glass: the Liquid Tab Bar's exact gradient and rim.
  void _glassBar(Canvas canvas, RRect bar, double press) {
    _shadow(canvas, bar, 8, 12, dark ? 0.45 : 0.10);
    canvas.drawRRect(
      bar,
      Paint()
        ..shader = ui.Gradient.linear(
          bar.outerRect.topCenter,
          bar.outerRect.bottomCenter,
          [
            dark
                ? Color.lerp(
                    const Color(0xD92A2A2E), const Color(0xE6393A3E), press)!
                : _w(0.86),
            dark
                ? Color.lerp(
                    const Color(0xD9222225), const Color(0xE6323337), press)!
                : _w(0.74),
          ],
        ),
    );
    _rim(
      canvas,
      bar,
      dark ? [_w(0.30), _w(0.06), _w(0.16)] : [_w(1), _k(0.07), _k(0.14)],
      1,
    );
  }

  void _icon(Canvas canvas, int i, Offset center, Color color,
      {double size = 25, double zoom = 1}) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(items[i].icon.codePoint),
        style: TextStyle(
          fontSize: size * zoom,
          fontFamily: items[i].icon.fontFamily,
          package: items[i].icon.fontPackage,
          color: color,
        ),
      ),
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
    painter.dispose();
  }

  Rect get _barRect => Rect.fromCenter(
        center: Offset(sim.width / 2, sim.kind.cy),
        width: sim.barW,
        height: _barH,
      );

  @override
  void paint(Canvas canvas, Size size) {
    switch (sim.kind) {
      case _GlassNavKind.lens:
        _paintLens(canvas);
      case _GlassNavKind.hop:
        _paintHop(canvas);
      case _GlassNavKind.notch:
        _paintNotch(canvas);
      case _GlassNavKind.pill:
        _paintPill(canvas);
    }
  }

  void _paintLens(Canvas canvas) {
    final p = sim.press.x.clamp(0.0, 1.0).toDouble();
    final s = 1 + 0.03 * p;
    final bar = _pill(
      Rect.fromCenter(
        center: Offset(sim.width / 2, sim.kind.cy),
        width: sim.barW * s,
        height: _barH * s,
      ),
    );
    _glassBar(canvas, bar, p);

    // Clear glass lens, clamped inside the bar at both ends.
    final stretch = (sim.lens.v.abs() / 3200).clamp(0.0, 0.18).toDouble();
    final lensW =
        ui.lerpDouble(80, 96, p)! * (1 + stretch);
    final lensH = ui.lerpDouble(54, 74, p)! * (1 - stretch * 0.45);
    final cx = sim.lens.x
        .clamp(_side + lensW / 2, sim.width - _side - lensW / 2)
        .toDouble();
    final lens = _pill(
      Rect.fromCenter(
        center: Offset(cx, sim.kind.cy),
        width: lensW,
        height: lensH,
      ),
    );
    _shadow(canvas, lens, 7, 9, dark ? 0.50 : 0.14);
    final r = lens.outerRect;
    canvas.drawRRect(
      lens,
      Paint()
        ..shader = ui.Gradient.linear(
          r.topCenter,
          r.bottomCenter,
          dark
              ? const [
                  Color(0xFF303034),
                  Color(0xFF3C3D42),
                  Color(0xFF303034),
                ]
              : const [
                  Color(0xFFF6F7F9),
                  Color(0xFFFFFFFF),
                  Color(0xFFF3F4F7),
                ],
          const [0, 0.5, 1],
        ),
    );

    for (var i = 0; i < 4; i++) {
      final ix = sim.width / 2 + (sim.slot(i) - sim.width / 2) * s;
      final near =
          (1 - (ix - cx).abs() / (sim.barW / 4)).clamp(0.0, 1.0).toDouble();
      final zoom = 1 + 0.17 * p * near * near * (3 - 2 * near);
      _icon(
        canvas,
        i,
        Offset(ix, sim.kind.cy),
        i == sim.sel ? accent : _ink.withValues(alpha: 0.55),
        zoom: zoom,
      );
    }

    // Glass rim on top, same as the Liquid Tab Bar lens.
    canvas.save();
    canvas.clipRRect(lens);
    canvas.drawRRect(
      lens.deflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5)
        ..shader = ui.Gradient.linear(
          r.topCenter,
          r.bottomCenter,
          [
            _k(dark ? 0.75 : 0.09),
            _k(0),
            _k(dark ? 0.70 : 0.08),
          ],
          const [0, 0.5, 1],
        ),
    );
    canvas.restore();
    _rim(
      canvas,
      lens,
      dark
          ? [_w(0.42), _w(0.04), _w(0.28)]
          : [_k(0.16), _k(0.10), _k(0.20)],
      1,
    );
    _rim(
      canvas,
      lens.deflate(1),
      [_w(dark ? 0.14 : 1), _w(0), _w(dark ? 0.10 : 0.9)],
      1.2,
    );
  }

  void _paintHop(Canvas canvas) {
    final bar = _pill(_barRect);
    _glassBar(canvas, bar, 0);
    final barTop = sim.kind.cy - _barH / 2;
    final ballCenter = Offset(
      sim.hopX,
      barTop + 4 - 46 * math.sin(math.pi * sim.hopU),
    );
    final sq = sim.squash.x.clamp(-0.4, 0.6).toDouble();

    for (var i = 0; i < 4; i++) {
      if (i == sim.sel) continue;
      _icon(
        canvas,
        i,
        Offset(sim.slot(i), sim.kind.cy),
        _ink.withValues(alpha: 0.55),
      );
    }

    // Accent ball carrying the selected icon.
    canvas.save();
    canvas.translate(ballCenter.dx, ballCenter.dy);
    canvas.scale(1 + 0.16 * sq, 1 - 0.20 * sq);
    final ball = Rect.fromCircle(center: Offset.zero, radius: 26);
    _shadow(
      canvas,
      RRect.fromRectAndRadius(ball, const Radius.circular(26)),
      7,
      9,
      dark ? 0.50 : 0.16,
    );
    canvas.drawCircle(
      Offset.zero,
      26,
      Paint()
        ..shader = ui.Gradient.linear(
          ball.topCenter,
          ball.bottomCenter,
          [
            Color.lerp(accent, Colors.white, 0.18)!,
            accent,
            Color.lerp(accent, Colors.black, 0.12)!,
          ],
          const [0, 0.5, 1],
        ),
    );
    canvas.drawCircle(
      Offset.zero,
      25.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _w(0.35),
    );
    canvas.restore();
    _icon(canvas, sim.sel, ballCenter, Colors.white);
  }

  void _paintNotch(Canvas canvas) {
    final barRect = _barRect;
    final barTop = barRect.top;
    final stretch =
        (sim.notch.v.abs() / 900).clamp(0.0, 0.42).toDouble();
    final bumpW = 118 * (1 + stretch);
    // Crest stays inside the widget band (bar top is 34 down).
    final bumpH = 32 * (1 - stretch * 0.4);
    // The disc centre never leaves the first/last slot centres
    // (spring overshoot included) and always keeps the whole
    // disc — including its velocity stretch — inside the bar.
    final discR = 25 * (1 + stretch * 0.5);
    final cx = sim.notch.x
        .clamp(sim.slot(0), sim.slot(3))
        .clamp(_side + discR + 1, sim.width - _side - discR - 1)
        .toDouble();

    // Bump feet are clamped inside the bar ends, so at the first
    // and last slot the bump melts into the corner instead of
    // spilling past the edge into a pointed tail. Control points
    // move monotonically from foot to centre on both sides
    // (foot < shoulder < crest < centre, mirrored on the
    // right), so the profile can never hook back into a point.
    final footL = math.max(_side + 2, cx - bumpW / 2);
    final footR = math.min(sim.width - _side - 2, cx + bumpW / 2);
    final shoulderL = footL + (cx - footL) * 0.25;
    final crestL = footL + (cx - footL) * 0.62;
    final crestR = cx + (footR - cx) * 0.38;
    final shoulderR = cx + (footR - cx) * 0.75;

    // Bar and bump as one liquid shape, same glass as the family.
    final bump = Path()
      ..moveTo(footL, barTop + 6)
      ..cubicTo(
        shoulderL,
        barTop + 6,
        crestL,
        barTop - bumpH,
        cx,
        barTop - bumpH,
      )
      ..cubicTo(
        crestR,
        barTop - bumpH,
        shoulderR,
        barTop + 6,
        footR,
        barTop + 6,
      )
      ..close();
    final shape = Path.combine(
      PathOperation.union,
      Path()..addRRect(_pill(barRect)),
      bump,
    );
    canvas.save();
    canvas.clipPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(shape.getBounds().inflate(40)),
        shape,
      ),
    );
    canvas.drawPath(
      shape.shift(const Offset(0, 8)),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.45 : 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.restore();
    canvas.drawPath(
      shape,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, barTop - bumpH),
          Offset(0, barRect.bottom),
          [
            dark ? const Color(0xD92A2A2E) : _w(0.86),
            dark ? const Color(0xD9222225) : _w(0.74),
          ],
        ),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = ui.Gradient.linear(
          Offset(0, barTop - bumpH),
          Offset(0, barRect.bottom),
          dark ? [_w(0.30), _w(0.06), _w(0.16)] : [_w(1), _k(0.07), _k(0.14)],
          const [0, 0.5, 1],
        ),
    );

    for (var i = 0; i < 4; i++) {
      if (i == sim.sel) continue;
      _icon(
        canvas,
        i,
        Offset(sim.slot(i), sim.kind.cy),
        _ink.withValues(alpha: 0.55),
      );
    }

    // Clean disc riding the bump, selected icon inside.
    final discCenter = Offset(cx, barTop - 6);
    canvas.save();
    canvas.translate(discCenter.dx, discCenter.dy);
    canvas.scale(1 + stretch * 0.5, 1 - stretch * 0.3);
    _shadow(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromCircle(center: Offset.zero, radius: 25),
        const Radius.circular(25),
      ),
      6,
      8,
      dark ? 0.50 : 0.18,
    );
    canvas.drawCircle(
      Offset.zero,
      25,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, -25),
          const Offset(0, 25),
          dark
              ? const [Color(0xFFFFFFFF), Color(0xFFE8EAF0)]
              : const [Color(0xFF2A2C34), Color(0xFF101218)],
        ),
    );
    canvas.drawCircle(
      Offset.zero,
      24.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = dark ? _k(0.10) : _w(0.25),
    );
    canvas.restore();
    _icon(
      canvas,
      sim.sel,
      discCenter,
      dark ? const Color(0xFF0E0F12) : Colors.white,
    );
  }

  void _paintPill(Canvas canvas) {
    final bar = _pill(_barRect);
    _glassBar(canvas, bar, 0);
    final slots = sim.pillSlots();

    // Accent name pill.
    final pillRect = Rect.fromLTWH(
      sim.pillL.x,
      sim.kind.cy - 27,
      math.max(40.0, sim.pillR.x - sim.pillL.x),
      54,
    );
    final pill = _pill(pillRect);
    _shadow(canvas, pill, 6, 9, dark ? 0.45 : 0.16);
    canvas.drawRRect(
      pill,
      Paint()
        ..shader = ui.Gradient.linear(
          pillRect.topCenter,
          pillRect.bottomCenter,
          [
            Color.lerp(accent, Colors.white, 0.16)!,
            accent,
            Color.lerp(accent, Colors.black, 0.10)!,
          ],
          const [0, 0.5, 1],
        ),
    );
    canvas.drawRRect(
      pill.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _w(0.35),
    );

    for (var i = 0; i < 4; i++) {
      final on = slots[i].on;
      final ix = slots[i].left + slots[i].width / 2 - 27 * on;
      _icon(
        canvas,
        i,
        Offset(ix, sim.kind.cy),
        i == sim.sel ? Colors.white : _ink.withValues(alpha: 0.55),
      );
      final a = ((on - 0.45) / 0.55).clamp(0.0, 1.0).toDouble();
      if (a <= 0 || items[i].label.isEmpty) continue;
      final painter = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: items[i].label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Colors.white.withValues(alpha: a),
          ),
        ),
      )..layout();
      painter.paint(
        canvas,
        Offset(ix + 18, sim.kind.cy - painter.height / 2),
      );
      painter.dispose();
    }
  }

  @override
  bool shouldRepaint(_GlassNavPainter old) =>
      old.dark != dark || old.accent != accent || old.items != items;
}
