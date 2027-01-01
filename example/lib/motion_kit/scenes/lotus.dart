import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

const _focal = 1.17; // shaders/lotus.frag na fw * 1.17 jevu j

class LotusSim extends ChangeNotifier {
  double t = 0, bloom = 0, bv = 0, yaw = 0, yv = 0, pitch = .56;
  bool open = true, down = false, _full = false;
  double scale = 1.25; // render resolution (dheema phone par ghate)
  int _next = 0, _slow = 0;
  double _moved = 0, _lastTap = -1;
  final ripples = List<double>.filled(18, -100);

  String get mood => open ? (bloom > .96 ? 'IN FULL BLOOM' : 'BLOOMING') : 'RESTING';

  void step(double raw) {
    final dt = math.min(raw, .033);
    t += dt;
    final goal = open && t > .8 ? 1.0 : 0.0;
    bv += ((goal - bloom) * 2.2 - bv * 2.7) * dt;
    bloom += bv * dt;
    if (!down) {
      yaw += (yv + .07) * dt;
      yv *= math.exp(-dt * 2.5);
    }
    if (bloom > .96 && !_full) {
      _full = true;
      HapticFeedback.mediumImpact();
    } else if (bloom < .5) {
      _full = false;
    }
    _slow = raw > .028 ? _slow + 1 : math.max(0, _slow - 1);
    if (_slow > 20 && scale > .6) {
      scale *= .82;
      _slow = 0;
    }
    notifyListeners();
  }

  void press() {
    down = true;
    _moved = 0;
    yv = 0;
  }

  /// dx, dy = screen na hissa tarike (0..1)
  void drag(double dx, double dy) {
    _moved += dx.abs() + dy.abs();
    yaw -= dx * 4;
    yv = -dx * 120;
    pitch = (pitch + dy * 2).clamp(.26, 1.05);
  }

  /// x, y = screen center thi, height units, y upar
  void release(double x, double y) {
    down = false;
    if (_moved >= .02) return;
    if (t - _lastTap < .3) {
      open = !open;
      HapticFeedback.mediumImpact();
    } else {
      _drop(x, y);
    }
    _lastTap = t;
  }

  void _drop(double x, double y) {
    final cp = math.cos(pitch), sp = math.sin(pitch);
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final o = [4.1 * sy * cp, .38 + 4.1 * sp, 4.1 * cy * cp];
    final f = [-sy * cp, -sp, -cy * cp];
    final rt = [cy, 0.0, -sy];
    final up = [-sy * sp, cp, -cy * sp];
    final d = [for (var i = 0; i < 3; i++) f[i] * _focal + rt[i] * x + up[i] * y];
    if (d[1] >= 0) return;
    final k = -o[1] / d[1];
    ripples[_next * 3] = o[0] + d[0] * k;
    ripples[_next * 3 + 1] = o[2] + d[2] * k;
    ripples[_next * 3 + 2] = t;
    _next = (_next + 1) % 6;
    HapticFeedback.lightImpact();
  }
}

class LotusScreen extends StatefulWidget {
  const LotusScreen({super.key});
  @override
  State<LotusScreen> createState() => _LotusState();
}

class _LotusState extends State<LotusScreen>
    with SingleTickerProviderStateMixin {
  final sim = LotusSim();
  late final Ticker ticker;
  Duration last = Duration.zero;
  ui.FragmentShader? shader;
  Object? error;

  @override
  void initState() {
    super.initState();
    ticker = createTicker((e) {
      sim.step((e - last).inMicroseconds / 1e6);
      last = e;
    })..start();
    load();
  }

  Future<void> load() async {
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/lotus.frag');
      if (mounted) setState(() => shader = program.fragmentShader());
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  @override
  void dispose() {
    ticker.dispose();
    sim.dispose();
    shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final dpr = MediaQuery.of(context).devicePixelRatio;
    const glow = [Shadow(blurRadius: 14)];
    return Scaffold(
      backgroundColor: Colors.black,
      body: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => sim.press(),
        onPointerMove: (e) =>
            sim.drag(e.delta.dx / size.width, e.delta.dy / size.height),
        onPointerUp: (e) => sim.release(
            (e.localPosition.dx - size.width / 2) / size.height,
            -(e.localPosition.dy - size.height / 2) / size.height),
        onPointerCancel: (_) => sim.down = false,
        child: Stack(fit: StackFit.expand, children: [
          if (shader != null)
            RepaintBoundary(
                child: CustomPaint(painter: LotusPainter(shader!, sim, dpr))),
          if (error != null)
            Center(
                child: Text('$error',
                    style: const TextStyle(color: Colors.redAccent))),
          IgnorePointer(
            child: SafeArea(
              child: Column(children: [
                const SizedBox(height: 34),
                const Text('KAMAL',
                    style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 40,
                        letterSpacing: 6,
                        color: Colors.white,
                        shadows: glow)),
                AnimatedBuilder(
                  animation: sim,
                  builder: (_, __) => Text(sim.mood,
                      style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 5,
                          color: Color(0xFFF5B8C8),
                          shadows: glow)),
                ),
                const Spacer(),
                ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.08),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white.withOpacity(.18)),
                      ),
                      child: const Text(
                          'Drag · tap water · double tap',
                          style: TextStyle(fontSize: 12, color: Colors.white)),
                    ),
                  ),
                ),
                const SizedBox(height: 36),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// 3D scene bhaare che, etle nani image ma render kari ne mota screen par dore
class LotusPainter extends CustomPainter {
  LotusPainter(this.shader, this.sim, this.dpr) : super(repaint: sim);
  final ui.FragmentShader shader;
  final LotusSim sim;
  final double dpr;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(sim.scale, dpr);
    final w = (size.width * s).round(), h = (size.height * s).round();
    final values = <double>[
      w.toDouble(), h.toDouble(), sim.t, sim.bloom, sim.yaw, sim.pitch,
      ...sim.ripples,
    ];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(i, values[i]);
    }
    final recorder = ui.PictureRecorder();
    final full = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    Canvas(recorder).drawRect(full, Paint()..shader = shader);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    canvas.drawImageRect(image, full, Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium);
    image.dispose();
    picture.dispose();
  }

  @override
  bool shouldRepaint(LotusPainter old) => old.shader != shader;
}
