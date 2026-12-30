import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/glass.dart';
import '../live/live_scene_shell.dart';
import '../theme/spring_palettes.dart';
import 'navigation.dart' show NavItem;

// Four liquid-glass navigation bars, extracted from the supplied Glass
// Navigation scene. Only the bars themselves live here: the scene's
// feed, background, light/dark reveal, back button and idle auto-demo
// are gone, so each bar sits on the host app's own background, theme
// and palette like every other Spring UI bar. The glass look, spring
// physics, tap/drag behaviour and haptics follow the supplied source;
// icons and labels are drawn by Flutter so [NavItem]s stay fully
// customisable, while the bundled shader renders just the glass.

enum _GlassNavKind { lens, hop, notch, pill }

class _Spring {
  _Spring([this.x = 0]);

  double x;
  double v = 0;

  void to(double target, double k, double d, double dt) {
    v += ((target - x) * k - v * d) * dt;
    x += v * dt;
  }

  void snap(double target) {
    x = target;
    v = 0;
  }
}

/// Geometry of one bar in logical pixels for the current width.
class _GlassNavGeometry {
  const _GlassNavGeometry({
    required this.width,
    required this.barHeight,
    required this.headroom,
    required this.itemCount,
  });

  final double width;
  final double barHeight;

  /// Space above the bar the travelling ball/bump needs.
  final double headroom;
  final int itemCount;

  /// Design scale: the supplied bars are 74 logical pixels tall.
  double get scale => barHeight / 74;

  double get totalHeight => headroom + barHeight + 12 * scale;
  double get barX => 6;
  double get barWidth => math.max(0, width - 12);
  double get barTop => headroom;
  double get barCenterY => headroom + barHeight / 2;

  double slotCenter(int i) {
    return barX + barWidth * (i + 0.5) / itemCount;
  }
}

/// Spring physics for one bar, following the supplied simulation.
class _GlassNavSimulation extends ChangeNotifier {
  _GlassNavSimulation({required this.kind, required this.selected});

  final _GlassNavKind kind;
  int selected;
  bool drag = false;
  double dragX = 0;

  final _Spring lens = _Spring();
  final _Spring squash = _Spring();
  final _Spring notch = _Spring();
  final _Spring pillLeft = _Spring();
  final _Spring pillRight = _Spring();
  List<_Spring> pillOn = const [];
  double _hopFrom = 0;
  double _hopTo = 0;
  double hopU = 1;
  bool _primed = false;

  void prime(_GlassNavGeometry geo) {
    if (pillOn.length != geo.itemCount) {
      pillOn = [
        for (var i = 0; i < geo.itemCount; i++)
          _Spring(i == selected ? 1 : 0),
      ];
    }
    if (_primed) return;
    _primed = true;
    lens.snap(geo.slotCenter(selected));
    notch.snap(geo.slotCenter(selected));
    _hopFrom = geo.slotCenter(selected);
    _hopTo = _hopFrom;
    final layout = pillSlots(geo);
    pillLeft.snap(layout[selected].left);
    pillRight.snap(layout[selected].left + layout[selected].width);
  }

  /// Keeps travelling positions proportional when the width changes.
  void rescale(double ratio) {
    if (!_primed || ratio == 1) return;
    lens.x *= ratio;
    notch.x *= ratio;
    pillLeft.x *= ratio;
    pillRight.x *= ratio;
    _hopFrom *= ratio;
    _hopTo *= ratio;
    dragX *= ratio;
  }

  double get hopX {
    final u = hopU;
    final e = u < 0.5 ? 2 * u * u : 1 - math.pow(-2 * u + 2, 2) / 2;
    return _hopFrom + (_hopTo - _hopFrom) * e;
  }

  /// Name-pill layout: each tab's left edge, width and "on" amount.
  List<({double left, double width, double on})> pillSlots(
    _GlassNavGeometry geo,
  ) {
    final weights = [
      for (var i = 0; i < geo.itemCount; i++)
        i < pillOn.length
            ? pillOn[i].x.clamp(0.0, 1.0).toDouble()
            : (i == selected ? 1.0 : 0.0),
    ];
    final raw = [for (final weight in weights) 68 + 95 * weight];
    final sum = raw.reduce((a, b) => a + b);
    final areaX = geo.barX + 6 * geo.scale;
    final areaWidth = geo.barWidth - 12 * geo.scale;
    var x = areaX;
    final result = <({double left, double width, double on})>[];
    for (var i = 0; i < geo.itemCount; i++) {
      final width = raw[i] * areaWidth / sum;
      result.add((left: x, width: width, on: weights[i]));
      x += width;
    }
    return result;
  }

