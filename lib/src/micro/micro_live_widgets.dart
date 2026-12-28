import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A live home-screen style widget for [SpringLiveWidget].
///
/// Six always-alive scene cards recreated from a reference
/// recording: a coffee brew filling by grams, a train moving
/// station to station, a breathing orb, a fern growing with soil
/// moisture, a metronome at 120 BPM and a tide with a sailboat.
enum SpringLiveWidgetStyle {
  /// Pour stream fills the cup 0 g to 240 g, steam rises.
  brew,

  /// Train travels Lakeside, Old Town, Museum, Harbour.
  lineB,

  /// Breathing orb: Inhale, Hold, Exhale with expanding rings.
  calm,

  /// Fern grows and blooms as moisture rises to 82%.
  fern,

  /// Metronome needle swings at 120 BPM.
  tempo,

  /// Waves rise and fall, sailboat rides the swell.
  tide,
}

/// A looping live widget card, fully custom-painted.
///
/// Dark glowing card with the widget name top-left, `7:42`
/// top-right and the live value along the bottom, exactly like a
/// phone home-screen widget. Tap to replay. Reduced-motion
/// settings hold a settled frame instead of looping.
class SpringLiveWidget extends StatefulWidget {
  const SpringLiveWidget({
    super.key,
    required this.style,
    this.height = 320,
  });

  /// Which live widget to play.
  final SpringLiveWidgetStyle style;

  /// Card height.
  final double height;

  @override
  State<SpringLiveWidget> createState() => _SpringLiveWidgetState();
}

