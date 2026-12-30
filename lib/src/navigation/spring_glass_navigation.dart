import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/glass.dart';
import '../live/live_scene_shell.dart';
import 'navigation.dart' show NavItem;

// The four liquid-glass navigation bars from the supplied Glass
// Navigation code, kept as close to the original as possible.
//
// The original is one 390 x 844 design screen: the shader draws the
// whole screen (background feed, then the four bars at design
// y = 216 / 345 / 474 / 603, slots at x = 58 + 91.3 * i) and Dart
// runs the spring simulation in design coordinates. Only two things
// are removed here:
//
// 1. The background/feed: outside the bar and its shadow the shader
//    is transparent, so the host app's own background shows through.
//    Inside the glass the feed is still sampled for refraction,
//    exactly as supplied, so the glass look is unchanged.
// 2. The light/dark scene: no sun/moon button, reveal animation or
//    private theme state. The shader's dark flag comes from the host
//    app theme and the reveal radius stays fully open.
//
// Each widget crops the design canvas to its own bar's band and maps
// touch back into the same design coordinates, so bar geometry, icon
// positions, the lens/ball/notch/pill and the spring physics are the
// original ones. Feed scrolling and the idle auto-demo are gone.

/// Design-space bar centre lines, as in the supplied code.
const _barY = [216.0, 345.0, 474.0, 603.0];

/// Design-space slot centre for tab [i].
double _slot(int i) => 58 + 91.3 * i;

enum _GlassNavKind { lens, hop, notch, pill }

extension on _GlassNavKind {
  /// Index into the original simulation's per-bar state.
  int get bar => index;

  /// Top of this bar's crop band in design coordinates. The band
  /// holds the bar (74 tall), the travelling ball/bump above it and
  /// the soft shadow below it.
  double get bandTop => switch (this) {
        _GlassNavKind.lens => _barY[0] - 46,
        _GlassNavKind.hop => _barY[1] - 118,
        _GlassNavKind.notch => _barY[2] - 72,
        _GlassNavKind.pill => _barY[3] - 46,
      };

  /// Height of the crop band in design pixels.
  double get bandHeight => switch (this) {
        _GlassNavKind.lens => 108,
        _GlassNavKind.hop => 180,
        _GlassNavKind.notch => 134,
        _GlassNavKind.pill => 108,
      };
}

class _Spring {
  _Spring([this.x = 0]);

  double x;
  double v = 0;

  void to(double target, double k, double d, double dt) {
    v += ((target - x) * k - v * d) * dt;
    x += v * dt;
  }
}

/// The supplied simulation, minus feed scroll, idle auto-demo and the
/// sun/moon theme toggle. All four bars' springs still run, exactly
/// as in the original; each widget shows one bar's band.
class _NavSim extends ChangeNotifier {
  _NavSim({required int bar, required int selected}) {
    sel[bar] = selected;
    if (bar == 0) {
      lens.x = _slot(selected);
      for (var i = 0; i < 4; i++) {
        on1[i] = i == selected ? 1 : 0;
      }
    }
    if (bar == 1) {
      _from = _slot(selected);
      _to = _slot(selected);
    }
    if (bar == 2) {
      notch.x = _slot(selected);
    }
    if (bar == 3) {
      for (var i = 0; i < 4; i++) {
        on4[i].x = i == selected ? 1 : 0;
      }
    }
  }

  double t = 0;
  double dragX = 0;
  bool drag = false;
  bool _first = true;

  /// Selected tab per bar, as supplied: [1, 2, 3, 3].
  final sel = [1, 2, 3, 3];
  final lens = _Spring(_slot(1));
  final squash = _Spring();
  final notch = _Spring(_slot(3));
  final pillL = _Spring();
  final pillR = _Spring();
  final on4 = [_Spring(), _Spring(), _Spring(), _Spring(1)];
  double _from = _slot(2);
  double _to = _slot(2);
  double hopU = 1;
  final on1 = <double>[0, 1, 0, 0];
  var ix = <double>[0, 0, 0, 0];

  double get hopX {
    final u = hopU;
    final e = u < 0.5 ? 2 * u * u : 1 - math.pow(-2 * u + 2, 2) / 2;
    return _from + (_to - _from) * e;
  }

