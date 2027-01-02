// 8 button styles no common paayo: spring press, touch point, haptic.
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// Painter ne darek frame e madti mahiti
class ButtonState {
  double press = 0; // 0 chhutu, 1 dabelu (spring, etle thodu aagal jay)
  double jelly = 0; // chhodya pachi hale
  double since = 9; // chhodya pachi no samay (seconds)
  double time = 0;
  Offset touch = Offset.zero;

  // morphing button mate
  int phase = 0; // 0 idle, 1 loading, 2 done, 3 error
  double morph = 0; // 0 lambu, 1 gol
  double phaseTime = 0;

  bool dark = false;
  Color color = const Color(0xFF2F7DF6);
  String label = '';
  String? font;
}

typedef ButtonPaint = void Function(Canvas canvas, Size size, ButtonState s);

class MotionButton extends StatefulWidget {
  const MotionButton({
    super.key,
    required this.label,
    required this.painter,
    this.onPressed,
    this.onPressedAsync,
    this.color,
    this.dark,
    this.width = 180,
    this.height = 56,
    this.radius,
    this.blur = false,
    this.ambient = false,
  });

  final String label;
  final ButtonPaint painter;
  final VoidCallback? onPressed;
  final Future<void> Function()? onPressedAsync;
  final Color? color;
  final bool? dark;
  final double width, height;
  final double? radius;
  final bool blur; // pachal no asli blur
  final bool ambient; // adkya vagar pan chalu rahe

  @override
  State<MotionButton> createState() => _MotionButtonState();
}

class _MotionButtonState extends State<MotionButton>
    with SingleTickerProviderStateMixin {
  final s = ButtonState();
  final _frame = ValueNotifier<int>(0);
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _pv = 0, _jv = 0, _mv = 0, _hold = 0;
  bool _down = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    if (widget.ambient) _ticker.start();
  }

  void _wake() {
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
      s.time += dt;
      s.since += dt;
      s.phaseTime += dt;
      if (_hold > 0) _hold -= dt;
      final target = _down || _hold > 0 ? 1.0 : 0.0;
      _pv += ((target - s.press) * 520 - _pv * 24) * dt;
      s.press += _pv * dt;
      _jv += (-s.jelly * 340 - _jv * 11) * dt;
      s.jelly += _jv * dt;
      final round = s.phase == 0 ? 0.0 : 1.0;
      _mv += ((round - s.morph) * 260 - _mv * 24) * dt;
      s.morph += _mv * dt;
    }
    _frame.value++;
    final still = !_down &&
        _hold <= 0 &&
        s.press.abs() < .002 &&
        _pv.abs() < .02 &&
        s.jelly.abs() < .002 &&
        _jv.abs() < .02 &&
        s.since > 1.2 &&
        s.phase == 0 &&
        s.morph.abs() < .002;
    if (still && !widget.ambient) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _press(Offset at) {
    s.touch = at;
    _down = true;
    _hold = .11; // jhadap thi tap kare to pan animation dekhay
    HapticFeedback.lightImpact();
    _wake();
  }

  void _release() {
    if (!_down) return;
    _down = false;
    s.since = 0;
    _jv += 4.2;
    _wake();
  }

  Future<void> _tap() async {
    widget.onPressed?.call();
    final job = widget.onPressedAsync;
    if (job == null || s.phase != 0) return;
    _setPhase(1);
    var ok = true;
    try {
      await job();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    _setPhase(ok ? 2 : 3);
    HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (mounted) _setPhase(0);
  }

  void _setPhase(int phase) {
    s.phase = phase;
    s.phaseTime = 0;
    _wake();
  }

  @override
  Widget build(BuildContext context) {
    s.dark = widget.dark ?? Theme.of(context).brightness == Brightness.dark;
    s.color = widget.color ??
        (s.dark ? const Color(0xFF3F94F5) : const Color(0xFF2F7DF6));
    s.label = widget.label;
    s.font = DefaultTextStyle.of(context).style.fontFamily;
    final radius = widget.radius ?? widget.height / 2;
    final paint = CustomPaint(
      size: Size(widget.width, widget.height),
      painter: _Painter(s, widget.painter, _frame),
    );
    return Semantics(
      button: true,
      label: widget.label,
      onTap: _tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _press(d.localPosition),
        onTapUp: (_) => _release(),
        onTapCancel: _release,
        onTap: _tap,
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: !widget.blur
              ? paint
              : Stack(fit: StackFit.expand, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(radius),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                      child: const SizedBox.expand(),
                    ),
                  ),
                  paint,
                ]),
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.s, this.draw, Listenable frame) : super(repaint: frame);
  final ButtonState s;
  final ButtonPaint draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size, s);

  @override
  bool shouldRepaint(_Painter old) => true;
}

// ── dorva na helpers ──

Color white(double a) => Colors.white.withOpacity(a.clamp(0.0, 1.0));
Color black(double a) => Colors.black.withOpacity(a.clamp(0.0, 1.0));

RRect rounded(Rect r, double radius) =>
    RRect.fromRectAndRadius(r, Radius.circular(radius));

/// center thi nano / moto
void scaleAt(Canvas c, Offset centre, double sx, [double? sy]) {
  c.translate(centre.dx, centre.dy);
  c.scale(sx, sy ?? sx);
  c.translate(-centre.dx, -centre.dy);
}

void buttonText(Canvas c, ButtonState s, Offset centre, Color color,
    {double size = 16,
    FontWeight weight = FontWeight.w700,
    double spacing = 0,
    String? text}) {
  final painter = TextPainter(
    textDirection: ui.TextDirection.ltr,
    text: TextSpan(
      text: text ?? s.label,
      style: TextStyle(
          fontFamily: s.font,
          fontSize: size,
          fontWeight: weight,
          letterSpacing: spacing,
          color: color),
    ),
  )..layout();
  painter.paint(c, centre - Offset(painter.width / 2, painter.height / 2));
  painter.dispose();
}

Paint soft(Color color, double sigma) => Paint()
  ..color = color
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);

/// Aakar ni bahar j padchhayo (kaach andar thi saaf rahe)
void outerShadow(
    Canvas c, RRect shape, Color color, double dy, double sigma) {
  c.save();
  c.clipPath(Path.combine(
      PathOperation.difference,
      Path()..addRect(shape.outerRect.inflate(60)),
      Path()..addRRect(shape)));
  c.drawRRect(shape.shift(Offset(0, dy)), soft(color, sigma));
  c.restore();
}

Paint vertical(Rect r, List<Color> colors, [List<double>? stops]) => Paint()
  ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, colors,
      stops ?? (colors.length == 3 ? const [0, .5, 1] : null));

Paint stroke(Paint p, double width) => p
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;
