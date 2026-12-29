import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'live_scene_shell.dart';

/// Kettle, pouring stream, glass, biscuit and bulb physics for the chai
/// scene. The simulation is intentionally unchanged from the supplied
/// live-widget source; only names, comments and haptic gating were adapted
/// for package use.
class _ChaiSimulation extends ChangeNotifier {
  _ChaiSimulation({required this.enableHaptics});

  final bool enableHaptics;

  double t = 0;
  double tilt = 0;
  double tv = 0;
  double level = 0;
  double head = 0;
  double tail = 0;
  double fall = 0;
  double stop = 0;
  double slosh = 0;
  double sv = 0;
  double foam = 0;
  double buzz = 0;
  bool hold = false;
  bool drink = false;

  // Biscuit, bulb and phone tilt.
  static const double rx = -0.165;
  static const double ry = -0.27;
  double bx = rx;
  double by = ry;
  double vx = 0;
  double vy = 0;
  double ang = 0.35;
  double soak = 0;
  double soggy = 0;
  double cut = 0;
  double droop = 0;
  double rest = 0;
  double crumb = 0;
  double fx = 0;
  double fy = 0;
  double ox = 0;
  double oy = 0;
  double bulb = 0.04;
  double bv = 0;
  double lean = 0;
  bool inGlass = false;
  bool drag = false;

  void _lightImpact() {
    if (enableHaptics) HapticFeedback.lightImpact();
  }

  void _selectionClick() {
    if (enableHaptics) HapticFeedback.selectionClick();
  }

  void _mediumImpact() {
    if (enableHaptics) HapticFeedback.mediumImpact();
  }

  void _heavyImpact() {
    if (enableHaptics) HapticFeedback.heavyImpact();
  }

  /// Returns true when the biscuit or bulb was touched.
  bool grab(double x, double y) {
    if ((x - bx).abs() < 0.06 && (y - by).abs() < 0.09) {
      drag = true;
      fx = bx;
      fy = by;
      ox = bx - x;
      oy = by - y;
      return true;
    }
    if (math.sqrt((x + 0.175) * (x + 0.175) + (y - 0.355) * (y - 0.355)) <
        0.07) {
      bv += x < -0.175 ? 1.6 : -1.6;
      _lightImpact();
      return true;
    }
    return false;
  }

  void _extras(double dt) {
    bv += (-30 * math.sin(bulb) - bv * 0.35) * dt;
    bulb += bv * dt;
    crumb = math.max(0.0, crumb - dt * 0.3);

    final tx = drag ? fx : rx;
    final ty = drag ? fy : ry;
    final k = drag ? 260.0 : 90.0;
    final damp = drag ? 26.0 : 15.0;
    vx += ((tx - bx) * k - vx * damp) * dt;
    vy += ((ty - by) * k - vy * damp) * dt;
    final wasBottom = by - 0.066 + cut;
    bx += vx * dt;
    by += vy * dt;
    var bottom = by - 0.066 + cut;
    if (!inGlass && wasBottom >= 0.015 && bottom < 0.015 && bx.abs() < 0.085) {
      inGlass = true;
      _selectionClick();
    }
    if (inGlass) {
      if (bottom > 0.02) {
        inGlass = false;
      } else {
        bx = bx.clamp(-0.05, 0.05).toDouble();
        if (bottom < -0.232) {
          by += -0.232 - bottom;
          vy = 0;
          bottom = -0.232;
        }
      }
    }
    final target =
        drag ? (-vx * 0.5).clamp(-0.45, 0.45).toDouble() : (inGlass ? 0.0 : 0.35);
    ang += (target - ang) * math.min(1.0, dt * 9);

    final surface = -0.235 + level * 0.22;
    final depth = inGlass && level > 0 ? surface - bottom : 0.0;
    if (depth > 0) {
      soak = math.max(soak, math.min(0.132 - cut, depth + cut));
      soggy = math.min(1.0, soggy + dt * 0.3);
      sv += vy * dt * 4;
    }
    droop = soggy * soggy * (vx > 0 ? -1 : 1);
    if (soggy >= 1) {
      // The soaked biscuit breaks.
      cut = math.max(soak, 0.03);
      soak = cut + 0.004;
      soggy = 0;
      crumb = 1;
      foam = 1;
      sv += 1.6;
      _heavyImpact();
    }
    final home = (bx - rx).abs() < 0.004 && (by - ry).abs() < 0.004;
    if (!drag && home && (cut > 0 || soak > 0)) {
      rest += dt;
      if (rest > 1.2) {
        cut = 0;
        soak = 0;
        soggy = 0;
        rest = 0;
      }
    } else {
      rest = 0;
    }
  }