  /// Name pill: each tab's left edge, width and "on" amount (0..1).
  List<({double left, double width, double on})> slots() {
    final w = [for (final s in on4) s.x.clamp(0.0, 1.0).toDouble()];
    final raw = [for (final v in w) 68 + 95 * v];
    final sum = raw.reduce((a, b) => a + b);
    var x = 11.5;
    final result = <({double left, double width, double on})>[];
    for (var i = 0; i < 4; i++) {
      final width = raw[i] * 367 / sum;
      result.add((left: x, width: width, on: w[i]));
      x += width;
    }
    return result;
  }

  void select(int bar, int i) {
    if (sel[bar] == i) return;
    if (bar == 1) {
      _from = hopX;
      _to = _slot(i);
      hopU = 0;
    }
    sel[bar] = i;
  }

  /// Snaps every spring onto the selected tab (reduced motion).
  void snapToSelected(int bar) {
    lens.x = _slot(sel[0]);
    lens.v = 0;
    for (var i = 0; i < 4; i++) {
      on1[i] = i == sel[0] ? 1 : 0;
    }
    _from = _slot(sel[1]);
    _to = _slot(sel[1]);
    hopU = 1;
    squash.x = 0;
    squash.v = 0;
    notch.x = _slot(sel[2]);
    notch.v = 0;
    for (var i = 0; i < 4; i++) {
      on4[i].x = i == sel[3] ? 1 : 0;
      on4[i].v = 0;
    }
    final s = slots();
    pillL.x = s[sel[3]].left;
    pillL.v = 0;
    pillR.x = s[sel[3]].left + s[sel[3]].width;
    pillR.v = 0;
    ix = [for (final o in s) o.left + o.width / 2 - 27 * o.on];
    notifyListeners();
  }

  /// Pointer down in design coordinates, for this widget's bar only.
  /// Returns the tab chosen, or null when the selection did not move.
  int? down(int bar, double x, double y) {
    int? i;
    if (bar == 3) {
      final s = slots();
      for (var k = 0; k < 4; k++) {
        if (x >= s[k].left && x < s[k].left + s[k].width) i = k;
      }
    } else {
      i = ((x - 58) / 91.3).round().clamp(0, 3).toInt();
    }
    if (i == null) return null;
    if (bar == 0) {
      drag = true;
      dragX = x.clamp(45.0, 345.0).toDouble();
    }
    if (sel[bar] == i) return null;
    select(bar, i);
    return i;
  }

  /// Pointer move in design coordinates (lens drag only).
  /// Returns the tab chosen, or null when the selection did not move.
  int? move(int bar, double x, double y) {
    if (bar != 0 || !drag) return null;
    dragX = x.clamp(45.0, 345.0).toDouble();
    final i = ((x - 58) / 91.3).round().clamp(0, 3).toInt();
    if (i == sel[0]) return null;
    sel[0] = i;
    return i;
  }

  void up() {
    drag = false;
  }

  void advance(double frame, {required bool enableHaptics}) {
    var dt = math.min(frame, 0.033);
    while (dt > 0) {
      final h = math.min(dt, 1 / 120);
      _step(h, enableHaptics: enableHaptics);
      dt -= h;
    }
    notifyListeners();
  }

  void _step(double dt, {required bool enableHaptics}) {
    t += dt;
    lens.to(drag ? dragX : _slot(sel[0]), 260, drag ? 30 : 22, dt);
    for (var i = 0; i < 4; i++) {
      on1[i] = (1 - (lens.x - _slot(i)).abs() / 70).clamp(0.0, 1.0).toDouble();
    }
    if (hopU < 1) {
      hopU = math.min(1, hopU + dt / 0.56);
      if (hopU >= 1) {
        squash.v += 7;
        if (enableHaptics) HapticFeedback.lightImpact();
      }
    }
    squash.to(0, 320, 15, dt);
    notch.to(_slot(sel[2]), 170, 19, dt);
    for (var i = 0; i < 4; i++) {
      on4[i].to(sel[3] == i ? 1 : 0, 230, 26, dt);
    }
    final s = slots();
    final target = s[sel[3]];
    final l = target.left;
    final r = target.left + target.width;
    if (_first) {
      pillL.x = l;
      pillR.x = r;
      _first = false;
    }
    final right = (l + r) / 2 > (pillL.x + pillR.x) / 2;
    pillL.to(l, right ? 190 : 380, right ? 24 : 31, dt);
    pillR.to(r, right ? 380 : 190, right ? 31 : 24, dt);
    ix = [for (final o in s) o.left + o.width / 2 - 27 * o.on];
  }

