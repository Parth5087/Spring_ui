// 10 micro animations no common paayo: canvas + spring + touch.
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'motion_button.dart';

class MicroStyle {
  bool dark = false;
  Color accent = const Color(0xFF4F7DF9);
  String? font;

  Color get card => dark ? const Color(0xFF20232C) : const Color(0xFFFFFFFF);
  Color get fill => dark ? const Color(0xFF2E323E) : const Color(0xFFEDF0F6);
  Color get ink => dark ? const Color(0xFFF2F4F8) : const Color(0xFF151821);
  Color get muted => dark ? const Color(0xFF9298A8) : const Color(0xFF747B8C);
}

/// Darek widget potanu logic ane drawing ahiya lakhe che
abstract class MicroSim {
  final MicroStyle style = MicroStyle();
  double time = 0;
  double age = 0; // screen par aavya pachi no samay (entrance mate)
  double tapAge = 9;
  Offset tapAt = Offset.zero;
  VoidCallback? wake;

  void step(double dt);
  bool get busy;
  void paint(Canvas c, Size size);

  void down(Offset p) {}
  void move(Offset p) {}
  void up(Offset p) {}
  void cancel() {}
}

class Spring {
  Spring([this.x = 0]) : to = x;
  double x, to, v = 0;

  void step(double dt, [double k = 320, double d = 24]) {
    v += ((to - x) * k - v * d) * dt;
    x += v * dt;
  }

  bool get still => (to - x).abs() < .002 && v.abs() < .02;

  void jump(double value) {
    x = to = value;
    v = 0;
  }
}

class MicroCanvas extends StatefulWidget {
  const MicroCanvas({
    super.key,
    required this.sim,
    required this.size,
    this.color,
    this.dark,
    this.drag = false,
    this.label,
  });

  final MicroSim sim;
  final Size size;
  final Color? color;
  final bool? dark;
  final bool drag; // true: page scroll na thay, aangli widget ne male
  final String? label;

  @override
  State<MicroCanvas> createState() => _MicroCanvasState();
}

class _MicroCanvasState extends State<MicroCanvas>
    with SingleTickerProviderStateMixin {
  final _frame = ValueNotifier<int>(0);
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    widget.sim.wake = _wake;
    _wake();
  }

  @override
  void didUpdateWidget(MicroCanvas old) {
    super.didUpdateWidget(old);
    widget.sim.wake = _wake;
    _wake();
  }

  void _wake() {
    if (!mounted) return;
    _frame.value++;
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    var left = math.min((elapsed - _last).inMicroseconds / 1e6, .033);
    _last = elapsed;
    while (left > 0) {
      final dt = math.min(left, 1 / 240);
      left -= dt;
      widget.sim.time += dt;
      widget.sim.age += dt;
      widget.sim.tapAge += dt;
      widget.sim.step(dt);
    }
    _frame.value++;
    final sim = widget.sim;
    if (!sim.busy && sim.age > 1.2 && sim.tapAge > .5) _ticker.stop();
  }

  @override
  void dispose() {
    widget.sim.wake = null;
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _down(Offset p) {
    widget.sim.tapAt = p;
    widget.sim.tapAge = 0;
    widget.sim.down(p);
    _wake();
  }

  void _move(Offset p) {
    widget.sim.move(p);
    _wake();
  }

  void _up(Offset p) {
    widget.sim.up(p);
    _wake();
  }

  void _cancel() {
    widget.sim.cancel();
    _wake();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.sim.style;
    style.dark =
        widget.dark ?? Theme.of(context).brightness == Brightness.dark;
    style.accent = widget.color ?? const Color(0xFF4F7DF9);
    style.font = DefaultTextStyle.of(context).style.fontFamily;
    Widget child = CustomPaint(
      size: widget.size,
      painter: _MicroPainter(widget.sim, _frame),
    );
    if (widget.drag) {
      child = RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          EagerGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                  EagerGestureRecognizer.new, (_) {}),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _down(e.localPosition),
          onPointerMove: (e) => _move(e.localPosition),
          onPointerUp: (e) => _up(e.localPosition),
          onPointerCancel: (_) => _cancel(),
          child: child,
        ),
      );
    } else {
      child = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _down(d.localPosition),
        onTapUp: (d) => _up(d.localPosition),
        onTapCancel: _cancel,
        child: child,
      );
    }
    return Semantics(
      label: widget.label,
      child: SizedBox.fromSize(size: widget.size, child: child),
    );
  }
}

class _MicroPainter extends CustomPainter {
  _MicroPainter(this.sim, Listenable frame) : super(repaint: frame);
  final MicroSim sim;

  @override
  void paint(Canvas canvas, Size size) {
    final intro = pop(sim.age, 0);
    canvas.save();
    scaleAt(canvas, size.center(Offset.zero), .9 + .1 * intro);
    sim.paint(canvas, size);
    canvas.restore();
    // aangli adke tya halku ripple
    final u = unit(sim.tapAge / .45);
    if (u < 1) {
      canvas.drawCircle(sim.tapAt, 8 + 18 * u,
          Paint()..color = sim.style.accent.withOpacity(.20 * (1 - u)));
      canvas.drawCircle(sim.tapAt, 8 + 18 * u,
          stroke(Paint()..color = sim.style.accent.withOpacity(.5 * (1 - u)), 1.2));
    }
  }