  void push(double dx) {
    if (level > 0) sv += dx * 5;
  }

  void step(double dt) {
    t += dt;
    tv += ((hold ? 1 : 0) - tilt) * 55 * dt - tv * 11 * dt;
    tilt += tv * dt;
    if (hold && tilt > 0.85 && level < 1) {
      if (tail > 0) {
        head = 0;
        tail = 0;
        fall = 0;
        stop = 0;
      }
      fall += dt;
      head = math.min(1.0, 16 * fall * fall);
    } else if (head > 0) {
      stop += dt;
      tail = math.min(1.0, 16 * stop * stop);
      if (head < 1) {
        fall += dt;
        head = math.min(1.0, 16 * fall * fall);
      }
      if (tail >= 1) {
        head = 0;
        tail = 0;
        fall = 0;
        stop = 0;
      }
    }
    if (head >= 1 && tail < 1) {
      final before = level;
      level = math.min(1.0, level + dt * 0.24);
      foam = math.min(1.0, foam + dt * 1.5);
      sv += math.sin(t * 23) * 1.1 * dt;
      buzz += dt;
      if (buzz > 0.11) {
        buzz = 0;
        _selectionClick();
      }
      if (before < 1 && level >= 1) _mediumImpact();
    } else {
      foam = math.max(0.0, foam - dt * 0.22);
    }
    if (drink) {
      level = math.max(0.0, level - dt * 0.7);
      if (level == 0) drink = false;
    }
    sv += (-(slosh - lean) * 90 - sv * 2.2) * dt;
    slosh = (slosh + sv * dt).clamp(-0.45, 0.45).toDouble();
    _extras(dt);
    notifyListeners();
  }
}

/// A live shader scene of a night-time cutting-chai stall.
///
/// Hold to tilt the kettle and pour, drag the biscuit into the glass, tap
/// the hanging bulb to swing it, and double-tap to drink. Phone tilt is
/// optional: when the host app provides the native `app/tilt` channel the
/// chai surface leans with the device; without it the scene still runs.
class SpringChaiLiveWidget extends StatefulWidget {
  /// Creates the cutting-chai live scene.
  const SpringChaiLiveWidget({
    super.key,
    this.height = 560,
    this.borderRadius = 24,
    this.enableTilt = true,
    this.enableHaptics = true,
    this.showCaption = true,
  });

  /// Height of the scene in logical pixels.
  final double height;

  /// Corner radius used to clip the scene.
  final double borderRadius;

  /// Whether to listen to the optional native `app/tilt` channel.
  final bool enableTilt;

  /// Whether scene interactions may trigger haptic feedback.
  final bool enableHaptics;

  /// Whether to show the title and interaction caption.
  final bool showCaption;

  @override
  State<SpringChaiLiveWidget> createState() => _SpringChaiLiveWidgetState();
}