  List<double> get onHop {
    final a = <double>[0, 0, 0, 0];
    final to = sel[1];
    final from = ((_from - 58) / 91.3).round().clamp(0, 3).toInt();
    if (hopU >= 1) {
      a[to] = 1;
    } else {
      a[from] = (1 - hopU * 4).clamp(0.0, 1.0).toDouble();
      a[to] = math.max(a[to], ((hopU - 0.7) / 0.3).clamp(0.0, 1.0).toDouble());
    }
    return a;
  }

  List<double> get onNotch => [
        for (var i = 0; i < 4; i++)
          (1 - (notch.x - _slot(i)).abs() / 60).clamp(0.0, 1.0).toDouble(),
      ];
}

/// Shared base for the four liquid-glass bars.
abstract class _GlassNavBarBase extends StatefulWidget {
  const _GlassNavBarBase({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height = 74,
    this.enableHaptics = true,
  });

  /// The four tabs. Labels feed the name pill and accessibility; the
  /// icons are the designed home/search/saved/profile glyphs drawn by
  /// the shader, exactly as supplied.
  final List<NavItem> items;

  /// Selected tab index (controlled).
  final int index;

  /// Called with the new index on tap, and live while the lens drags.
  final ValueChanged<int> onChanged;

  /// Overrides the accent colour where the original design has one
  /// (active lens icon, hop ball, name pill). Null keeps the original
  /// accent for the current theme.
  final Color? color;

  /// Bar height in logical pixels at the designed 390 width. The bar
  /// scales down uniformly on narrower widths, keeping the original
  /// proportions; the travelling ball/bump band is added above it.
  final double height;

  /// Whether taps and landings may trigger haptic feedback.
  final bool enableHaptics;

  _GlassNavKind get kind;

  @override
  State<_GlassNavBarBase> createState() => _GlassNavBarState();
}

/// Liquid-glass bar with a clear lens you can tap or drag between tabs.
///
/// The lens stretches with its spring velocity and settles on the
/// selected icon, which stays visible through the glass. It sits on
/// the host app's background and follows its light/dark theme; no
/// extra package is required.
class SpringGlassLensNavBar extends _GlassNavBarBase {
  /// Creates a glass lens navigation bar.
  const SpringGlassLensNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.lens;
}

/// Liquid-glass bar whose accent ball hops between tabs.
///
/// The ball arcs up out of the bar, squashes on landing with a light
/// haptic, and carries the selected icon with it. It sits on the host
/// app's background and follows its light/dark theme; no extra
/// package is required.
class SpringHopGlassNavBar extends _GlassNavBarBase {
  /// Creates a hop glass navigation bar.
  const SpringHopGlassNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.hop;
}

/// Liquid-glass bar with a liquid bump that travels along its top edge.
///
/// The bump and its ball stretch with spring velocity as they melt
/// from one tab to the next. It sits on the host app's background and
/// follows its light/dark theme; no extra package is required.
class SpringLiquidNotchNavBar extends _GlassNavBarBase {
  /// Creates a liquid notch navigation bar.
  const SpringLiquidNotchNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.notch;
}

/// Liquid-glass bar whose selected tab expands into a name pill.
///
/// The pill's leading and trailing edges spring at different rates, so
/// it stretches toward the new tab and settles showing its label. It
/// sits on the host app's background and follows its light/dark
/// theme; no extra package is required.
class SpringNamePillNavBar extends _GlassNavBarBase {
  /// Creates a name pill navigation bar.
  const SpringNamePillNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.pill;
}

