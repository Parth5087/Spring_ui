import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// Kitli, dhaar ane cha nu physics
class ChaiSim extends ChangeNotifier {
  double t = 0, tilt = 0, tv = 0, level = 0, head = 0, tail = 0;
  double fall = 0, stop = 0, slosh = 0, sv = 0, foam = 0, buzz = 0;
  bool hold = false, drink = false;

  // biscuit, bulb, phone tilt
  static const rx = -.165, ry = -.27;
  double bx = rx, by = ry, vx = 0, vy = 0, ang = .35;
  double soak = 0, soggy = 0, cut = 0, droop = 0, rest = 0, crumb = 0;
  double fx = 0, fy = 0, ox = 0, oy = 0, bulb = .04, bv = 0, lean = 0;
  bool inGlass = false, drag = false;

  /// true = biscuit ke bulb par touch thayo
  bool grab(double x, double y) {
    if ((x - bx).abs() < .06 && (y - by).abs() < .09) {
      drag = true;
      fx = bx;
      fy = by;
      ox = bx - x;
      oy = by - y;
      return true;
    }
    if (math.sqrt((x + .175) * (x + .175) + (y - .355) * (y - .355)) < .07) {
      bv += x < -.175 ? 1.6 : -1.6;
      HapticFeedback.lightImpact();
      return true;
    }
    return false;
  }

  void _extras(double dt) {
    bv += (-30 * math.sin(bulb) - bv * .35) * dt;
    bulb += bv * dt;
    crumb = math.max(0.0, crumb - dt * .3);

    final tx = drag ? fx : rx, ty = drag ? fy : ry;
    final k = drag ? 260.0 : 90.0, damp = drag ? 26.0 : 15.0;
    vx += ((tx - bx) * k - vx * damp) * dt;
    vy += ((ty - by) * k - vy * damp) * dt;
    final wasBottom = by - .066 + cut;
    bx += vx * dt;
    by += vy * dt;
    var bottom = by - .066 + cut;
    if (!inGlass && wasBottom >= .015 && bottom < .015 && bx.abs() < .085) {
      inGlass = true;
      HapticFeedback.selectionClick();
    }
    if (inGlass) {
      if (bottom > .02) {
        inGlass = false;
      } else {
        bx = bx.clamp(-.05, .05);
        if (bottom < -.232) {
          by += -.232 - bottom;
          vy = 0;
          bottom = -.232;
        }
      }
    }
    final target =
        drag ? (-vx * .5).clamp(-.45, .45) : (inGlass ? 0.0 : .35);
    ang += (target - ang) * math.min(1.0, dt * 9);

    final surface = -.235 + level * .22;
    final depth = inGlass && level > 0 ? surface - bottom : 0.0;
    if (depth > 0) {
      soak = math.max(soak, math.min(.132 - cut, depth + cut));
      soggy = math.min(1.0, soggy + dt * .3);
      sv += vy * dt * 4;
    }
    droop = soggy * soggy * (vx > 0 ? -1 : 1);
    if (soggy >= 1) {
      // tootyu!
      cut = math.max(soak, .03);
      soak = cut + .004;
      soggy = 0;
      crumb = 1;
      foam = 1;
      sv += 1.6;
      HapticFeedback.heavyImpact();
    }
    final home = (bx - rx).abs() < .004 && (by - ry).abs() < .004;
    if (!drag && home && (cut > 0 || soak > 0)) {
      rest += dt;
      if (rest > 1.2) cut = soak = soggy = rest = 0;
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
    if (hold && tilt > .85 && level < 1) {
      if (tail > 0) head = tail = fall = stop = 0;
      fall += dt;
      head = math.min(1.0, 16 * fall * fall);
    } else if (head > 0) {
      stop += dt;
      tail = math.min(1.0, 16 * stop * stop);
      if (head < 1) {
        fall += dt;
        head = math.min(1.0, 16 * fall * fall);
      }
      if (tail >= 1) head = tail = fall = stop = 0;
    }
    if (head >= 1 && tail < 1) {
      final before = level;
      level = math.min(1.0, level + dt * .24);
      foam = math.min(1.0, foam + dt * 1.5);
      sv += math.sin(t * 23) * 1.1 * dt;
      buzz += dt;
      if (buzz > .11) {
        buzz = 0;
        HapticFeedback.selectionClick();
      }
      if (before < 1 && level >= 1) HapticFeedback.mediumImpact();
    } else {
      foam = math.max(0.0, foam - dt * .22);
    }
    if (drink) {
      level = math.max(0.0, level - dt * .7);
      if (level == 0) drink = false;
    }
    sv += (-(slosh - lean) * 90 - sv * 2.2) * dt;
    slosh = (slosh + sv * dt).clamp(-.45, .45);
    _extras(dt);
    notifyListeners();
  }
}

class ChaiTapri extends StatefulWidget {
  const ChaiTapri({super.key});
  @override
  State<ChaiTapri> createState() => _ChaiTapriState();
}

class _ChaiTapriState extends State<ChaiTapri>
    with SingleTickerProviderStateMixin {
  final sim = ChaiSim();
  Duration last = Duration.zero;
  late final Ticker ticker;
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
    accel = const EventChannel('app/tilt').receiveBroadcastStream().listen(
      (v) {
        final a = v as List;
        final x = a[0] as double, y = a[1] as double;
        sim.lean = (-x / math.max(y.abs(), 3.0)).clamp(-.45, .45);
      },
      onError: (_) {},
    );
  }