  @override
  bool shouldRepaint(_MicroPainter old) => true;
}

// ── dorva na helpers ──

double unit(double v) => v.clamp(0.0, 1.0);

TextPainter _layout(String text, double size, Color color, FontWeight weight,
        String? font, String? package) =>
    TextPainter(
      textDirection: ui.TextDirection.ltr,
      text: TextSpan(
        text: text,
        style: TextStyle(
            fontFamily: font,
            package: package,
            fontSize: size,
            fontWeight: weight,
            color: color),
      ),
    )..layout();

double measure(String text, double size, FontWeight weight, String? font) {
  final p = _layout(text, size, Colors.black, weight, font, null);
  final w = p.width;
  p.dispose();
  return w;
}

/// align: 0 dabi baju, .5 vache, 1 jamni baju
void label(Canvas c, String text, Offset at, double size, Color color,
    {FontWeight weight = FontWeight.w600,
    String? font,
    double align = .5,
    String? package}) {
  final p = _layout(text, size, color, weight, font, package);
  p.paint(c, at - Offset(p.width * align, p.height / 2));
  p.dispose();
}

void icon(Canvas c, IconData data, Offset at, double size, Color color) =>
    label(c, String.fromCharCode(data.codePoint), at, size, color,
        weight: FontWeight.w400,
        font: data.fontFamily,
        package: data.fontPackage);

void card(Canvas c, Rect r, double radius, MicroStyle s, {double lift = 0}) {
  final shape = rounded(r, radius);
  outerShadow(c, shape, black(s.dark ? .45 : .13), 8 + 8 * lift, 10 + 6 * lift);
  c.drawRRect(shape, Paint()..color = s.card);
  c.drawRRect(shape.deflate(.5),
      stroke(Paint()..color = s.dark ? white(.09) : black(.05), 1));
}

/// dhime dhime dorati tick
void tick(Canvas c, Offset at, double scale, double progress, Color color,
    [double width = 2.4]) {
  final u = unit(progress);
  if (u <= 0) return;
  final path = Path()..moveTo(at.dx - 5 * scale, at.dy);
  final a = unit(u / .4), b = unit((u - .4) / .6);
  path.lineTo(at.dx + (-5 + 3.5 * a) * scale, at.dy + 3.5 * a * scale);
  if (b > 0) {
    path.lineTo(
        at.dx + (-1.5 + 7 * b) * scale, at.dy + (3.5 - 7.5 * b) * scale);
  }
  c.drawPath(
      path,
      stroke(Paint()..color = color, width)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round);
}

/// entrance: thodu aagal jai ne bese (easeOutBack)
double pop(double age, double delay) {
  final u = unit((age - delay) / .45) - 1;
  return 1 + 2.4 * u * u * u + 1.4 * u * u;
}

/// ankda odometer ni jem roll thay; value vachche hoy tyare be ankda dekhay
void rollText(Canvas c, double value, String Function(int) format, Offset centre,
    double size, Color color,
    {FontWeight weight = FontWeight.w800, String? font}) {
  var low = value.floor();
  var f = value - low;
  if (f > .995) {
    low++;
    f = 0;
  }
  final a = format(low), b = format(low + 1);
  final shown = f < .5 ? a : b;
  var x = centre.dx - measure(shown, size, weight, font) / 2;
  final same = a.length == b.length;
  for (var i = 0; i < shown.length; i++) {
    final w = measure(shown[i], size, weight, font);
    final at = Offset(x + w / 2, centre.dy);
    if (!same || a[i] == b[i] || f < .005) {
      label(c, shown[i], at, size, color, weight: weight, font: font);
    } else {
      // ek khana ni andar j roll thay, etle ankda bhega na thay
      final h = size * 1.15;
      c.save();
      c.clipRect(Rect.fromCenter(center: at, width: w + 2, height: h));
      label(c, a[i], at.translate(0, -f * h), size,
          color.withOpacity(color.opacity * (1 - f)),
          weight: weight, font: font);
      label(c, b[i], at.translate(0, (1 - f) * h), size,
          color.withOpacity(color.opacity * f),
          weight: weight, font: font);
      c.restore();
    }
    x += w;
  }
}

void confetti(Canvas c, Offset from, double t, Color accent) {
  if (t <= 0 || t >= 1) return;
  final colors = [
    accent,
    const Color(0xFF1FB76A),
    const Color(0xFF4F7DF9),
    const Color(0xFFFF5C8A),
    const Color(0xFFFFC53D),
  ];
  for (var i = 0; i < 26; i++) {
    final angle = i * 2.39996;
    final speed = 70.0 + (i * 37) % 90;
    final p = from +
        Offset(math.cos(angle) * speed * t,
            math.sin(angle) * speed * t - 60 * t + 170 * t * t);
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(angle + t * 9);
    c.drawRect(const Rect.fromLTWH(-3, -2, 6, 4),
        Paint()..color = colors[i % 5].withOpacity(1 - t * t));
    c.restore();
  }
}