class _GlassNavBarState extends State<_GlassNavBarBase>
    with SingleTickerProviderStateMixin {
  late final _NavSim _sim;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _hasLast = false;

  /// Starts active so the bar animates from the first frame; the
  /// visibility gate pauses it once it is measured off screen, and a
  /// tap always reactivates it so touch can never land on a frozen bar.
  bool _visible = true;
  bool _touched = false;
  bool _reducedMotion = false;
  final SpringLiveRenderGovernor _governor = SpringLiveRenderGovernor();
  ui.FragmentShader? _shader;
  bool _shaderFailed = false;

  int get _bar => widget.kind.bar;

  int get _clampedIndex => widget.index.clamp(0, 3).toInt();

  @override
  void initState() {
    super.initState();
    _sim = _NavSim(bar: _bar, selected: _clampedIndex);
    _ticker = createTicker((elapsed) {
      if (!_hasLast) {
        _hasLast = true;
        _last = elapsed;
        return;
      }
      final dt = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      _governor.observeFrame(dt);
      _sim.advance(dt, enableHaptics: widget.enableHaptics);
    });
    _loadShader();
    _syncTicker();
  }

  @override
  void didUpdateWidget(_GlassNavBarBase oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_clampedIndex != _sim.sel[_bar]) {
      _sim.select(_bar, _clampedIndex);
      if (_reducedMotion) {
        _sim.snapToSelected(_bar);
      } else {
        _touched = true;
        _syncTicker();
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced && !_reducedMotion) {
      _sim.snapToSelected(_bar);
    }
    _reducedMotion = reduced;
    _syncTicker();
  }

  void _setVisible(bool visible) {
    _visible = visible;
    _syncTicker();
  }

  void _syncTicker() {
    final shouldRun = (_visible || _touched) && !_reducedMotion;
    if (shouldRun && !_ticker.isActive) {
      _hasLast = false;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        springLiveShaderAsset('nav.frag'),
      );
      if (mounted) {
        setState(() => _shader = program.fragmentShader());
      }
    } catch (_) {
      // The fallback bar stays up; icons and taps still work.
      if (mounted) {
        setState(() => _shaderFailed = true);
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _sim.dispose();
    _shader?.dispose();
    super.dispose();
  }

  /// Design scale for a widget of [width]: the design canvas is 390
  /// wide and the bar is 74 tall.
  double _scale(double width) {
    return math.min(width / 390, widget.height / 74);
  }

  /// Widget position -> original design coordinates.
  Offset _design(Offset position, double width) {
    final s = _scale(width);
    return Offset(
      (position.dx - (width - 390 * s) / 2) / s,
      widget.kind.bandTop + position.dy / s,
    );
  }

  void _report(int? chosen) {
    if (chosen == null) return;
    if (widget.enableHaptics) HapticFeedback.selectionClick();
    if (_reducedMotion) _sim.snapToSelected(_bar);
    widget.onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.springIsDark;
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    return SpringLiveVisibilityGate(
      onActiveChanged: _setVisible,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 390.0;
          final s = _scale(width);
          final height = widget.kind.bandHeight * s;
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              _touched = true;
              _syncTicker();
              final p = _design(event.localPosition, width);
              _report(_sim.down(_bar, p.dx, p.dy));
            },
            onPointerMove: (event) {
              final p = _design(event.localPosition, width);
              _report(_sim.move(_bar, p.dx, p.dy));
            },
            onPointerUp: (_) => _sim.up(),
            onPointerCancel: (_) => _sim.up(),
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (_shader != null)
                    RepaintBoundary(
                      child: CustomPaint(
                        size: Size(width, height),
                        painter: _GlassNavPainter(
                          shader: _shader!,
                          sim: _sim,
                          kind: widget.kind,
                          scale: s,
                          dark: dark,
                          accent: widget.color,
                          labels: [
                            for (var i = 0; i < 4; i++)
                              i < widget.items.length
                                  ? widget.items[i].label
                                  : '',
                          ],
                          governor: _governor,
                          devicePixelRatio: devicePixelRatio,
                        ),
                      ),
                    )
                  else
                    _fallback(width, height, s, dark),
                  ..._semantics(width, height, s),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Bar and icons shown while the shader loads or if it cannot
  /// compile, in the same design geometry. Never a blank card.
  Widget _fallback(double width, double height, double s, bool dark) {
    return ListenableBuilder(
      listenable: _sim,
      builder: (context, child) {
        return CustomPaint(
          size: Size(width, height),
          painter: _GlassNavFallbackPainter(
            sim: _sim,
            kind: widget.kind,
            scale: s,
            dark: dark,
            accent: widget.color,
            items: widget.items,
            shaderFailed: _shaderFailed,
          ),
        );
      },
    );
  }

  List<Widget> _semantics(double width, double height, double s) {
    final barTop = (_barY[_bar] - 37 - widget.kind.bandTop) * s;
    final originX = (width - 390 * s) / 2;
    return [
      for (var i = 0; i < 4 && i < widget.items.length; i++)
        Positioned(
          left: originX + (11.5 + 91.3 * i) * s,
          top: barTop,
          width: 91.3 * s,
          height: 74 * s,
          child: Semantics(
            button: true,
            selected: i == _sim.sel[_bar],
            label: widget.items[i].label,
            onTap: () {
              _touched = true;
              _syncTicker();
              if (_sim.sel[_bar] != i) {
                _sim.select(_bar, i);
                _report(i);
              }
            },
            child: const SizedBox.expand(),
          ),
        ),
    ];
  }
}

/// Paints the original shader cropped to one bar's band, plus the
/// name-pill label text exactly as the original overlay drew it.
class _GlassNavPainter extends CustomPainter {
  _GlassNavPainter({
    required this.shader,
    required this.sim,
    required this.kind,
    required this.scale,
    required this.dark,
    required this.accent,
    required this.labels,
    required this.governor,
    required this.devicePixelRatio,
  }) : super(repaint: sim);

  final ui.FragmentShader shader;
  final _NavSim sim;
  final _GlassNavKind kind;
  final double scale;
  final bool dark;
  final Color? accent;
  final List<String> labels;
  final SpringLiveRenderGovernor governor;
  final double devicePixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    paintSpringLiveShader(
      canvas: canvas,
      size: size,
      shader: shader,
      governor: governor,
      devicePixelRatio: devicePixelRatio,
      values: (width, height) => <double>[
        // uSize, uTime
        width,
        height,
        sim.t,
        // uA: lensX, lensStretch, hopX, hopY
        sim.lens.x,
        (sim.lens.v.abs() / 1500).clamp(0.0, 0.32).toDouble(),
        sim.hopX,
        _barY[1] - 38 - 50 * math.sin(math.pi * sim.hopU),
        // uB: hopSquash, notchX, notchSquash, pillLeft
        sim.squash.x.clamp(-0.5, 0.6).toDouble(),
        sim.notch.x,
        (sim.notch.v.abs() / 900).clamp(0.0, 0.42).toDouble(),
        sim.pillL.x,
        // uPillW, uIx
        math.max(40.0, sim.pillR.x - sim.pillL.x),
        ...sim.ix,
        ...sim.on1,
        ...sim.onHop,
        ...sim.onNotch,
        for (final spring in sim.on4) spring.x.clamp(0.0, 1.0).toDouble(),
        // uTh: app theme, reveal fully open, no feed scroll, scale
        dark ? 1 : 0,
        2000,
        0,
        scale,
        // uCrop: kind, band top, logical width, logical height
        kind.bar.toDouble(),
        kind.bandTop,
        size.width,
        size.height,
        // uAccent: override colour, alpha 1 = use it
        accent?.r ?? 0,
        accent?.g ?? 0,
        accent?.b ?? 0,
        accent == null ? 0 : 1,
      ],
    );
    if (kind == _GlassNavKind.pill) {
      _pillLabels(canvas, size);
    }
  }

  void _pillLabels(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate((size.width - 390 * scale) / 2, -kind.bandTop * scale);
    canvas.scale(scale);
    for (var i = 0; i < 4; i++) {
      final a = ((sim.on4[i].x - 0.45) / 0.55).clamp(0.0, 1.0).toDouble();
      if (a <= 0 || labels[i].isEmpty) continue;
      final painter = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: (dark ? const Color(0xFF0C121E) : Colors.white)
                .withValues(alpha: a),
          ),
        ),
      )..layout();
      painter.paint(
        canvas,
        Offset(sim.ix[i] + 18, _barY[3] - painter.height / 2),
      );
      painter.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlassNavPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.dark != dark ||
        oldDelegate.accent != accent ||
        oldDelegate.scale != scale ||
        oldDelegate.kind != kind;
  }
}

