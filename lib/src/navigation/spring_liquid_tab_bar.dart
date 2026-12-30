import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/glass.dart';
import '../live/live_scene_shell.dart';
import 'navigation.dart' show NavItem;

// The Liquid Tab Bar from the supplied code, kept as close to the
// original as possible.
//
// The original is one 390 x 844 design screen: the shader draws the
// whole screen (chat feed, message field, then the tab bar at design
// y = 794 with five slots centred at x = 195 + (i - 2) * 64) and Dart
// runs the lens spring simulation in design coordinates. Only two
// things are removed here:
//
// 1. The background/feed: outside the bar and its shadow the shader
//    is transparent, so the host app's own background shows through.
//    Inside the glass the feed is still sampled for refraction,
//    exactly as supplied, so the glass look is unchanged.
// 2. The light/dark scene: no sun/moon button, reveal animation or
//    private theme state. The shader's dark flag comes from the host
//    app theme and the reveal radius stays fully open.
//
// The widget crops the design canvas to the bar's band and maps touch
// back into the same design coordinates, so bar geometry, icon
// positions, the lens and the spring physics are the original ones.
// Feed scrolling and the idle auto-demo are gone.

/// Top of the bar's crop band in design coordinates. The band holds
/// the lifted lens above the bar and the soft shadow below it.
const double _bandTop = 754;

/// Height of the crop band in design pixels (to the screen edge).
const double _bandHeight = 90;

/// Design-space bar centre line, as in the supplied code.
const double _barY = 794;

/// The supplied simulation, minus feed scroll, idle auto-demo and the
/// sun/moon theme toggle.
class _TabSim extends ChangeNotifier {
  _TabSim({required int selected}) {
    sel = selected;
    x = slot(selected);
  }

  double x = 67;
  double v = 0;
  double press = 0;
  double _pv = 0;
  double _hold = 0;
  double _dragX = 0;
  bool drag = false;
  int sel = 0;

  double get barScale => 1 + 0.043 * press;

  double slot(int i) => 195 + (i - 2) * 64 * barScale;

  double get stretch => (v.abs() / 2600).clamp(0.0, 0.2).toDouble();

  int _near(double px) =>
      ((px - 195) / (64 * barScale) + 2).round().clamp(0, 4).toInt();

  void _select(int i) {
    if (i == sel) return;
    sel = i;
    _hold = 0.22;
  }

  /// External selection change (controlled index).
  void select(int i) => _select(i);

  /// Pointer down in design coordinates. Returns the tab chosen, or
  /// null when the selection did not move.
  int? down(double px, double py) {
    if ((py - _barY).abs() >= 40) return null;
    drag = true;
    _dragX = px.clamp(67.0, 323.0).toDouble();
    final before = sel;
    _select(_near(px));
    return sel == before ? null : sel;
  }

  /// Pointer move in design coordinates while the lens drags.
  /// Returns the tab chosen, or null when the selection did not move.
  int? move(double px, double py) {
    if (!drag) return null;
    _dragX = px.clamp(67.0, 323.0).toDouble();
    final i = _near(px);
    if (i == sel) return null;
    sel = i;
    return i;
  }

  void up() {
    if (drag) _hold = 0.12;
    drag = false;
  }

  /// Snaps the lens onto the selected tab (reduced motion).
  void snapToSelected() {
    x = slot(sel);
    v = 0;
    press = 0;
    _pv = 0;
    _hold = 0;
    drag = false;
    notifyListeners();
  }

  void advance(double frame) {
    var left = math.min(frame, 0.033);
    while (left > 0) {
      final h = math.min(left, 1 / 120);
      _step(h);
      left -= h;
    }
    notifyListeners();
  }

  void _step(double dt) {
    final target = drag ? _dragX : slot(sel);
    v += ((target - x) * (drag ? 420 : 250) - v * (drag ? 34 : 24)) * dt;
    x += v * dt;
    if (_hold > 0) _hold -= dt;
    final lifted = drag || _hold > 0 || (target - x).abs() > 7;
    _pv += (((lifted ? 1 : 0) - press) * 380 - _pv * 27) * dt;
    press += _pv * dt;
  }
}

