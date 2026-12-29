import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'live_scene_shell.dart';

// Matches the focal factor used by shaders/lotus.frag.
const double _focal = 1.17;

/// Bloom, camera, ripple and adaptive-resolution physics for the lotus
/// scene. The simulation is intentionally unchanged from the supplied
/// live-widget source; only names, comments and haptic gating were adapted
/// for package use.
class _LotusSimulation extends ChangeNotifier {
  _LotusSimulation({required this.enableHaptics});

  final bool enableHaptics;

  double t = 0;
  double bloom = 0;
  double bloomVelocity = 0;
  double yaw = 0;
  double yawVelocity = 0;
  double pitch = 0.56;
  bool open = true;
  bool down = false;
  bool _full = false;

  // Render resolution; it drops on slower phones.
  double scale = 1.25;
  int _nextRipple = 0;
  int _slowFrames = 0;
  double _moved = 0;
  double _lastTap = -1;
  final List<double> ripples = List<double>.filled(18, -100);

  String get mood =>
      open ? (bloom > 0.96 ? 'IN FULL BLOOM' : 'BLOOMING') : 'RESTING';

  void _lightImpact() {
    if (enableHaptics) HapticFeedback.lightImpact();
  }

  void _mediumImpact() {
    if (enableHaptics) HapticFeedback.mediumImpact();
  }

  void step(double rawDt) {
    final dt = math.min(rawDt, 0.033);
    t += dt;
    final goal = open && t > 0.8 ? 1.0 : 0.0;
    bloomVelocity += ((goal - bloom) * 2.2 - bloomVelocity * 2.7) * dt;
    bloom += bloomVelocity * dt;
    if (!down) {
      yaw += (yawVelocity + 0.07) * dt;
      yawVelocity *= math.exp(-dt * 2.5);
    }
    if (bloom > 0.96 && !_full) {
      _full = true;
      _mediumImpact();
    } else if (bloom < 0.5) {
      _full = false;
    }
    _slowFrames = rawDt > 0.028 ? _slowFrames + 1 : math.max(0, _slowFrames - 1);
    if (_slowFrames > 20 && scale > 0.6) {
      scale *= 0.82;
      _slowFrames = 0;
    }
    notifyListeners();
  }

  void press() {
    down = true;
    _moved = 0;
    yawVelocity = 0;
  }

  /// Drags by fractions of the scene width and height.
  void drag(double dx, double dy) {
    _moved += dx.abs() + dy.abs();
    yaw -= dx * 4;
    yawVelocity = -dx * 120;
    pitch = (pitch + dy * 2).clamp(0.26, 1.05).toDouble();
  }

  /// Releases at a point measured from the centre in height units, y up.
  void release(double x, double y) {
    down = false;
    if (_moved >= 0.02) return;
    if (t - _lastTap < 0.3) {
      open = !open;
      _mediumImpact();
    } else {
      _drop(x, y);
    }
    _lastTap = t;
  }

  void _drop(double x, double y) {
    final cosPitch = math.cos(pitch);
    final sinPitch = math.sin(pitch);
    final cosYaw = math.cos(yaw);
    final sinYaw = math.sin(yaw);
    final origin = <double>[
      4.1 * sinYaw * cosPitch,
      0.38 + 4.1 * sinPitch,
      4.1 * cosYaw * cosPitch,
    ];
    final forward = <double>[
      -sinYaw * cosPitch,
      -sinPitch,
      -cosYaw * cosPitch,
    ];
    final right = <double>[cosYaw, 0.0, -sinYaw];
    final up = <double>[
      -sinYaw * sinPitch,
      cosPitch,
      -cosYaw * sinPitch,
    ];
    final direction = <double>[
      for (var i = 0; i < 3; i++)
        forward[i] * _focal + right[i] * x + up[i] * y,
    ];
    if (direction[1] >= 0) return;
    final distance = -origin[1] / direction[1];
    ripples[_nextRipple * 3] = origin[0] + direction[0] * distance;
    ripples[_nextRipple * 3 + 1] = origin[2] + direction[2] * distance;
    ripples[_nextRipple * 3 + 2] = t;
    _nextRipple = (_nextRipple + 1) % 6;
    _lightImpact();
  }
}

/// A live shader scene of a 3D lotus blooming on dark water.
///
/// Drag to turn the flower, tap the water for ripples, and double-tap to
/// open or rest the bloom. The scene adapts its render resolution on
/// slower phones.
class SpringLotusLiveWidget extends StatefulWidget {
  /// Creates the lotus live scene.
  const SpringLotusLiveWidget({
    super.key,
    this.height = 560,
    this.borderRadius = 24,
    this.enableHaptics = true,
    this.showCaption = true,
  });

