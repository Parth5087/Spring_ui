import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

const hz = .07;

class TideSim extends ChangeNotifier {
  double t = 0, tide = .6, lean = 0, leanV = 0, leanTarget = 0;
  double mx = .09, my = .27, tx = .09, ty = .27, lastDrop = -1;
  bool moonDrag = false, rising = true;
  double boatX = .07;
  int next = 0, notch = 0;
  final ripples = List<double>.filled(24, -100);

  double get metres => .4 + tide * 2.1;

  /// screen point (height units, y upar) thi paani par tipu
  void drop(double x, double y) {
    final dx = x, dy = y - hz;
    if (dy > -.02 || t - lastDrop < .09) return;
    lastDrop = t;
    ripples[next * 3] = dx / -dy;
    ripples[next * 3 + 1] = 1 / -dy;
    ripples[next * 3 + 2] = t;
    next = (next + 1) % 8;
    HapticFeedback.lightImpact();
  }

  void step(double dt) {
    t += dt;
    // dabi baju chale; screen bahar jay etle jamni thi pachi aave
    boatX -= dt * (.026 + .006 * math.sin(t * .7));
    if (boatX < -.45) boatX = .45;
    mx += (tx - mx) * math.min(1.0, dt * 8);
    my += (ty - my) * math.min(1.0, dt * 8);
    final target = ((my - .13) / .28).clamp(0.0, 1.0);
    final change = (target - tide) * math.min(1.0, dt * .9);
    tide += change;
    if (change.abs() > .0002) rising = change > 0;
    final n = (metres * 10).round();
    if (n != notch) {
      if (moonDrag) HapticFeedback.selectionClick();
      notch = n;
    }
    leanV += ((leanTarget - lean) * 45 - leanV * 7) * dt;
    lean += leanV * dt;
    notifyListeners();
  }
}

class TideScreen extends StatefulWidget {
  const TideScreen({super.key});
  @override
  State<TideScreen> createState() => _TideState();
}

class _TideState extends State<TideScreen>
    with SingleTickerProviderStateMixin {
  final sim = TideSim();
  late final Ticker ticker;
  Duration last = Duration.zero;
  ui.FragmentShader? shader;
  Object? error;
  StreamSubscription<dynamic>? accel;

  @override
  void initState() {
    super.initState();
    ticker = createTicker((e) {
      final dt = (e - last).inMicroseconds / 1e6;
      last = e;
      sim.step(math.min(dt, .033));
    })..start();
    load();
    // potano native channel: MainActivity.kt / AppDelegate.swift
    accel = const EventChannel('app/tilt').receiveBroadcastStream().listen(
      (v) {
        final a = v as List;
        final x = a[0] as double, y = a[1] as double;
        sim.leanTarget = math.atan2(x, math.max(y.abs(), 3.0)).clamp(-.35, .35);
      },
      onError: (_) {},
    );
  }

  Future<void> load() async {
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/tide.frag');
      if (mounted) setState(() => shader = program.fragmentShader());
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  @override
  void dispose() {
    accel?.cancel();
    ticker.dispose();
    sim.dispose();
    shader?.dispose();
    super.dispose();
  }

  Offset local(Offset o) {
    final s = MediaQuery.of(context).size;
    return Offset((o.dx - s.width / 2) / s.height,
        -(o.dy - s.height / 2) / s.height);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            final p = local(e.localPosition);
            if ((p - Offset(sim.mx, sim.my)).distance < .08) {
              sim.moonDrag = true;
            } else {
              sim.drop(p.dx, p.dy);
            }
          },
          onPointerMove: (e) {
            final p = local(e.localPosition);
            if (sim.moonDrag) {
              sim.tx = p.dx.clamp(-.2, .2);
              sim.ty = p.dy.clamp(.13, .41);
            } else {
              sim.drop(p.dx, p.dy);
            }
          },
          onPointerUp: (_) => sim.moonDrag = false,
          onPointerCancel: (_) => sim.moonDrag = false,
          child: Stack(fit: StackFit.expand, children: [
            if (shader != null)
              RepaintBoundary(
                  child: CustomPaint(painter: TidePainter(shader!, sim))),
            if (error != null)
              Center(
                  child: Text('$error',
                      style: const TextStyle(color: Colors.redAccent))),
            Align(
              alignment: const Alignment(0, .86),
              child: AnimatedBuilder(
                animation: sim,
                builder: (_, __) =>
                    Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${sim.metres.toStringAsFixed(1)} m',
                      style: const TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w300,
                          color: Colors.white,
                          shadows: [Shadow(blurRadius: 14)],
                          fontFeatures: [ui.FontFeature.tabularFigures()])),
                  Text(sim.rising ? 'TIDE RISING' : 'TIDE FALLING',
                      style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 4,
                          color: Color(0xFF8FC4FF))),
                  const SizedBox(height: 12),
                  const Text('Touch the water · drag the moon',
                      style: TextStyle(fontSize: 12, color: Colors.white54)),
                ]),
              ),
            ),
          ]),
        ),
      );
}

class TidePainter extends CustomPainter {
  TidePainter(this.shader, this.sim) : super(repaint: sim);
  final ui.FragmentShader shader;
  final TideSim sim;

  @override
  void paint(Canvas canvas, Size size) {
    final values = [
      size.width, size.height, sim.t, sim.tide, sim.lean, sim.mx, sim.my,
      ...sim.ripples, sim.boatX,
    ];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(i, values[i]);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(TidePainter old) => old.shader != shader;
}
