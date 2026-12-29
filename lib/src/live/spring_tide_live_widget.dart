import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'live_scene_shell.dart';

const double _horizon = 0.07;

/// Moon, tide, boat, wake and ripple physics for the tide scene. The
/// simulation is intentionally unchanged from the supplied live-widget
/// source; only names, comments and haptic gating were adapted for package
/// use.
class _TideSimulation extends ChangeNotifier {
  _TideSimulation({required this.enableHaptics});

  final bool enableHaptics;

  double t = 0;
  double tide = 0.6;
  double lean = 0;
  double leanVelocity = 0;
  double leanTarget = 0;
  double moonX = 0.09;
  double moonY = 0.27;
  double targetMoonX = 0.09;
  double targetMoonY = 0.27;
  double lastDrop = -1;
  bool moonDrag = false;
  bool rising = true;
  double boatX = 0.07;
  int nextRipple = 0;
  int notch = 0;
  final List<double> ripples = List<double>.filled(24, -100);

  double get metres => 0.4 + tide * 2.1;

  void _lightImpact() {
    if (enableHaptics) HapticFeedback.lightImpact();
  }

  void _selectionClick() {
    if (enableHaptics) HapticFeedback.selectionClick();
  }

  /// Adds a ripple from a screen point in height units, with y pointing up.
  void drop(double x, double y) {
    final dx = x;
    final dy = y - _horizon;
    if (dy > -0.02 || t - lastDrop < 0.09) return;
    lastDrop = t;
    ripples[nextRipple * 3] = dx / -dy;
    ripples[nextRipple * 3 + 1] = 1 / -dy;
    ripples[nextRipple * 3 + 2] = t;
    nextRipple = (nextRipple + 1) % 8;
    _lightImpact();
  }

  void step(double dt) {
    t += dt;
    // The boat sails left and re-enters from the right.
    boatX -= dt * (0.026 + 0.006 * math.sin(t * 0.7));
    if (boatX < -0.45) boatX = 0.45;
    moonX += (targetMoonX - moonX) * math.min(1.0, dt * 8);
    moonY += (targetMoonY - moonY) * math.min(1.0, dt * 8);
    final target = ((moonY - 0.13) / 0.28).clamp(0.0, 1.0).toDouble();
    final change = (target - tide) * math.min(1.0, dt * 0.9);
    tide += change;
    if (change.abs() > 0.0002) rising = change > 0;
    final nextNotch = (metres * 10).round();
    if (nextNotch != notch) {
      if (moonDrag) _selectionClick();
      notch = nextNotch;
    }
    leanVelocity += ((leanTarget - lean) * 45 - leanVelocity * 7) * dt;
    lean += leanVelocity * dt;
    notifyListeners();
  }
}

/// A live shader scene of a moonlit sea with a lantern boat.
///
/// Touch the water to raise ripples and drag the moon to change the tide.
/// Phone tilt is optional: when the host app provides the native
/// `app/tilt` channel the sea stays level as the device leans; without it
/// the scene still runs.
class SpringTideLiveWidget extends StatefulWidget {
  /// Creates the tide live scene.
  const SpringTideLiveWidget({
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

  /// Whether to show the tide readout and interaction caption.
  final bool showCaption;

  @override
  State<SpringTideLiveWidget> createState() => _SpringTideLiveWidgetState();
}

class _SpringTideLiveWidgetState extends State<SpringTideLiveWidget>
    with SingleTickerProviderStateMixin {
  late final _TideSimulation _simulation;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _hasLast = false;
  bool _visible = false;
  bool _reducedMotion = false;
  bool _primed = false;
  final SpringLiveRenderGovernor _governor = SpringLiveRenderGovernor();
  ui.FragmentShader? _shader;
  final ValueNotifier<String> _readout =
      ValueNotifier<String>('1.7 m|TIDE RISING');
  Object? _error;
  StreamSubscription<dynamic>? _tiltSubscription;

  @override
  void initState() {
    super.initState();
    _simulation = _TideSimulation(enableHaptics: widget.enableHaptics);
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
        _simulation.leanTarget =
            math.atan2(x, math.max(y.abs(), 3.0)).clamp(-0.35, 0.35).toDouble();
      },
    );
  }

  void _syncCaption() {
    final next =
        '${_simulation.metres.toStringAsFixed(1)} m|'
        '${_simulation.rising ? 'TIDE RISING' : 'TIDE FALLING'}';
    if (_readout.value != next) _readout.value = next;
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
        springLiveShaderAsset('tide.frag'),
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
    _readout.dispose();
    _ticker.dispose();
    _simulation.dispose();
    _shader?.dispose();
    super.dispose();
  }

  Offset _localPoint(Offset position, Size size) {
    return Offset(
      (position.dx - size.width / 2) / size.height,
      -(position.dy - size.height / 2) / size.height,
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
          'Tide live scene. Touch the water for ripples and drag the moon '
          'to change the tide.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, widget.height);
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              final point = _localPoint(event.localPosition, size);
              if ((point - Offset(_simulation.moonX, _simulation.moonY))
                      .distance <
                  0.08) {
                _simulation.moonDrag = true;
              } else {
                _simulation.drop(point.dx, point.dy);
              }
            },
            onPointerMove: (event) {
              final point = _localPoint(event.localPosition, size);
              if (_simulation.moonDrag) {
                _simulation.targetMoonX =
                    point.dx.clamp(-0.2, 0.2).toDouble();
                _simulation.targetMoonY =
                    point.dy.clamp(0.13, 0.41).toDouble();
              } else {
                _simulation.drop(point.dx, point.dy);
              }
            },
            onPointerUp: (_) => _simulation.moonDrag = false,
            onPointerCancel: (_) => _simulation.moonDrag = false,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_shader != null)
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _TidePainter(
                        _shader!,
                        _simulation,
                        _governor,
                        devicePixelRatio,
                      ),
                    ),
                  )
                else
                  SpringLiveSceneFallback(
                    title: 'Tide',
                    icon: Icons.sailing_rounded,
                    colors: const [Color(0xFF143A72), Color(0xFF020711)],
                    unavailable: _error != null,
                  ),
                if (widget.showCaption)
                  Align(
                    alignment: const Alignment(0, 0.86),
                    child: ValueListenableBuilder<String>(
                      valueListenable: _readout,
                      builder: (context, readout, child) {
                        final parts = readout.split('|');
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              parts[0],
                              style: const TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w300,
                                color: Colors.white,
                                shadows: [Shadow(blurRadius: 14)],
                                fontFeatures: [ui.FontFeature.tabularFigures()],
                              ),
                            ),
                            Text(
                              parts[1],
                              style: const TextStyle(
                                fontSize: 11,
                                letterSpacing: 4,
                                color: Color(0xFF8FC4FF),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Touch the water · drag the moon',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white54,
                              ),
                            ),
                          ],
                        );
                      },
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

class _TidePainter extends CustomPainter {
  _TidePainter(
    this.shader,
    this.simulation,
    this.governor,
    this.devicePixelRatio,
  ) : super(repaint: simulation);

  final ui.FragmentShader shader;
  final _TideSimulation simulation;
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
      sim.tide,
      sim.lean,
      sim.moonX,
      sim.moonY,
      ...sim.ripples,
        sim.boatX,
      ],
    );
  }

  @override
  bool shouldRepaint(_TidePainter oldDelegate) =>
      oldDelegate.shader != shader;
}
