import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../live/live_scene_shell.dart';

// All measurements follow the 390 x 844 design screen, matching
// shaders/nav.frag.
const List<double> _barY = [216.0, 345.0, 474.0, 603.0];
const List<String> _labels = ['Home', 'Search', 'Saved', 'Profile'];

double _slot(int i) => 58 + 91.3 * i;

class _Spring {
  _Spring([this.x = 0]);

  double x;
  double v = 0;

  void to(double target, double k, double d, double dt) {
    v += ((target - x) * k - v * d) * dt;
    x += v * dt;
  }
}

/// Physics for the four liquid-glass bars. The simulation is unchanged
/// from the supplied source; only names, comments and haptic gating were
/// adapted for package use.
class _GlassNavigationSimulation extends ChangeNotifier {
  _GlassNavigationSimulation({required this.enableHaptics});

  final bool enableHaptics;

  double t = 0;
  double _idle = 0;
  double _auto = 0;
  double dragX = 0;
  bool drag = false;
  bool _first = true;
  bool dark = true;
  bool scrolling = false;
  double reveal = 2000;
  double scroll = 0;
  double _scrollVelocity = 0;
  double _lastY = 0;

  final List<int> selected = [1, 2, 3, 3];
  final _Spring lens = _Spring(_slot(1));
  final _Spring squash = _Spring();
  final _Spring notch = _Spring(_slot(3));
  final _Spring pillLeft = _Spring();
  final _Spring pillRight = _Spring();
  final List<_Spring> pillOn = [
    _Spring(),
    _Spring(),
    _Spring(),
    _Spring(1),
  ];
  double _hopFrom = _slot(2);
  double _hopTo = _slot(2);
  double hopU = 1;
  final List<double> lensOn = [0, 1, 0, 0];
  List<double> iconX = [0, 0, 0, 0];

  bool darkAt(double x, double y) {
    final dx = x - 352;
    final dy = y - 58;
    return math.sqrt(dx * dx + dy * dy) < reveal ? dark : !dark;
  }

  double get hopX {
    final u = hopU;
    final e = u < 0.5 ? 2 * u * u : 1 - math.pow(-2 * u + 2, 2) / 2;
    return _hopFrom + (_hopTo - _hopFrom) * e;
  }

  /// Name-pill layout: each tab's left edge, width and "on" amount.
  List<({double left, double width, double on})> slots() {
    final weights = [
      for (final spring in pillOn) spring.x.clamp(0.0, 1.0).toDouble(),
    ];
    final raw = [for (final weight in weights) 68 + 95 * weight];
    final sum = raw.reduce((a, b) => a + b);
    var x = 11.5;
    final result = <({double left, double width, double on})>[];
    for (var i = 0; i < 4; i++) {
      final width = raw[i] * 367 / sum;
      result.add((left: x, width: width, on: weights[i]));
      x += width;
    }
    return result;
  }

  void _selectionClick() {
    if (enableHaptics) HapticFeedback.selectionClick();
  }

  void select(int bar, int i) {
    if (selected[bar] == i) return;
    if (bar == 1) {
      _hopFrom = hopX;
      _hopTo = _slot(i);
      hopU = 0;
    }
    selected[bar] = i;
  }

  void down(double x, double y) {
    _idle = 0;
    final dx = x - 352;
    final dy = y - 58;
    if (dx * dx + dy * dy < 28 * 28) {
      dark = !dark;
      reveal = 0;
      if (enableHaptics) HapticFeedback.mediumImpact();
      return;
    }
    for (var bar = 0; bar < 4; bar++) {
      final top = (bar == 1 || bar == 2) ? 70 : 40;
      if (y <= _barY[bar] - top || y >= _barY[bar] + 40) continue;
      int? i;
      if (bar == 3) {
        final layout = slots();
        for (var k = 0; k < 4; k++) {
          if (x >= layout[k].left && x < layout[k].left + layout[k].width) {
            i = k;
          }
        }
      } else {
        i = ((x - 58) / 91.3).round().clamp(0, 3).toInt();
      }
      if (i == null) break;
      if (bar == 0) {
        drag = true;
        dragX = x.clamp(45.0, 345.0).toDouble();
      }
      select(bar, i);
      _selectionClick();
      return;
    }
    // Outside the bars, the feed itself scrolls.
    scrolling = true;
    _lastY = y;
    _scrollVelocity = 0;
  }

  void move(double x, double y) {
    if (scrolling) {
      final dy = _lastY - y;
      _lastY = y;
      scroll += dy;
      _scrollVelocity = (dy * 55).clamp(-1800.0, 1800.0).toDouble();
      return;
    }
    if (!drag) return;
    _idle = 0;
    dragX = x.clamp(45.0, 345.0).toDouble();
    final i = ((x - 58) / 91.3).round().clamp(0, 3).toInt();
    if (i != selected[0]) {
      selected[0] = i;
      _selectionClick();
    }
  }