  List<double> iconX(_GlassNavGeometry geo) {
    final layout = pillSlots(geo);
    return [
      for (final slot in layout)
        slot.left + slot.width / 2 - 27 * geo.scale * slot.on,
    ];
  }

  void select(int i, _GlassNavGeometry geo) {
    if (selected == i) return;
    if (kind == _GlassNavKind.hop) {
      _hopFrom = hopX;
      _hopTo = geo.slotCenter(i);
      hopU = 0;
    }
    selected = i;
  }

  void snapToSelected(_GlassNavGeometry geo) {
    lens.snap(geo.slotCenter(selected));
    notch.snap(geo.slotCenter(selected));
    _hopFrom = geo.slotCenter(selected);
    _hopTo = _hopFrom;
    hopU = 1;
    squash.snap(0);
    for (var i = 0; i < pillOn.length; i++) {
      pillOn[i].snap(i == selected ? 1 : 0);
    }
    final layout = pillSlots(geo);
    pillLeft.snap(layout[selected].left);
    pillRight.snap(layout[selected].left + layout[selected].width);
    notifyListeners();
  }

  /// Active-icon amount (0..1) per item for the current kind.
  List<double> onAmounts(_GlassNavGeometry geo) {
    switch (kind) {
      case _GlassNavKind.lens:
        return [
          for (var i = 0; i < geo.itemCount; i++)
            (1 - (lens.x - geo.slotCenter(i)).abs() / (70 * geo.scale))
                .clamp(0.0, 1.0)
                .toDouble(),
        ];
      case _GlassNavKind.hop:
        final amounts = List<double>.filled(geo.itemCount, 0);
        final from = _nearestSlot(geo, _hopFrom);
        if (hopU >= 1) {
          amounts[selected] = 1;
        } else {
          amounts[from] = (1 - hopU * 4).clamp(0.0, 1.0).toDouble();
          amounts[selected] = math.max(
            amounts[selected],
            ((hopU - 0.7) / 0.3).clamp(0.0, 1.0).toDouble(),
          );
        }
        return amounts;
      case _GlassNavKind.notch:
        return [
          for (var i = 0; i < geo.itemCount; i++)
            (1 - (notch.x - geo.slotCenter(i)).abs() / (60 * geo.scale))
                .clamp(0.0, 1.0)
                .toDouble(),
        ];
      case _GlassNavKind.pill:
        return [for (final slot in pillSlots(geo)) slot.on];
    }
  }

  int _nearestSlot(_GlassNavGeometry geo, double x) {
    var best = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < geo.itemCount; i++) {
      final distance = (geo.slotCenter(i) - x).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    return best;
  }

  void advance(double frame, _GlassNavGeometry geo, bool enableHaptics) {
    var dt = math.min(frame, 0.033);
    while (dt > 0) {
      final step = math.min(dt, 1 / 120);
      _step(step, geo, enableHaptics);
      dt -= step;
    }
    notifyListeners();
  }

  void _step(double dt, _GlassNavGeometry geo, bool enableHaptics) {
    switch (kind) {
      case _GlassNavKind.lens:
        lens.to(
          drag ? dragX : geo.slotCenter(selected),
          260,
          drag ? 30 : 22,
          dt,
        );
      case _GlassNavKind.hop:
        if (hopU < 1) {
          hopU = math.min(1, hopU + dt / 0.56);
          if (hopU >= 1) {
            squash.v += 7;
            if (enableHaptics) HapticFeedback.lightImpact();
          }
        }
        squash.to(0, 320, 15, dt);
      case _GlassNavKind.notch:
        notch.to(geo.slotCenter(selected), 170, 19, dt);
      case _GlassNavKind.pill:
        for (var i = 0; i < pillOn.length; i++) {
          pillOn[i].to(selected == i ? 1 : 0, 230, 26, dt);
        }
        final layout = pillSlots(geo);
        final target = layout[selected];
        final left = target.left;
        final rightEdge = target.left + target.width;
        final movingRight =
            (left + rightEdge) / 2 > (pillLeft.x + pillRight.x) / 2;
        pillLeft.to(left, movingRight ? 190 : 380, movingRight ? 24 : 31, dt);
        pillRight.to(
          rightEdge,
          movingRight ? 380 : 190,
          movingRight ? 31 : 24,
          dt,
        );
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
    this.height = 74,
    this.iconSize = 24,
    this.enableHaptics = true,
  });