/// Plain bar with icons, in the original design geometry, shown while
/// the shader loads or if it cannot compile.
class _GlassNavFallbackPainter extends CustomPainter {
  _GlassNavFallbackPainter({
    required this.sim,
    required this.kind,
    required this.scale,
    required this.dark,
    required this.accent,
    required this.items,
    required this.shaderFailed,
  });

  final _NavSim sim;
  final _GlassNavKind kind;
  final double scale;
  final bool dark;
  final Color? accent;
  final List<NavItem> items;
  final bool shaderFailed;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scale;
    canvas.save();
    canvas.translate((size.width - 390 * s) / 2, -kind.bandTop * s);
    canvas.scale(s);
    final y = _barY[kind.bar];
    final ink = dark ? Colors.white : const Color(0xFF12141C);
    final accentColor = accent ??
        (dark ? const Color(0xFF2ECCB8) : const Color(0xFF0A78FF));

    final barRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(6, y - 37, 378, 74),
      const Radius.circular(26),
    );
    canvas.drawRRect(
      barRect.shift(const Offset(0, 8)),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.35 : 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawRRect(
      barRect,
      Paint()
        ..color = dark
            ? const Color(0xFF202128)
            : const Color(0xFFF2F3F7),
    );

    // Selection indicator in the original position for this bar.
    final indicator = Paint()..color = accentColor;
    switch (kind) {
      case _GlassNavKind.lens:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(sim.lens.x, y),
              width: 78,
              height: 63,
            ),
            const Radius.circular(28),
          ),
          Paint()..color = ink.withValues(alpha: 0.14),
        );
      case _GlassNavKind.hop:
        canvas.drawCircle(
          Offset(
            sim.hopX,
            _barY[1] - 38 - 50 * math.sin(math.pi * sim.hopU),
          ),
          24,
          indicator,
        );
      case _GlassNavKind.notch:
        canvas.drawCircle(
          Offset(sim.notch.x, y - 37),
          24,
          Paint()
            ..color = dark ? Colors.white : const Color(0xFF14161F),
        );
      case _GlassNavKind.pill:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              sim.pillL.x,
              y - 30,
              math.max(40.0, sim.pillR.x - sim.pillL.x),
              60,
            ),
            const Radius.circular(30),
          ),
          Paint()
            ..color = dark ? const Color(0xFFF0F5FF) : accentColor,
        );
    }

    for (var i = 0; i < 4 && i < items.length; i++) {
      final selected = sim.sel[kind.bar] == i;
      double centerX = _slot(i);
      double centerY = y;
      var color = ink.withValues(alpha: selected ? 1 : 0.48);
      if (kind == _GlassNavKind.hop && selected) {
        centerX = sim.hopX;
        centerY = _barY[1] - 38 - 50 * math.sin(math.pi * sim.hopU);
        color = dark ? const Color(0xFF052121) : Colors.white;
      }
      if (kind == _GlassNavKind.notch && selected) {
        centerX = sim.notch.x;
        centerY = y - 37;
        color = dark ? const Color(0xFF0F111A) : Colors.white;
      }
      if (kind == _GlassNavKind.pill) {
        centerX = sim.ix[i];
        if (selected) {
          color = dark ? const Color(0xFF0C121E) : Colors.white;
        }
      }
      final iconPainter = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: String.fromCharCode(items[i].icon.codePoint),
          style: TextStyle(
            fontSize: 24,
            fontFamily: items[i].icon.fontFamily,
            package: items[i].icon.fontPackage,
            color: color,
          ),
        ),
      )..layout();
      iconPainter.paint(
        canvas,
        Offset(
          centerX - iconPainter.width / 2,
          centerY - iconPainter.height / 2,
        ),
      );
      iconPainter.dispose();
      if (kind == _GlassNavKind.pill && selected) {
        final labelPainter = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: items[i].label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: dark ? const Color(0xFF0C121E) : Colors.white,
            ),
          ),
        )..layout();
        labelPainter.paint(
          canvas,
          Offset(sim.ix[i] + 18, y - labelPainter.height / 2),
        );
        labelPainter.dispose();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlassNavFallbackPainter oldDelegate) => true;
}