class _SpringChaiLiveWidgetState extends State<SpringChaiLiveWidget>
    with SingleTickerProviderStateMixin {
  late final _ChaiSimulation _simulation;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _hasLast = false;
  bool _visible = false;
  bool _reducedMotion = false;
  bool _primed = false;
  final SpringLiveRenderGovernor _governor = SpringLiveRenderGovernor();
  ui.FragmentShader? _shader;
  Object? _error;
  StreamSubscription<dynamic>? _tiltSubscription;

  @override
  void initState() {
    super.initState();
    _simulation = _ChaiSimulation(enableHaptics: widget.enableHaptics);
    _ticker = createTicker((elapsed) {
      if (!_hasLast) {
        _hasLast = true;
        _last = elapsed;
        return;
      }
      final dt = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      _governor.observeFrame(dt);
      _simulation.step(math.min(dt, 0.033));
      _syncCaption();
    });
    _loadShader();
    _tiltSubscription = springLiveTiltSubscription(
      enabled: widget.enableTilt,
      onTilt: (x, y) {
        _simulation.lean =
            (-x / math.max(y.abs(), 3.0)).clamp(-0.45, 0.45).toDouble();
      },
    );
  }

  void _syncCaption() {}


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
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced && !_primed) {
      _primed = true;
      // Settle on a representative still frame instead of animating.
      for (var i = 0; i < 40; i++) {
        _simulation.step(0.033);
      }
      _syncCaption();
    }
    _reducedMotion = reduced;
    _syncTicker();
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        springLiveShaderAsset('chai.frag'),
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
    _tiltSubscription?.cancel();
    _ticker.dispose();
    _simulation.dispose();
    _shader?.dispose();
    super.dispose();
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
          'Cutting chai live scene. Hold to pour, dip the biscuit, '
          'double tap to drink.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, widget.height);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onDoubleTap: () => _simulation.drink = true,
            child: Listener(
              onPointerDown: (event) {
                final x = (event.localPosition.dx - size.width / 2) / size.height;
                final y =
                    -(event.localPosition.dy - size.height / 2) / size.height;
                if (!_simulation.grab(x, y)) {
                  _simulation.hold = true;
                }
              },
              onPointerUp: (_) {
                _simulation.hold = false;
                _simulation.drag = false;
              },
              onPointerCancel: (_) {
                _simulation.hold = false;
                _simulation.drag = false;
              },
              onPointerMove: (event) {
                if (_simulation.drag) {
                  _simulation.fx =
                      (event.localPosition.dx - size.width / 2) / size.height +
                          _simulation.ox;
                  _simulation.fy =
                      -(event.localPosition.dy - size.height / 2) / size.height +
                          _simulation.oy;
                } else if (_simulation.hold) {
                  _simulation.push(event.delta.dx / size.width);
                }
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_shader != null)
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: _ChaiPainter(
                          _shader!,
                          _simulation,
                          _governor,
                          devicePixelRatio,
                        ),
                      ),
                    )
                  else
                    SpringLiveSceneFallback(
                      title: 'Cutting Chai',
                      icon: Icons.local_cafe_rounded,
                      colors: const [Color(0xFF2A160B), Color(0xFF090605)],
                      unavailable: _error != null,
                    ),
                  if (widget.showCaption)
                    const Align(
                      alignment: Alignment(0, 0.86),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Cutting Chai',
                            style: TextStyle(
                              fontFamily: 'serif',
                              fontSize: 32,
                              color: Color(0xFFF6E3C4),
                              letterSpacing: 1,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'HOLD TO POUR · DIP THE BISCUIT',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFFD9A066),
                              letterSpacing: 4,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}

class _ChaiPainter extends CustomPainter {
  _ChaiPainter(
    this.shader,
    this.simulation,
    this.governor,
    this.devicePixelRatio,
  ) : super(repaint: simulation);

  final ui.FragmentShader shader;
  final _ChaiSimulation simulation;
  final SpringLiveRenderGovernor governor;
  final double devicePixelRatio;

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
      sim.tilt,
      sim.level,
      sim.head,
      sim.tail,
      sim.slosh,
      sim.foam,
      sim.bx,
      sim.by,
      sim.ang,
      sim.soak,
      sim.cut,
      sim.droop,
      sim.bulb,
      sim.inGlass ? 1.0 : 0.0,
        sim.crumb,
      ],
    );
  }

  @override
  bool shouldRepaint(_ChaiPainter oldDelegate) =>
      oldDelegate.shader != shader;
}