  void up() {
    drag = false;
    scrolling = false;
  }

  void advance(double frame) {
    var dt = math.min(frame, 0.033);
    while (dt > 0) {
      final step = math.min(dt, 1 / 120);
      _step(step);
      dt -= step;
    }
    notifyListeners();
  }

  void _step(double dt) {
    t += dt;
    _idle += dt;
    if (reveal < 2000) {
      reveal = math.min(2000, reveal + dt * (300 + reveal * 4));
    }
    if (!scrolling) {
      scroll += (_scrollVelocity + 14) * dt;
      _scrollVelocity *= math.exp(-dt * 2.5);
    } else {
      // Holding the finger still must not fling the feed on release.
      _scrollVelocity *= math.exp(-dt * 14);
    }
    // After three idle seconds the demo plays by itself.
    if (_idle > 3) {
      _auto += dt;
      if (_auto > 1.5) {
        _auto = 0;
        for (var bar = 0; bar < 4; bar++) {
          select(bar, (selected[bar] + 1) % 4);
        }
      }
    }
    lens.to(drag ? dragX : _slot(selected[0]), 260, drag ? 30 : 22, dt);
    for (var i = 0; i < 4; i++) {
      lensOn[i] =
          (1 - (lens.x - _slot(i)).abs() / 70).clamp(0.0, 1.0).toDouble();
    }
    if (hopU < 1) {
      hopU = math.min(1, hopU + dt / 0.56);
      if (hopU >= 1) {
        squash.v += 7;
        if (_idle < 1.5 && enableHaptics) HapticFeedback.lightImpact();
      }
    }
    squash.to(0, 320, 15, dt);
    notch.to(_slot(selected[2]), 170, 19, dt);
    for (var i = 0; i < 4; i++) {
      pillOn[i].to(selected[3] == i ? 1 : 0, 230, 26, dt);
    }
    final layout = slots();
    final target = layout[selected[3]];
    final left = target.left;
    final rightEdge = target.left + target.width;
    if (_first) {
      pillLeft.x = left;
      pillRight.x = rightEdge;
      _first = false;
    }
    final movingRight =
        (left + rightEdge) / 2 > (pillLeft.x + pillRight.x) / 2;
    pillLeft.to(left, movingRight ? 190 : 380, movingRight ? 24 : 31, dt);
    pillRight.to(
      rightEdge,
      movingRight ? 380 : 190,
      movingRight ? 31 : 24,
      dt,
    );
    iconX = [
      for (final slot in layout) slot.left + slot.width / 2 - 27 * slot.on,
    ];
  }

  List<double> get hopOn {
    final amounts = <double>[0, 0, 0, 0];
    final to = selected[1];
    final from = ((_hopFrom - 58) / 91.3).round().clamp(0, 3).toInt();
    if (hopU >= 1) {
      amounts[to] = 1;
    } else {
      amounts[from] = (1 - hopU * 4).clamp(0.0, 1.0).toDouble();
      amounts[to] =
          math.max(amounts[to], ((hopU - 0.7) / 0.3).clamp(0.0, 1.0));
    }
    return amounts;
  }

  List<double> get notchOn => [
        for (var i = 0; i < 4; i++)
          (1 - (notch.x - _slot(i)).abs() / 60).clamp(0.0, 1.0).toDouble(),
      ];
}

/// Four liquid-glass navigation bars over a live scrolling feed.
///
/// Glass Lens (drag the lens), Hop (the ball jumps between tabs),
/// Liquid Notch (the bump travels along the bar) and Name Pill (the
/// selected tab expands to show its name), all rendered by one bundled
/// fragment shader with custom Dart spring physics. Tap any icon, drag
/// outside the bars to scroll the feed, and tap the sun/moon button to
/// flip the scene between light and dark with a circular reveal. After
/// three idle seconds the bars demo themselves. No extra package is
/// required.
class SpringGlassNavigation extends StatefulWidget {
  /// Creates the glass navigation scene.
  const SpringGlassNavigation({
    super.key,
    this.height = 720,
    this.borderRadius = 24,
    this.enableHaptics = true,
    this.showCaption = true,
  });

  /// Height of the scene in logical pixels. The design screen is
  /// 390 x 844, so taller heights show the bars closer to full size.
  final double height;

  /// Corner radius used to clip the scene.
  final double borderRadius;

  /// Whether scene interactions may trigger haptic feedback.
  final bool enableHaptics;