  /// Tabs shown in the bar. Four items match the designed geometry.
  final List<NavItem> items;

  /// Selected tab index (controlled).
  final int index;

  /// Called with the new index on tap, and live while the lens drags.
  final ValueChanged<int> onChanged;

  /// Recolours the accent glass; null uses the active palette.
  final Color? color;

  /// Bar height in logical pixels. The travelling ball/bump headroom
  /// is added above it for the hop and notch bars.
  final double height;

  /// Base icon size.
  final double iconSize;

  /// Whether taps and landings may trigger haptic feedback.
  final bool enableHaptics;

  _GlassNavKind get kind;

  @override
  State<_GlassNavBarBase> createState() => _GlassNavBarState();
}

/// Liquid-glass bar with a clear lens you can tap or drag between tabs.
///
/// The lens stretches with its spring velocity and settles on the
/// selected icon, which stays visible through the glass. Colours
/// follow the active palette and theme; no extra package is required.
class SpringGlassLensNavBar extends _GlassNavBarBase {
  /// Creates a glass lens navigation bar.
  const SpringGlassLensNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height,
    super.iconSize,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.lens;
}

/// Liquid-glass bar whose accent ball hops between tabs.
///
/// The ball arcs up out of the bar, squashes on landing with a light
/// haptic, and carries the selected icon with it. Colours follow the
/// active palette and theme; no extra package is required.
class SpringHopGlassNavBar extends _GlassNavBarBase {
  /// Creates a hop glass navigation bar.
  const SpringHopGlassNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height,
    super.iconSize,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.hop;
}

/// Liquid-glass bar with a liquid bump that travels along its top edge.
///
/// The bump and its ball stretch with spring velocity as they melt
/// from one tab to the next. Colours follow the active palette and
/// theme; no extra package is required.
class SpringLiquidNotchNavBar extends _GlassNavBarBase {
  /// Creates a liquid notch navigation bar.
  const SpringLiquidNotchNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height,
    super.iconSize,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.notch;
}

/// Liquid-glass bar whose selected tab expands into a name pill.
///
/// The pill's leading and trailing edges spring at different rates, so
/// it stretches toward the new tab and settles showing its label.
/// Colours follow the active palette and theme; no extra package is
/// required.
class SpringNamePillNavBar extends _GlassNavBarBase {
  /// Creates a name pill navigation bar.
  const SpringNamePillNavBar({
    super.key,
    required super.items,
    required super.index,
    required super.onChanged,
    super.color,
    super.height,
    super.iconSize,
    super.enableHaptics,
  });

  @override
  _GlassNavKind get kind => _GlassNavKind.pill;
}