class _SpringLiveWidgetState extends State<SpringLiveWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 8000),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
      _c.value = 0.62;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  void _replay() {
    HapticFeedback.selectionClick();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 0.62;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${widget.style.name} live widget, tap to replay',
      child: GestureDetector(
        onTap: _replay,
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(36),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 30,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(36),
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(
                painter: _LivePainter(widget.style, _c.value),
                size: Size.infinite,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Triangle wave 0..1..0 over the loop, eased at both ends.
double _pingPong(double t) {
  final x = t < 0.5 ? t * 2 : (1 - t) * 2;
  return x * x * (3 - 2 * x);
}

class _LivePainter extends CustomPainter {
  const _LivePainter(this.style, this.t);

  final SpringLiveWidgetStyle style;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case SpringLiveWidgetStyle.brew:
        _brew(canvas, size);
      case SpringLiveWidgetStyle.lineB:
        _lineB(canvas, size);
      case SpringLiveWidgetStyle.calm:
        _calm(canvas, size);
      case SpringLiveWidgetStyle.fern:
        _fern(canvas, size);
      case SpringLiveWidgetStyle.tempo:
        _tempo(canvas, size);
      case SpringLiveWidgetStyle.tide:
        _tide(canvas, size);
    }
    _rim(canvas, size);
  }

  // ---- shared helpers -------------------------------------------------

  void _bg(Canvas canvas, Size size, List<Color> colors, Color glow) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect),
    );
    final c = Offset(size.width * 0.5, size.height * 0.42);
    final r = size.width * 0.62;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [glow.withValues(alpha: 0.5), glow.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // Tiny stars / dust.
    final star = Paint()..color = Colors.white.withValues(alpha: 0.35);
    for (var i = 0; i < 26; i++) {
      final x = (i * 67.3) % size.width;
      final y = (i * 41.7) % (size.height * 0.7);
      canvas.drawCircle(Offset(x, y), i % 5 == 0 ? 1.6 : 0.9, star);
    }
  }

  void _rim(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.75);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(36)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.22),
    );
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    double size = 16,
    Color color = Colors.white,
    FontWeight weight = FontWeight.w600,
    TextAlign align = TextAlign.left,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size,
          color: color,
          fontWeight: weight,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final dx = switch (align) {
      TextAlign.center => at.dx - painter.width / 2,
      TextAlign.right => at.dx - painter.width,
      _ => at.dx,
    };
    painter.paint(canvas, Offset(dx, at.dy - painter.height / 2));
  }

  void _header(Canvas canvas, Size size, String name, Color color) {
    _text(canvas, name, Offset(size.width * 0.07, size.height * 0.09),
        size: size.width * 0.052, color: color);
    _text(canvas, '7:42', Offset(size.width * 0.93, size.height * 0.09),
        size: size.width * 0.05,
        color: Colors.white.withValues(alpha: 0.92),
        align: TextAlign.right);
  }

  // ---- Brew ------------------------------------------------------------

  void _brew(Canvas canvas, Size size) {
    _bg(canvas, size,
        const [Color(0xFF3A1C07), Color(0xFF1D0D03), Color(0xFF120701)],
        const Color(0xFFF59E0B));
    _header(canvas, size, 'Brew', const Color(0xFFF6A44A));
    final fill = _pingPong(t);
    final grams = (fill * 240).round();
    final w = size.width;
    final h = size.height;
    final cupW = w * 0.42;
    final cupH = h * 0.30;
    final left = w * 0.5 - cupW / 2;
    final top = h * 0.36;
    final cup = Path()
      ..moveTo(left, top)
      ..lineTo(left, top + cupH * 0.55)
      ..quadraticBezierTo(
          left, top + cupH, left + cupW * 0.28, top + cupH)
      ..lineTo(left + cupW * 0.72, top + cupH)
      ..quadraticBezierTo(
          left + cupW, top + cupH, left + cupW, top + cupH * 0.55)
      ..lineTo(left + cupW, top);
    // Coffee fill, clipped to the cup, wavy surface.
    canvas.save();
    canvas.clipPath(cup..close());
    final level = top + cupH * (1 - fill * 0.92);
    final coffee = Path()..moveTo(left - 4, h);
    for (var x = left - 4; x <= left + cupW + 4; x += 8) {
      coffee.lineTo(
          x, level + math.sin(x * 0.09 + t * math.pi * 6) * 2.2);
    }
    coffee
      ..lineTo(left + cupW + 4, h)
      ..close();
    canvas.drawPath(
      coffee,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFFF59E0B), Color(0xFFB45309)],
        ).createShader(Rect.fromLTWH(left, level, cupW, cupH)),
    );
    canvas.restore();
    // Pour stream from the spout while filling.
    final pouring = t < 0.5 ? 1.0 : 0.25;
    final spout = Offset(w * 0.5, h * 0.20);
    canvas.drawPath(
      Path()
        ..moveTo(spout.dx - w * 0.028, spout.dy)
        ..lineTo(spout.dx + w * 0.028, spout.dy)
        ..lineTo(spout.dx + w * 0.018, spout.dy + h * 0.045)
        ..quadraticBezierTo(spout.dx, spout.dy + h * 0.065,
            spout.dx - w * 0.018, spout.dy + h * 0.045)
        ..close(),
      Paint()..color = const Color(0xFFF3E2C7),
    );
    canvas.drawLine(
      Offset(spout.dx, spout.dy + h * 0.05),
      Offset(spout.dx, math.max(level, top + 4)),
      Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: pouring)
        ..strokeWidth = w * 0.012
        ..strokeCap = StrokeCap.round,
    );
    // Steam wisps once hot.
    if (fill > 0.35) {
      final steam = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.35 * fill);
      for (final dx in [-0.09, 0.09]) {
        final x = w * (0.5 + dx);
        final sway = math.sin(t * math.pi * 8 + dx * 40) * 4;
        canvas.drawPath(
          Path()
            ..moveTo(x, top - 8)
            ..quadraticBezierTo(
                x + sway, top - h * 0.07, x - sway, top - h * 0.13),
          steam,
        );
      }
    }
    // Cup outline + handle.
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.016
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFF3E2C7);
    canvas.drawPath(cup, outline);
    canvas.drawArc(
      Rect.fromLTWH(left + cupW - 2, top + cupH * 0.16, cupW * 0.34,
          cupH * 0.52),
      -math.pi / 2,
      math.pi,
      false,
      outline,
    );
    _text(canvas, '$grams', Offset(w * 0.47, h * 0.86),
        size: w * 0.13,
        weight: FontWeight.w700,
        align: TextAlign.right);
    _text(canvas, 'g', Offset(w * 0.50, h * 0.885),
        size: w * 0.055, color: const Color(0xFFF6A44A));
  }

  // ---- Line B ----------------------------------------------------------

  void _lineB(Canvas canvas, Size size) {
    _bg(canvas, size,
        const [Color(0xFF0B3B3F), Color(0xFF06272B), Color(0xFF04191D)],
        const Color(0xFF14B8A6));
    _header(canvas, size, 'Line B', const Color(0xFF5EEAD4));
    final w = size.width;
    final h = size.height;
    const stations = ['Lakeside', 'Old Town', 'Museum', 'Harbour'];
    final x = w * 0.17;
    final ys = [for (var i = 0; i < 4; i++) h * (0.30 + i * 0.175)];
    // Track: travelled part glows teal, rest dim.
    final travel = _pingPong(t) * 3;
    final trainY = ys.first + (ys.last - ys.first) * (travel / 3);
    canvas.drawLine(
      Offset(x, ys.first),
      Offset(x, ys.last),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(x, ys.first),
      Offset(x, trainY),
      Paint()
        ..color = const Color(0xFF2DD4BF)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    final active = travel.round().clamp(0, 3);
    // Highlight pill behind the active station row.
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.07, ys[active] - h * 0.052, w * 0.82, h * 0.104),
      Radius.circular(h * 0.052),
    );
    canvas.drawRRect(
        pill, Paint()..color = Colors.white.withValues(alpha: 0.08));
    canvas.drawRRect(
      pill,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF2DD4BF).withValues(alpha: 0.45),
    );
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(Offset(x, ys[i]), w * 0.021,
          Paint()..color = const Color(0xFF06272B));
      canvas.drawCircle(
        Offset(x, ys[i]),
        w * 0.021,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..color = Colors.white.withValues(alpha: i <= active ? 0.95 : 0.55),
      );
      _text(canvas, stations[i], Offset(w * 0.28, ys[i]),
          size: w * 0.062,
          color: Colors.white
              .withValues(alpha: i == active ? 0.98 : 0.55),
          weight: i == active ? FontWeight.w700 : FontWeight.w500);
    }
    // Train icon riding the track.
    final tw = w * 0.085;
    final th = h * 0.085;
    final train = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, trainY), width: tw, height: th),
      Radius.circular(tw * 0.34),
    );
    canvas.drawRRect(train, Paint()..color = Colors.white);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - tw * 0.34, trainY - th * 0.36, tw * 0.68, th * 0.4),
        Radius.circular(tw * 0.16),
      ),
      Paint()..color = const Color(0xFF0B3B3F),
    );
    for (final dx in [-0.2, 0.2]) {
      canvas.drawCircle(Offset(x + tw * dx, trainY + th * 0.28), tw * 0.09,
          Paint()..color = const Color(0xFFF59E0B));
    }
  }

  // ---- Calm ------------------------------------------------------------

  void _calm(Canvas canvas, Size size) {
    _bg(canvas, size,
        const [Color(0xFF3B1D7A), Color(0xFF241047), Color(0xFF150830)],
        const Color(0xFF8B5CF6));
    _header(canvas, size, 'Calm', const Color(0xFFC4B5FD));
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.5, h * 0.54);
    // Breath cycle: inhale 0-0.4, hold 0.4-0.55, exhale 0.55-1.
    final double breath;
    final String label;
    if (t < 0.4) {
      final x = t / 0.4;
      breath = x * x * (3 - 2 * x);
      label = 'Inhale';
    } else if (t < 0.55) {
      breath = 1;
      label = 'Hold';
    } else {
      final x = (t - 0.55) / 0.45;
      breath = 1 - x * x * (3 - 2 * x);
      label = 'Exhale';
    }
    final base = w * 0.16;
    // Concentric rings grow with the breath.
    for (var i = 3; i >= 1; i--) {
      final r = base * (1 + i * 0.42 * (0.35 + breath * 0.85));
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = Color.lerp(const Color(0xFF7C3AED),
                  const Color(0xFF3B82F6), i / 3)!
              .withValues(alpha: 0.16 + breath * 0.14),
      );
    }
    // Orbit arc sweeping around the orb.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: base * 2.15),
      -math.pi / 2 + t * math.pi * 2,
      math.pi * 0.9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    final orbR = base * (0.82 + breath * 0.38);
    canvas.drawCircle(
      center,
      orbR * 1.35,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFA78BFA).withValues(alpha: 0.65),
            const Color(0xFFA78BFA).withValues(alpha: 0),
          ],
        ).createShader(
            Rect.fromCircle(center: center, radius: orbR * 1.35)),
    );
    canvas.drawCircle(center, orbR, Paint()..color = Colors.white);
    _text(canvas, label, center,
        size: w * 0.052,
        color: const Color(0xFF312E81),
        weight: FontWeight.w700,
        align: TextAlign.center);
  }

  // ---- Fern ------------------------------------------------------------

  void _fern(Canvas canvas, Size size) {
    _bg(canvas, size,
        const [Color(0xFF14532D), Color(0xFF0B3520), Color(0xFF062114)],
        const Color(0xFF22C55E));
    _header(canvas, size, 'Fern', const Color(0xFF86EFAC));
    final w = size.width;
    final h = size.height;
    // Light rays from the top.
    for (var i = 0; i < 3; i++) {
      final x = w * (0.35 + i * 0.22);
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + w * 0.10, 0)
          ..lineTo(x + w * 0.02, h * 0.8)
          ..lineTo(x - w * 0.14, h * 0.8)
          ..close(),
        Paint()..color = const Color(0xFFBBF7D0).withValues(alpha: 0.07),
      );
    }
    final grow = _pingPong(t);
    final moisture = (28 + grow * 54).round();
    final potCx = w * 0.62;
    final potTop = h * 0.74;
    final stemTop = potTop - h * (0.16 + grow * 0.34);
    // Falling droplet while moisture rises.
    if (t < 0.5) {
      final dy = (t * 2 % 1) * h * 0.3;
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.38, h * 0.22 + dy)
          ..quadraticBezierTo(w * 0.38 - 7, h * 0.22 + dy + 12,
              w * 0.38, h * 0.22 + dy + 16)
          ..quadraticBezierTo(w * 0.38 + 7, h * 0.22 + dy + 12,
              w * 0.38, h * 0.22 + dy),
        Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.9),
      );
    }
    // Stem.
    canvas.drawPath(
      Path()
        ..moveTo(potCx, potTop)
        ..quadraticBezierTo(
            potCx + 6, (potTop + stemTop) / 2, potCx, stemTop),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF4ADE80),
    );
    // Leaves unfurl in pairs as it grows.
    for (var i = 0; i < 3; i++) {
      final leafGrow = ((grow - i * 0.22) / 0.4).clamp(0.0, 1.0);
      if (leafGrow <= 0) continue;
      final y = potTop - (potTop - stemTop) * (0.35 + i * 0.26);
      for (final side in [-1, 1]) {
        final len = w * 0.16 * leafGrow;
        canvas.save();
        canvas.translate(potCx, y);
        canvas.rotate(side * -0.5);
        canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(
                side * len * 0.5, -len * 0.42, side * len, -len * 0.1)
            ..quadraticBezierTo(side * len * 0.5, len * 0.18, 0, 0),
          Paint()..color = const Color(0xFF22C55E),
        );
        canvas.restore();
      }
    }
    // A small yellow butterfly flutters in at full growth.
    final bloom = ((grow - 0.72) / 0.28).clamp(0.0, 1.0);
    if (bloom > 0) {
      final flutter = math.sin(t * math.pi * 2 * 6) * 0.5 + 0.5;
      final bx = potCx - w * 0.14;
      final by = stemTop + h * 0.10 + math.sin(t * math.pi * 2 * 3) * 4;
      for (final side in [-1, 1]) {
        canvas.save();
        canvas.translate(bx, by);
        canvas.rotate(side * (0.5 + flutter * 0.45));
        canvas.drawOval(
          Rect.fromLTWH(side > 0 ? 0 : -w * 0.045 * bloom,
              -w * 0.026 * bloom, w * 0.045 * bloom, w * 0.052 * bloom),
          Paint()..color = const Color(0xFFFBBF24),
        );
        canvas.restore();
      }
      canvas.drawCircle(
          Offset(bx, by), w * 0.011 * bloom, Paint()..color = Colors.brown);
    }
    // Terracotta pot.
    canvas.drawPath(
      Path()
        ..moveTo(potCx - w * 0.11, potTop)
        ..lineTo(potCx + w * 0.11, potTop)
        ..lineTo(potCx + w * 0.085, h * 0.92)
        ..lineTo(potCx - w * 0.085, h * 0.92)
        ..close(),
      Paint()..color = const Color(0xFFEA7C4F),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(potCx - w * 0.125, potTop - h * 0.028, w * 0.25,
            h * 0.04),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFF08A5D),
    );
    _text(canvas, '$moisture%', Offset(w * 0.07, h * 0.84),
        size: w * 0.115, weight: FontWeight.w700);
    _text(canvas, 'Moisture', Offset(w * 0.07, h * 0.925),
        size: w * 0.042, color: Colors.white.withValues(alpha: 0.65));
  }

  // ---- Tempo -----------------------------------------------------------

  void _tempo(Canvas canvas, Size size) {
    _bg(canvas, size,
        const [Color(0xFF7F1D1D), Color(0xFF4C0E12), Color(0xFF2A0608)],
        const Color(0xFFEF4444));
    _header(canvas, size, 'Tempo', const Color(0xFFFCA5A5));
    final w = size.width;
    final h = size.height;
    final pivot = Offset(w * 0.5, h * 0.72);
    final radius = w * 0.40;
    // Beat dots light in sequence, 120 BPM = one beat each 0.5s,
    // the 8s loop holds 16 beats.
    final beat = (t * 16).floor();
    for (var i = 0; i < 5; i++) {
      final a = math.pi + (i / 4) * math.pi;
      final c = pivot + Offset(math.cos(a), math.sin(a)) * radius * 1.14;
      final lit = beat % 5 == i;
      canvas.drawCircle(
        c,
        lit ? w * 0.026 : w * 0.018,
        Paint()
          ..color = const Color(0xFFFCA5A5)
              .withValues(alpha: lit ? 0.95 : 0.35),
      );
    }
    // Arc + ticks.
    canvas.drawArc(
      Rect.fromCircle(center: pivot, radius: radius),
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withValues(alpha: 0.35),
    );
    for (var i = 0; i <= 12; i++) {
      final a = math.pi + (i / 12) * math.pi;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        pivot + dir * (radius * 0.92),
        pivot + dir * radius,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }
    // Needle swings like a metronome: full period 1s (2 beats).
    final swing = math.sin(t * math.pi * 2 * 8);
    final angle = -math.pi / 2 + swing * 0.62;
    final tip = pivot + Offset(math.cos(angle), math.sin(angle)) * radius;
    canvas.drawLine(
      pivot,
      tip,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    // Glowing bob on the needle.
    final bob = pivot +
        Offset(math.cos(angle), math.sin(angle)) * radius * 0.72;
    canvas.drawCircle(
      bob,
      w * 0.075,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF87171).withValues(alpha: 0.8),
            const Color(0xFFF87171).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: bob, radius: w * 0.075)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: bob, width: w * 0.11, height: h * 0.075),
        Radius.circular(w * 0.03),
      ),
      Paint()..color = const Color(0xFFF87171),
    );
    // Dark disc with a glowing ring holds the BPM readout, and
    // the needle pivots from its centre like the recording.
    final discR = w * 0.195;
    canvas.drawCircle(
      pivot,
      discR * 1.18,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFEF4444).withValues(alpha: 0.45),
            const Color(0xFFEF4444).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: pivot, radius: discR * 1.18)),
    );
    canvas.drawCircle(pivot, discR, Paint()..color = const Color(0xFF2A0608));
    canvas.drawCircle(
      pivot,
      discR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..color = const Color(0xFFFCA5A5).withValues(alpha: 0.9),
    );
    _text(canvas, '120', Offset(w * 0.5, pivot.dy - h * 0.028),
        size: w * 0.115,
        weight: FontWeight.w700,
        align: TextAlign.center);
    _text(canvas, 'BPM', Offset(w * 0.5, pivot.dy + h * 0.055),
        size: w * 0.04,
        color: Colors.white.withValues(alpha: 0.65),
        align: TextAlign.center);
  }

  // ---- Tide ------------------------------------------------------------

  void _tide(Canvas canvas, Size size) {
    _bg(canvas, size,
        const [Color(0xFF123B7A), Color(0xFF0A2550), Color(0xFF061736)],
        const Color(0xFF3B82F6));
    _header(canvas, size, 'Tide', const Color(0xFF93C5FD));
    final w = size.width;
    final h = size.height;
    // Moon with halo.
    final moon = Offset(w * 0.80, h * 0.24);
    canvas.drawCircle(
      moon,
      w * 0.11,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.5),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: moon, radius: w * 0.11)),
    );
    canvas.drawCircle(moon, w * 0.045,
        Paint()..color = const Color(0xFFE2E8F0));
    // Tide height oscillates 0.6m .. 2.4m.
    final phase = math.sin(t * math.pi * 2 - math.pi / 2);
    final metres = 1.5 + phase * 0.9;
    final rising = math.cos(t * math.pi * 2 - math.pi / 2) > 0;
    final baseY = h * (0.62 - phase * 0.10);
    void wave(double yOff, double amp, double speed, Color color) {
      final path = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w; x += 6) {
        path.lineTo(
            x,
            baseY +
                yOff +
                math.sin(x * 0.016 + t * math.pi * 2 * speed) * amp);
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    wave(h * 0.05, 12, 1.4, const Color(0xFF1D4ED8).withValues(alpha: 0.55));
    wave(0, 15, 1.0, const Color(0xFF2563EB));
    wave(h * 0.09, 10, 1.9, const Color(0xFF3B82F6).withValues(alpha: 0.75));
    // Sailboat riding the front wave.
    final boatX = w * 0.58;
    final boatY = baseY +
        math.sin(boatX * 0.016 + t * math.pi * 2) * 15 -
        h * 0.012;
    final tilt = math.cos(boatX * 0.016 + t * math.pi * 2) * 0.14;
    canvas.save();
    canvas.translate(boatX, boatY);
    canvas.rotate(tilt);
    // Sails.
    canvas.drawPath(
      Path()
        ..moveTo(0, -h * 0.16)
        ..lineTo(0, -h * 0.02)
        ..lineTo(w * 0.085, -h * 0.02)
        ..close(),
      Paint()..color = Colors.white,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-w * 0.012, -h * 0.14)
        ..lineTo(-w * 0.012, -h * 0.02)
        ..lineTo(-w * 0.07, -h * 0.02)
        ..close(),
      Paint()..color = const Color(0xFFF59E0B),
    );
    canvas.drawLine(
      Offset(0, -h * 0.17),
      Offset(0, 0),
      Paint()
        ..color = const Color(0xFF92400E)
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round,
    );
    // Hull.
    canvas.drawPath(
      Path()
        ..moveTo(-w * 0.10, 0)
        ..lineTo(w * 0.10, 0)
        ..quadraticBezierTo(w * 0.07, h * 0.045, 0, h * 0.05)
        ..quadraticBezierTo(-w * 0.07, h * 0.045, -w * 0.10, 0)
        ..close(),
      Paint()..color = const Color(0xFFF59E0B),
    );
    canvas.restore();
    _text(canvas, metres.toStringAsFixed(1), Offset(w * 0.07, h * 0.84),
        size: w * 0.115, weight: FontWeight.w700);
    _text(canvas, 'm', Offset(w * 0.07 + w * 0.17, h * 0.87),
        size: w * 0.05, color: const Color(0xFF93C5FD));
    _text(canvas, rising ? 'Rising' : 'Falling',
        Offset(w * 0.93, h * 0.90),
        size: w * 0.045,
        color: Colors.white.withValues(alpha: 0.85),
        align: TextAlign.right);
  }

  @override
  bool shouldRepaint(_LivePainter old) =>
      old.style != style || old.t != t;
}