  /// Whether to show the scene title, bar labels and hint text.
  final bool showCaption;

  @override
  State<SpringGlassNavigation> createState() => _SpringGlassNavigationState();
}

class _SpringGlassNavigationState extends State<SpringGlassNavigation>
    with SingleTickerProviderStateMixin {
  late final _GlassNavigationSimulation _simulation;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _hasLast = false;
  bool _visible = false;
  bool _reducedMotion = false;
  bool _primed = false;
  bool _themed = false;
  final SpringLiveRenderGovernor _governor = SpringLiveRenderGovernor();
  final _GlassNavigationTextCache _textCache = _GlassNavigationTextCache();
  final ValueNotifier<bool> _backButtonDark = ValueNotifier<bool>(true);
  ui.FragmentShader? _shader;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _simulation =
        _GlassNavigationSimulation(enableHaptics: widget.enableHaptics);
    _ticker = createTicker((elapsed) {
      if (!_hasLast) {
        _hasLast = true;
        _last = elapsed;
        return;
      }
      final dt = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      _governor.observeFrame(dt);
      _simulation.advance(dt);
      _syncBackButton();
    });
    _loadShader();
  }

  void _syncBackButton() {
    final dark = _simulation.darkAt(30, 58);
    if (_backButtonDark.value != dark) _backButtonDark.value = dark;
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_themed) {
      // The scene starts in the phone's own theme, as supplied.
      _simulation.dark =
          MediaQuery.platformBrightnessOf(context) == Brightness.dark;
      _themed = true;
      _syncBackButton();
    }
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced && !_primed) {
      _primed = true;
      // Settle on a representative still frame instead of animating.
      for (var i = 0; i < 40; i++) {
        _simulation.advance(0.033);
      }
      _syncBackButton();
    }
    _reducedMotion = reduced;
    _syncTicker();
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        springLiveShaderAsset('nav.frag'),
      );
      if (mounted) {
        setState(() => _shader = program.fragmentShader());
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error);
      }
    }
  }

  @override
  void dispose() {
    _backButtonDark.dispose();
    _textCache.dispose();
    _ticker.dispose();
    _simulation.dispose();
    _shader?.dispose();
    super.dispose();
  }

  Offset _designPoint(Offset position, Size size) {
    final scale = math.min(size.width / 390, size.height / 844);
    return Offset(
      (position.dx - size.width / 2) / scale + 195,
      (position.dy - size.height / 2) / scale + 422,
    );
  }

  @override
  Widget build(BuildContext context) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    return SpringLiveVisibilityGate(
      onActiveChanged: _setVisible,
      child: SpringLiveSceneShell(
        height: widget.height,
        borderRadius: widget.borderRadius,
        semanticLabel:
            'Glass navigation scene with four liquid glass bars. Tap any '
            'icon, drag outside the bars to scroll the feed, and tap the '
            'sun or moon button to switch the scene theme.',
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, widget.height);
            return Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) {
                final point = _designPoint(event.localPosition, size);
                _simulation.down(point.dx, point.dy);
              },
              onPointerMove: (event) {
                final point = _designPoint(event.localPosition, size);
                _simulation.move(point.dx, point.dy);
              },
              onPointerUp: (_) => _simulation.up(),
              onPointerCancel: (_) => _simulation.up(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_shader != null)
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: _GlassNavigationPainter(
                          _shader!,
                          _simulation,
                          _governor,
                          devicePixelRatio,
                          _textCache,
                          showCaption: widget.showCaption,
                        ),
                      ),
                    )
                  else
                    SpringLiveSceneFallback(
                      title: 'Glass Navigation',
                      icon: Icons.navigation_rounded,
                      colors: const [Color(0xFF3B2F8F), Color(0xFF0B0B0E)],
                      unavailable: _error != null,
                    ),
                  // The scene keeps its own back button, coloured for the
                  // theme currently revealed behind it.
                  SafeArea(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _backButtonDark,
                        builder: (context, dark, child) {
                          return Navigator.canPop(context)
                              ? Material(
                                  color: Colors.transparent,
                                  child: BackButton(
                                    color: dark ? Colors.white : Colors.black,
                                  ),
                                )
                              : const SizedBox(width: 48, height: 48);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Caches laid-out static scene text so painting a frame does not
/// re-layout the title, labels and hint every time. Only the name-pill
/// labels, whose alpha and position animate, are laid out per frame.
class _GlassNavigationTextCache {
  final Map<String, TextPainter> _painters = {};

  TextPainter painter(
    String key,
    String value, {
    required double fontSize,
    required FontWeight weight,
    required Color color,
  }) {
    return _painters.putIfAbsent(key, () {
      return TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: value,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: weight,
            color: color,
          ),
        ),
      )..layout();
    });
  }

  void dispose() {
    for (final painter in _painters.values) {
      painter.dispose();
    }
    _painters.clear();
  }
}