class _GlassNavBarState extends State<_GlassNavBarBase>
    with SingleTickerProviderStateMixin {
  late final _GlassNavSimulation _simulation;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _hasLast = false;
  bool _visible = false;
  bool _reducedMotion = false;
  double _lastWidth = 0;
  _GlassNavGeometry? _geometry;
  final SpringLiveRenderGovernor _governor = SpringLiveRenderGovernor();
  ui.FragmentShader? _shader;

  int get _itemCount => math.max(1, widget.items.length);

  int get _clampedIndex => widget.index.clamp(0, _itemCount - 1).toInt();

  double get _headroom {
    final scale = widget.height / 74;
    switch (widget.kind) {
      case _GlassNavKind.hop:
        return 82 * scale;
      case _GlassNavKind.notch:
        return 34 * scale;
      case _GlassNavKind.lens:
      case _GlassNavKind.pill:
        return 8 * scale;
    }
  }

  @override
  void initState() {
    super.initState();
    _simulation = _GlassNavSimulation(
      kind: widget.kind,
      selected: _clampedIndex,
    );
    _ticker = createTicker((elapsed) {
      if (!_hasLast) {
        _hasLast = true;
        _last = elapsed;
        return;
      }
      final dt = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      final geo = _geometry;
      if (geo == null) return;
      _governor.observeFrame(dt);
      _simulation.advance(dt, geo, widget.enableHaptics);
    });
    _loadShader();
  }

  @override
  void didUpdateWidget(_GlassNavBarBase oldWidget) {
    super.didUpdateWidget(oldWidget);
    final geo = _geometry;
    if (geo != null && _clampedIndex != _simulation.selected) {
      _simulation.select(_clampedIndex, geo);
      if (_reducedMotion) _simulation.snapToSelected(geo);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced && !_reducedMotion && _geometry != null) {
      _simulation.snapToSelected(_geometry!);
    }
    _reducedMotion = reduced;
    _syncTicker();
  }

  void _setVisible(bool visible) {
    _visible = visible;
    _syncTicker();
  }

  void _syncTicker() {
    final shouldRun = _visible && !_reducedMotion;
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
      // The calm fallback bar stays up; icons still work.
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _simulation.dispose();
    _shader?.dispose();
    super.dispose();
  }

  void _choose(int i, _GlassNavGeometry geo, {bool fromDrag = false}) {
    if (i == _simulation.selected) return;
    _simulation.select(i, geo);
    if (_reducedMotion) _simulation.snapToSelected(geo);
    if (widget.enableHaptics) HapticFeedback.selectionClick();
    widget.onChanged(i);
  }

  int _slotAt(double x, _GlassNavGeometry geo) {
    if (widget.kind == _GlassNavKind.pill) {
      final layout = _simulation.pillSlots(geo);
      for (var i = 0; i < layout.length; i++) {
        if (x >= layout[i].left && x < layout[i].left + layout[i].width) {
          return i;
        }
      }
    }
    final fraction = (x - geo.barX) / geo.barWidth;
    return (fraction * _itemCount).floor().clamp(0, _itemCount - 1).toInt();
  }

  void _pointerDown(Offset position, _GlassNavGeometry geo) {
    if (position.dy < geo.barTop - _headroom * 0.4) return;
    if (widget.kind == _GlassNavKind.lens) {
      _simulation.drag = true;
      _simulation.dragX = _clampLens(position.dx, geo);
    }
    _choose(_slotAt(position.dx, geo), geo);
  }

  void _pointerMove(Offset position, _GlassNavGeometry geo) {
    if (widget.kind != _GlassNavKind.lens || !_simulation.drag) return;
    _simulation.dragX = _clampLens(position.dx, geo);
    _choose(_slotAt(position.dx, geo), geo, fromDrag: true);
  }

  double _clampLens(double x, _GlassNavGeometry geo) {
    final half = 39 * geo.scale;
    return x.clamp(geo.barX + half, geo.barX + geo.barWidth - half).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.springIsDark;
    final accent = widget.color ?? context.springPrimary;
    final ink = context.springInk;
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    return SpringLiveVisibilityGate(
      onActiveChanged: _setVisible,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 390.0;
          final geo = _GlassNavGeometry(
            width: width,
            barHeight: widget.height,
            headroom: _headroom,
            itemCount: _itemCount,
          );
          if (_lastWidth > 0 && width != _lastWidth) {
            _simulation.rescale(width / _lastWidth);
          }
          _lastWidth = width;
          _geometry = geo;
          _simulation.prime(geo);
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) => _pointerDown(event.localPosition, geo),
            onPointerMove: (event) => _pointerMove(event.localPosition, geo),
            onPointerUp: (_) => _simulation.drag = false,
            onPointerCancel: (_) => _simulation.drag = false,
            child: SizedBox(
              width: width,
              height: geo.totalHeight,
              child: ListenableBuilder(
                listenable: _simulation,
                builder: (context, child) {
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (_shader != null)
                        RepaintBoundary(
                          child: CustomPaint(
                            size: Size(width, geo.totalHeight),
                            painter: _GlassNavPainter(
                              shader: _shader!,
                              simulation: _simulation,
                              geometry: geo,
                              governor: _governor,
                              devicePixelRatio: devicePixelRatio,
                              dark: dark,
                              accent: accent,
                            ),
                          ),
                        )
                      else
                        _fallbackBar(geo, dark, accent),
                      ..._icons(geo, dark, accent, ink),
                      ..._semantics(geo),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  /// Calm bar shown while the shader loads or if it cannot compile.
  /// Icons and the selection indicator still work.
  Widget _fallbackBar(_GlassNavGeometry geo, bool dark, Color accent) {
    final sim = _simulation;
    final scale = geo.scale;
    Widget indicator;
    switch (widget.kind) {
      case _GlassNavKind.lens:
        indicator = Positioned(
          left: sim.lens.x - 39 * scale,
          top: geo.barCenterY - 31.5 * scale,
          child: _fallbackPill(78 * scale, 63 * scale, accent, 0.22),
        );
      case _GlassNavKind.hop:
        indicator = Positioned(
          left: sim.hopX - 24 * scale,
          top: _hopCenterY(geo) - 24 * scale,
          child: _fallbackPill(48 * scale, 48 * scale, accent, 0.92),
        );
      case _GlassNavKind.notch:
        indicator = Positioned(
          left: sim.notch.x - 24 * scale,
          top: geo.barTop - 24 * scale,
          child: _fallbackPill(
            48 * scale,
            48 * scale,
            dark ? Colors.white : const Color(0xFF14161F),
            0.92,
          ),
        );
      case _GlassNavKind.pill:
        indicator = Positioned(
          left: sim.pillLeft.x,
          top: geo.barCenterY - 30 * scale,
          child: _fallbackPill(
            math.max(40 * scale, sim.pillRight.x - sim.pillLeft.x),
            60 * scale,
            accent,
            0.92,
          ),
        );
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: geo.barX,
          top: geo.barTop,
          child: Container(
            width: geo.barWidth,
            height: geo.barHeight,
            decoration: BoxDecoration(
              color: (dark ? Colors.white : Colors.black)
                  .withValues(alpha: dark ? 0.10 : 0.05),
              borderRadius: BorderRadius.circular(26 * scale),
              border: Border.all(
                color: (dark ? Colors.white : Colors.black)
                    .withValues(alpha: 0.14),
              ),
            ),
          ),
        ),
        indicator,
      ],
    );
  }

  Widget _fallbackPill(
    double width,
    double height,
    Color color,
    double alpha,
  ) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
  }

  double _hopCenterY(_GlassNavGeometry geo) {
    return geo.barCenterY -
        (38 + 50 * math.sin(math.pi * _simulation.hopU)) * geo.scale;
  }

  List<Widget> _icons(
    _GlassNavGeometry geo,
    bool dark,
    Color accent,
    Color ink,
  ) {
    final sim = _simulation;
    final on = sim.onAmounts(geo);
    final widgets = <Widget>[];
    for (var i = 0; i < _itemCount; i++) {
      final item = widget.items[i];
      double centerX;
      double centerY = geo.barCenterY;
      Color color;
      double alpha;
      var iconScale = 1.0;
      switch (widget.kind) {
        case _GlassNavKind.lens:
          centerX = geo.slotCenter(i);
          color = Color.lerp(ink, accent, on[i])!;
          alpha = 0.48 + 0.52 * on[i];
          iconScale = 1 + 0.10 * on[i];
        case _GlassNavKind.hop:
          centerX = geo.slotCenter(i);
          color = ink;
          alpha = 0.48 * (1 - on[i]);
        case _GlassNavKind.notch:
          centerX = geo.slotCenter(i);
          color = ink;
          alpha = 0.48 * (1 - on[i]);
        case _GlassNavKind.pill:
          centerX = sim.iconX(geo)[i];
          final onColor = dark ? const Color(0xFF0C121E) : Colors.white;
          color = Color.lerp(ink, onColor, on[i])!;
          alpha = 0.48 + 0.52 * on[i];
      }
      if (alpha > 0.01) {
        widgets.add(
          Positioned(
            left: centerX - widget.iconSize / 2,
            top: centerY - widget.iconSize / 2,
            child: Transform.scale(
              scale: iconScale,
              child: Icon(
                item.icon,
                size: widget.iconSize,
                color: color.withValues(alpha: alpha),
              ),
            ),
          ),
        );
      }
      if (item.badge > 0) {
        widgets.add(
          Positioned(
            left: centerX + widget.iconSize * 0.28,
            top: centerY - widget.iconSize * 0.62,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${item.badge}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      }
      if (widget.kind == _GlassNavKind.pill && on[i] > 0.02) {
        final labelAlpha =
            ((on[i] - 0.45) / 0.55).clamp(0.0, 1.0).toDouble();
        if (labelAlpha > 0) {
          widgets.add(
            Positioned(
              left: centerX + 18 * geo.scale,
              top: geo.barCenterY - 9 * geo.scale,
              child: Opacity(
                opacity: labelAlpha,
                child: Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 13 * geo.scale,
                    fontWeight: FontWeight.w700,
                    color: dark ? const Color(0xFF0C121E) : Colors.white,
                  ),
                ),
              ),
            ),
          );
        }
      }
    }
    // The travelling ball carries the selected icon with it.
    if (widget.kind == _GlassNavKind.hop ||
        widget.kind == _GlassNavKind.notch) {
      final i = sim.selected;
      final ballX =
          widget.kind == _GlassNavKind.hop ? sim.hopX : sim.notch.x;
      final ballY = widget.kind == _GlassNavKind.hop
          ? _hopCenterY(geo)
          : geo.barTop;
      final ballIconColor = widget.kind == _GlassNavKind.hop
          ? Colors.white
          : (dark ? const Color(0xFF06070A) : Colors.white);
      if (on[i] > 0.01) {
        widgets.add(
          Positioned(
            left: ballX - widget.iconSize / 2,
            top: ballY - widget.iconSize / 2,
            child: Icon(
              widget.items[i].icon,
              size: widget.iconSize,
              color: ballIconColor.withValues(alpha: on[i]),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  List<Widget> _semantics(_GlassNavGeometry geo) {
    return [
      for (var i = 0; i < _itemCount; i++)
        Positioned(
          left: geo.barX + geo.barWidth * i / _itemCount,
          top: geo.barTop,
          width: geo.barWidth / _itemCount,
          height: geo.barHeight,
          child: Semantics(
            button: true,
            selected: i == _simulation.selected,
            label: widget.items[i].label,
            onTap: () => _choose(i, geo),
            child: const SizedBox.expand(),
          ),
        ),
    ];
  }
}

class _GlassNavPainter extends CustomPainter {
  _GlassNavPainter({
    required this.shader,
    required this.simulation,
    required this.geometry,
    required this.governor,
    required this.devicePixelRatio,
    required this.dark,
    required this.accent,
  });

  final ui.FragmentShader shader;
  final _GlassNavSimulation simulation;
  final _GlassNavGeometry geometry;
  final SpringLiveRenderGovernor governor;
  final double devicePixelRatio;
  final bool dark;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final sim = simulation;
    final geo = geometry;
    final scale = geo.scale;
    final hopY = geo.barCenterY -
        (38 + 50 * math.sin(math.pi * sim.hopU)) * scale;
    paintSpringLiveShader(
      canvas: canvas,
      size: size,
      shader: shader,
      governor: governor,
      devicePixelRatio: devicePixelRatio,
      values: (width, height) => <double>[
        // uSize: render width/height, logical width/height
        width,
        height,
        size.width,
        size.height,
        // uKindDark: kind, dark, design scale, unused
        sim.kind.index.toDouble(),
        dark ? 1 : 0,
        scale,
        0,
        // uAccent
        accent.r,
        accent.g,
        accent.b,
        accent.a,
        // uBar: x, top, width, height (logical pixels)
        geo.barX,
        geo.barTop,
        geo.barWidth,
        geo.barHeight,
        // uA: lensX, lensStretch, hopX, hopY
        sim.lens.x,
        (sim.lens.v.abs() / 1500).clamp(0.0, 0.32).toDouble(),
        sim.hopX,
        hopY,
        // uB: hopSquash, notchX, notchSquash, pillLeft
        sim.squash.x.clamp(-0.5, 0.6).toDouble(),
        sim.notch.x,
        (sim.notch.v.abs() / 900).clamp(0.0, 0.42).toDouble(),
        sim.pillLeft.x,
        // uPillW
        math.max(40 * scale, sim.pillRight.x - sim.pillLeft.x),
      ],
    );
  }

  @override
  bool shouldRepaint(_GlassNavPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.dark != dark ||
        oldDelegate.accent != accent ||
        oldDelegate.geometry.width != geometry.width ||
        oldDelegate.geometry.barHeight != geometry.barHeight;
  }
}