  Future<void> load() async {
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/chai.frag');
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

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: () => sim.drink = true,
          child: Listener(
            onPointerDown: (e) {
              final s = MediaQuery.of(context).size;
              final x = (e.localPosition.dx - s.width / 2) / s.height;
              final y = -(e.localPosition.dy - s.height / 2) / s.height;
              if (!sim.grab(x, y)) sim.hold = true;
            },
            onPointerUp: (_) => sim.hold = sim.drag = false,
            onPointerCancel: (_) => sim.hold = sim.drag = false,
            onPointerMove: (e) {
              final s = MediaQuery.of(context).size;
              if (sim.drag) {
                sim.fx = (e.localPosition.dx - s.width / 2) / s.height + sim.ox;
                sim.fy =
                    -(e.localPosition.dy - s.height / 2) / s.height + sim.oy;
              } else if (sim.hold) {
                sim.push(e.delta.dx / s.width);
              }
            },
            child: Stack(fit: StackFit.expand, children: [
          if (shader != null)
            RepaintBoundary(
              child: CustomPaint(painter: ChaiPainter(shader!, sim)),
            ),
          if (error != null)
            Center(
              child: Text('$error',
                  style: const TextStyle(color: Colors.redAccent)),
            ),
          const Align(
            alignment: Alignment(0, .86),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Cutting Chai',
                  style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 32,
                      color: Color(0xFFF6E3C4),
                      letterSpacing: 1)),
              SizedBox(height: 4),
              Text('HOLD TO POUR · DIP THE BISCUIT',
                  style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFFD9A066),
                      letterSpacing: 4,
                      fontWeight: FontWeight.w500)),
            ]),
          ),
            ]),
          ),
        ),
      );
}

class ChaiPainter extends CustomPainter {
  ChaiPainter(this.shader, this.sim) : super(repaint: sim);
  final ui.FragmentShader shader;
  final ChaiSim sim;

  @override
  void paint(Canvas canvas, Size size) {
    final values = [
      size.width, size.height, sim.t, sim.tilt, sim.level,
      sim.head, sim.tail, sim.slosh, sim.foam, sim.bx, sim.by, sim.ang,
      sim.soak, sim.cut, sim.droop, sim.bulb, sim.inGlass ? 1.0 : 0.0,
      sim.crumb,
    ];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(i, values[i]);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(ChaiPainter old) => old.shader != shader;
}