/// Liquid-glass tab bar with a clear lens you can tap or drag.
///
/// The lens lifts and stretches with its spring velocity while it
/// travels, magnifying the icon underneath, then settles back into
/// the bar as a resting pill. It sits on the host app's background
/// and follows its light/dark theme; no extra package is required.
class SpringLiquidTabBar extends StatefulWidget {
  /// Creates a liquid tab bar.
  const SpringLiquidTabBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height = 62.8,
    this.enableHaptics = true,
  });

  /// The five tabs. Labels feed accessibility; the icons are the
  /// designed chat/news/bulb/tick/group glyphs drawn by the shader,
  /// exactly as supplied.
  final List<NavItem> items;

  /// Selected tab index (controlled).
  final int index;

  /// Called with the new index on tap, and live while the lens drags.
  final ValueChanged<int> onChanged;

  /// Overrides the resting pill tint. Null keeps the original tint
  /// for the current theme.
  final Color? color;

  /// Bar height in logical pixels at the designed 390 width. The bar
  /// scales down uniformly on narrower widths, keeping the original
  /// proportions; the lifted-lens band is added above and below it.
  final double height;

  /// Whether taps and drag selection may trigger haptic feedback.
  final bool enableHaptics;

  @override
  State<SpringLiquidTabBar> createState() => _SpringLiquidTabBarState();
}