  /// Height of the scene in logical pixels.
  final double height;

  /// Corner radius used to clip the scene.
  final double borderRadius;

  /// Whether scene interactions may trigger haptic feedback.
  final bool enableHaptics;

  /// Whether to show the title, bloom state and interaction caption.
  final bool showCaption;

  @override
  State<SpringLotusLiveWidget> createState() => _SpringLotusLiveWidgetState();
}

class _SpringLotusLiveWidgetState extends State<SpringLotusLiveWidget>
    with SingleTickerProviderStateMixin {
  late final _LotusSimulation _simulation;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  ui.FragmentShader? _shader;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _simulation = _LotusSimulation(enableHaptics: widget.enableHaptics);
    _ticker = createTicker((elapsed) {
      _simulation.step((elapsed - _last).inMicroseconds / 1e6);
      _last = elapsed;
    })
      ..start();
    _loadShader();
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        springLiveShaderAsset('lotus.frag'),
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
    _ticker.dispose();
    _simulation.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    const glow = <Shadow>[Shadow(blurRadius: 14)];
    return SpringLiveSceneShell(
      height: widget.height,
      borderRadius: widget.borderRadius,
      semanticLabel:
          'Lotus live scene. Drag to turn the flower, tap the water for '
          'ripples, double tap to open or rest the bloom.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, widget.height);
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => _simulation.press(),
            onPointerMove: (event) => _simulation.drag(
              event.delta.dx / size.width,
              event.delta.dy / size.height,
            ),
            onPointerUp: (event) => _simulation.release(
              (event.localPosition.dx - size.width / 2) / size.height,
              -(event.localPosition.dy - size.height / 2) / size.height,
            ),
            onPointerCancel: (_) => _simulation.down = false,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_shader != null)
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _LotusPainter(
                        _shader!,
                        _simulation,
                        devicePixelRatio,
                      ),
                    ),
                  )
                else
                  SpringLiveSceneFallback(
                    title: 'Lotus',
                    icon: Icons.local_florist_rounded,
                    colors: const [Color(0xFF3A1024), Color(0xFF050207)],
                    unavailable: _error != null,
                  ),
                if (widget.showCaption)
                  IgnorePointer(
                    child: SafeArea(
                      child: Column(
                        children: [
                          const SizedBox(height: 34),
                          const Text(
                            'LOTUS',
                            style: TextStyle(
                              fontFamily: 'serif',
                              fontSize: 40,
                              letterSpacing: 6,
                              color: Colors.white,
                              shadows: glow,
                            ),
                          ),
                          AnimatedBuilder(
                            animation: _simulation,
                            builder: (context, child) {
                              return Text(
                                _simulation.mood,
                                style: const TextStyle(
                                  fontSize: 11,
                                  letterSpacing: 5,
                                  color: Color(0xFFF5B8C8),
                                  shadows: glow,
                                ),
                              );
                            },
                          ),
                          const Spacer(),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(30),
                            child: BackdropFilter(
                              filter: ui.ImageFilter.blur(
                                sigmaX: 14,
                                sigmaY: 14,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.18),
                                  ),
                                ),
                                child: const Text(
                                  'Drag · tap water · double tap',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 36),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The 3D scene is heavy, so it renders to a smaller image first and is
/// then drawn across the full scene.
class _LotusPainter extends CustomPainter {
  _LotusPainter(this.shader, this.simulation, this.devicePixelRatio)
      : super(repaint: simulation);

  final ui.FragmentShader shader;
  final _LotusSimulation simulation;
  final double devicePixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(simulation.scale, devicePixelRatio);
    final width = (size.width * scale).round();
    final height = (size.height * scale).round();
    final values = <double>[
      width.toDouble(),
      height.toDouble(),
      simulation.t,
      simulation.bloom,
      simulation.yaw,
      simulation.pitch,
      ...simulation.ripples,
    ];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(i, values[i]);
    }
    final recorder = ui.PictureRecorder();
    final full = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
    Canvas(recorder).drawRect(full, Paint()..shader = shader);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    canvas.drawImageRect(
      image,
      full,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
    image.dispose();
    picture.dispose();
  }

  @override
  bool shouldRepaint(_LotusPainter oldDelegate) =>
      oldDelegate.shader != shader;
}