class _GlassNavigationPainter extends CustomPainter {
  _GlassNavigationPainter(
    this.shader,
    this.simulation,
    this.governor,
    this.devicePixelRatio,
    this.textCache, {
    required this.showCaption,
  }) : super(repaint: simulation);

  final ui.FragmentShader shader;
  final _GlassNavigationSimulation simulation;
  final SpringLiveRenderGovernor governor;
  final double devicePixelRatio;
  final _GlassNavigationTextCache textCache;
  final bool showCaption;

  @override
  void paint(Canvas canvas, Size size) {
    final sim = simulation;
    paintSpringLiveShader(
      canvas: canvas,
      size: size,
      shader: shader,
      governor: governor,
      devicePixelRatio: devicePixelRatio,
      values: (width, height) => <double>[
        width,
        height,
        sim.t,
        // uA
        sim.lens.x,
        (sim.lens.v.abs() / 1500).clamp(0.0, 0.32).toDouble(),
        sim.hopX,
        _barY[1] - 38 - 50 * math.sin(math.pi * sim.hopU),
        // uB
        sim.squash.x.clamp(-0.5, 0.6).toDouble(),
        sim.notch.x,
        (sim.notch.v.abs() / 900).clamp(0.0, 0.42).toDouble(),
        sim.pillLeft.x,
        // uPillW, uIx
        math.max(40.0, sim.pillRight.x - sim.pillLeft.x),
        ...sim.iconX,
        ...sim.lensOn,
        ...sim.hopOn,
        ...sim.notchOn,
        for (final spring in sim.pillOn)
          spring.x.clamp(0.0, 1.0).toDouble(),
        // uTh
        sim.dark ? 1 : 0,
        sim.reveal,
        sim.scroll,
        0,
      ],
    );
    _paintTexts(canvas, size);
  }

  void _paintTexts(Canvas canvas, Size size) {
    final sim = simulation;
    final scale = math.min(size.width / 390, size.height / 844);
    canvas.save();
    canvas.translate(size.width / 2 - 195 * scale, size.height / 2 - 422 * scale);
    canvas.scale(scale);

    Color ink(double x, double y, double alpha) {
      return (sim.darkAt(x, y) ? Colors.white : const Color(0xFF12141C))
          .withValues(alpha: alpha);
    }

    void cachedText(
      String key,
      String value,
      double x,
      double y, {
      double fontSize = 12,
      FontWeight weight = FontWeight.w500,
      required Color color,
      bool centre = false,
    }) {
      final painter = textCache.painter(
        '$key-${color.toARGB32()}',
        value,
        fontSize: fontSize,
        weight: weight,
        color: color,
      );
      painter.paint(
        canvas,
        Offset(centre ? x - painter.width / 2 : x, y - painter.height / 2),
      );
    }

    if (showCaption) {
      cachedText(
        'title',
        'Liquid Glass Navigation',
        195,
        102,
        fontSize: 27,
        weight: FontWeight.w700,
        centre: true,
        color: ink(195, 102, 0.96),
      );

      const names = ['Glass Lens', 'Hop', 'Liquid Notch', 'Name Pill'];
      const tops = [160.0, 271.0, 400.0, 547.0];
      for (var i = 0; i < 4; i++) {
        cachedText(
          'number-$i',
          '0${i + 1}',
          13,
          tops[i],
          fontSize: 10,
          color: ink(12, tops[i], 0.45),
        );
        cachedText(
          'name-$i',
          names[i],
          30,
          tops[i],
          fontSize: 12.5,
          weight: FontWeight.w600,
          color: ink(40, tops[i], 0.9),
        );
      }
    }

    for (var i = 0; i < 4; i++) {
      final alpha =
          ((sim.pillOn[i].x - 0.45) / 0.55).clamp(0.0, 1.0).toDouble();
      if (alpha > 0) {
        final painter = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: _labels[i],
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: (sim.darkAt(sim.iconX[i], _barY[3])
                      ? const Color(0xFF0C121E)
                      : Colors.white)
                  .withValues(alpha: alpha),
            ),
          ),
        )..layout();
        painter.paint(
          canvas,
          Offset(sim.iconX[i] + 18, _barY[3] - painter.height / 2),
        );
        painter.dispose();
      }
    }

    if (showCaption) {
      cachedText(
        'hint',
        'Tap any icon · drag to scroll',
        195,
        690,
        centre: true,
        color: ink(195, 690, 0.6),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlassNavigationPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.showCaption != showCaption;
  }
}