class _SpringLiquidTabBarState extends State<SpringLiquidTabBar>
    with SingleTickerProviderStateMixin {
  late final _TabSim _sim;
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

  int get _clampedIndex => widget.index.clamp(0, 4).toInt();

  @override
  void initState() {
    super.initState();
    _sim = _TabSim(selected: _clampedIndex);
    _ticker = createTicker((elapsed) {
      if (!_hasLast) {
        _hasLast = true;
        _last = elapsed;
        return;
      }
      final dt = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      _governor.observeFrame(dt);
      _sim.advance(dt);
    });
    _loadShader();
    _syncTicker();
  }

  @override
  void didUpdateWidget(SpringLiquidTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_clampedIndex != _sim.sel) {
      _sim.select(_clampedIndex);
      if (_reducedMotion) {
        _sim.snapToSelected();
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
      _sim.snapToSelected();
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
        springLiveShaderAsset('tabbar.frag'),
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
  /// wide and the bar is 62.8 tall.
  double _scale(double width) {
    return math.min(width / 390, widget.height / 62.8);
  }

  /// Widget position -> original design coordinates.
  Offset _design(Offset position, double width) {
    final s = _scale(width);
    return Offset(
      (position.dx - (width - 390 * s) / 2) / s,
      _bandTop + position.dy / s,
    );
  }

  void _report(int? chosen, {bool haptic = true}) {
    if (chosen == null) return;
    if (haptic && widget.enableHaptics) {
      HapticFeedback.selectionClick();
    }
    if (_reducedMotion) _sim.snapToSelected();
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
          final height = _bandHeight * s;
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              _touched = true;
              _syncTicker();
              final p = _design(event.localPosition, width);
              final wasDrag = _sim.drag;
              final chosen = _sim.down(p.dx, p.dy);
              if (!wasDrag && _sim.drag && widget.enableHaptics) {
                HapticFeedback.lightImpact();
              }
              _report(chosen, haptic: false);
            },
            onPointerMove: (event) {
              final p = _design(event.localPosition, width);
              _report(_sim.move(p.dx, p.dy));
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
                        painter: _LiquidTabBarPainter(
                          shader: _shader!,
                          sim: _sim,
                          scale: s,
                          dark: dark,
                          accent: widget.color,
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
          painter: _LiquidTabBarFallbackPainter(
            sim: _sim,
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
    final barTop = (_barY - 31.4 - _bandTop) * s;
    final originX = (width - 390 * s) / 2;
    return [
      for (var i = 0; i < 5 && i < widget.items.length; i++)
        Positioned(
          left: originX + (35 + 64 * i) * s,
          top: barTop,
          width: 64 * s,
          height: 62.8 * s,
          child: Semantics(
            button: true,
            selected: i == _sim.sel,
            label: widget.items[i].label,
            onTap: () {
              _touched = true;
              _syncTicker();
              if (_sim.sel != i) {
                _sim.select(i);
                _report(i);
              }
            },
            child: const SizedBox.expand(),
          ),
        ),
    ];
  }
}

/// Paints the original shader cropped to the bar's band.
class _LiquidTabBarPainter extends CustomPainter {
  _LiquidTabBarPainter({
    required this.shader,
    required this.sim,
    required this.scale,
    required this.dark,
    required this.accent,
    required this.governor,
    required this.devicePixelRatio,
  }) : super(repaint: sim);

  final ui.FragmentShader shader;
  final _TabSim sim;
  final double scale;
  final bool dark;
  final Color? accent;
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
        // uSize
        width,
        height,
        // uA: lensX, press, stretch, no feed scroll
        sim.x,
        sim.press.clamp(0.0, 1.15).toDouble(),
        sim.stretch,
        0,
        // uTh: app theme, reveal fully open
        dark ? 1 : 0,
        2000,
        0,
        0,
        // uCrop: band top, logical width, logical height, scale
        _bandTop,
        size.width,
        size.height,
        scale,
        // uAccent: override colour, alpha 1 = use it
        accent?.r ?? 0,
        accent?.g ?? 0,
        accent?.b ?? 0,
        accent == null ? 0 : 1,
      ],
    );
  }

  @override
  bool shouldRepaint(_LiquidTabBarPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.dark != dark ||
        oldDelegate.accent != accent ||
        oldDelegate.scale != scale;
  }
}

/// Plain bar with icons, in the original design geometry, shown while
/// the shader loads or if it cannot compile.
class _LiquidTabBarFallbackPainter extends CustomPainter {
  _LiquidTabBarFallbackPainter({
    required this.sim,
    required this.scale,
    required this.dark,
    required this.accent,
    required this.items,
    required this.shaderFailed,
  });

  final _TabSim sim;
  final double scale;
  final bool dark;
  final Color? accent;
  final List<NavItem> items;
  final bool shaderFailed;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scale;
    canvas.save();
    canvas.translate((size.width - 390 * s) / 2, -_bandTop * s);
    canvas.scale(s);
    final ink = dark ? Colors.white : const Color(0xFF0D0D0D);
    final press = sim.press.clamp(0.0, 1.15).toDouble();
    final barScale = 1 + 0.043 * press;

    final barRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: const Offset(195, _barY),
        width: 348.6 * barScale,
        height: 62.8 * barScale,
      ),
      Radius.circular(31.4 * barScale),
    );
    canvas.drawRRect(
      barRect.shift(const Offset(0, 6)),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.35 : 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.drawRRect(
      barRect,
      Paint()
        ..color = dark
            ? const Color(0xFF252525)
            : const Color(0xFFFDFDFD),
    );

    // Resting pill / lifted lens, in the original position and size.
    final lensWidth = (84 + 21 * press) * (1 + sim.stretch);
    final lensHeight = (54 + 20 * press) * (1 - sim.stretch * 0.45);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(sim.x, _barY),
          width: lensWidth,
          height: lensHeight,
        ),
        Radius.circular(lensHeight / 2),
      ),
      Paint()
        ..color = (accent ??
                (dark ? const Color(0xFF0F0F0F) : const Color(0xFFE8E8E8)))
            .withValues(alpha: accent == null ? 1 : 0.35),
    );

    for (var i = 0; i < 5 && i < items.length; i++) {
      final iconPainter = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: String.fromCharCode(items[i].icon.codePoint),
          style: TextStyle(
            fontSize: 24 * barScale,
            fontFamily: items[i].icon.fontFamily,
            package: items[i].icon.fontPackage,
            color: ink,
          ),
        ),
      )..layout();
      iconPainter.paint(
        canvas,
        Offset(
          sim.slot(i) - iconPainter.width / 2,
          _barY - iconPainter.height / 2,
        ),
      );
      iconPainter.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LiquidTabBarFallbackPainter oldDelegate) => true;
}
