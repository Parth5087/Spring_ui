import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A live home-screen style widget for [SpringLiveWidget].
///
/// Six always-alive scene cards recreated from a reference
/// recording: a coffee brew filling by grams, a train moving
/// station to station, a breathing orb, a fern growing with soil
/// moisture, a metronome at 120 BPM and a tide with a sailboat.
///
/// Every scene is painted from scratch with [CustomPaint]:
/// layered gradients for materials (glazed ceramic, brushed
/// metal, terracotta, wood, sail cloth, water), soft blurred
/// shadows and glows for depth, fine grain and ambient particles
/// for texture, and physics-like timelines with hold and settle
/// phases instead of abrupt back-and-forth reversals. The package
/// stays zero-dependency and uses no external assets.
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
                isComplex: true,
                willChange: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---- motion helpers ---------------------------------------------------

/// Clamps [x] into 0..1 as a double.
double _clamp01(double x) {
  if (x < 0) return 0;
  if (x > 1) return 1;
  return x;
}

/// Smoothstep easing: slow start, slow end, no velocity jump.
double _smooth(double x) {
  final v = _clamp01(x);
  return v * v * (3 - 2 * v);
}

/// Eased progress of [t] through the window [a]..[b].
///
/// Returns 0 before [a] and 1 after [b], so scenes can hold a
/// settled state, act, then hold again instead of ping-ponging.
double _seg(double t, double a, double b) {
  return _smooth((t - a) / (b - a));
}

/// A rise-hold-fall-hold cycle: rises over [a]..[b], holds at 1
/// until [c], falls over [c]..[d], then rests at 0. This is the
/// shared timeline for the brew fill and the fern growth, so
/// neither value ever snaps straight back the way it came.
double _riseHoldFall(double t, double a, double b, double c, double d) {
  if (t < b) return _seg(t, a, b);
  if (t < c) return 1;
  return 1 - _seg(t, c, d);
}

/// Deterministic pseudo-random value in 0..1 for grain, stars,
/// windows and other scattered detail. Same input, same output,
/// so texture never shimmers between frames.
double _rand(int i, int seed) {
  final v = math.sin(i * 127.1 + seed * 311.7) * 43758.5453;
  return v - v.floorToDouble();
}

class _LivePainter extends CustomPainter {
  const _LivePainter(this.style, this.t);

  final SpringLiveWidgetStyle style;

  /// Loop position, 0..1 over eight seconds.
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

  /// Layered backdrop: diagonal colour wash, a soft radial glow
  /// behind the subject, drifting dust motes, a vignette that
  /// darkens the corners and a fine film grain over everything.
  void _bg(
    Canvas canvas,
    Size size,
    List<Color> colors,
    Color glow, {
    int seed = 1,
    double dustAlpha = 0.35,
  }) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );
    // Warm pool of light behind the subject.
    final c = Offset(size.width * 0.5, size.height * 0.42);
    final r = size.width * 0.66;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            glow.withValues(alpha: 0.42),
            glow.withValues(alpha: 0.12),
            glow.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // Dust motes drifting slowly upward, twinkling as they go.
    for (var i = 0; i < 34; i++) {
      final speed = 0.008 + _rand(i, seed) * 0.02;
      final drift = (t * speed * 8 + _rand(i, seed + 1)) % 1.0;
      final x = _rand(i, seed + 2) * size.width +
          math.sin(t * math.pi * 2 + i * 1.7) * 5;
      final y = size.height * (1 - drift);
      final twinkle = 0.5 + 0.5 * math.sin(t * math.pi * 4 + i * 2.3);
      final fade = math.sin(drift * math.pi);
      canvas.drawCircle(
        Offset(x, y),
        i % 6 == 0 ? 1.7 : 1.0,
        Paint()
          ..color = Colors.white
              .withValues(alpha: dustAlpha * twinkle * fade),
      );
    }
    // Vignette.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 0.95,
          colors: [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: 0.34),
          ],
          stops: const [0.62, 1],
        ).createShader(rect),
    );
    _grain(canvas, size, seed, 0.05);
  }

  /// Fine deterministic film grain: tiny light and dark specks
  /// that give painted surfaces a photographed texture.
  void _grain(Canvas canvas, Size size, int seed, double alpha) {
    for (var i = 0; i < 180; i++) {
      final x = _rand(i, seed + 10) * size.width;
      final y = _rand(i, seed + 20) * size.height;
      final light = i.isEven;
      canvas.drawCircle(
        Offset(x, y),
        0.7,
        Paint()
          ..color = (light ? Colors.white : Colors.black)
              .withValues(alpha: alpha * (0.4 + _rand(i, seed + 30))),
      );
    }
  }

  /// A soft blurred ellipse shadow on the ground plane.
  void _groundShadow(
    Canvas canvas,
    Offset center,
    double width,
    double height,
    double alpha,
  ) {
    final rect = Rect.fromCenter(
      center: center,
      width: width,
      height: height,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..color = Colors.black.withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
  }

  /// A soft radial glow disc, used for lamps, headlights and
  /// other light sources.
  void _glowDisc(Canvas canvas, Offset center, double radius, Color color,
      double alpha) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.35),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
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
    // A faint top sheen, like light catching the card edge.
    final sheen = Rect.fromLTWH(0, 0, size.width, size.height * 0.16);
    canvas.drawRect(
      sheen,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.07),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(sheen),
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
    double letterSpacing = 0,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size,
          color: color,
          fontWeight: weight,
          height: 1.0,
          letterSpacing: letterSpacing,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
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
    final y = size.height * 0.09;
    // Pulsing live dot beside the widget name.
    final pulse = 0.55 + 0.45 * math.sin(t * math.pi * 4);
    _glowDisc(
      canvas,
      Offset(size.width * 0.07, y),
      size.width * 0.035,
      color,
      0.5 * pulse,
    );
    canvas.drawCircle(
      Offset(size.width * 0.07, y),
      size.width * 0.011,
      Paint()..color = color.withValues(alpha: 0.65 + 0.35 * pulse),
    );
    _text(
      canvas,
      name,
      Offset(size.width * 0.105, y),
      size: size.width * 0.052,
      color: color,
    );
    _text(
      canvas,
      '7:42',
      Offset(size.width * 0.93, y),
      size: size.width * 0.05,
      color: Colors.white.withValues(alpha: 0.92),
      align: TextAlign.right,
    );
  }

  // ---- Brew ------------------------------------------------------------
  //
  // Timeline: the kettle pours and the cup fills (0.04-0.46),
  // the full cup rests while steam curls and the surface settles
  // (0.46-0.70), then the level slowly drops as if being drunk
  // (0.70-0.96) and rests empty before the loop.

  void _brew(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF3A1C07), Color(0xFF1D0D03), Color(0xFF120701)],
      const Color(0xFFF59E0B),
      seed: 3,
    );
    final w = size.width;
    final h = size.height;
    _brewTable(canvas, size);
    _header(canvas, size, 'Brew', const Color(0xFFF6A44A));

    final fill = _riseHoldFall(t, 0.04, 0.46, 0.70, 0.96);
    final grams = (fill * 240).round();
    // The stream fades in as the kettle tips and thins out as it
    // is lifted away, rather than switching on and off.
    final pour = _seg(t, 0.04, 0.10) * (1 - _seg(t, 0.40, 0.48));

    final cupW = w * 0.44;
    final cupH = h * 0.30;
    final cx = w * 0.5;
    final rimY = h * 0.40;
    final baseY = rimY + cupH;
    // Coffee surface seen through the rim opening: a small
    // ellipse deep inside the cup when nearly empty, growing
    // to fill the rim as the level rises to the lip.
    final surfaceY = rimY + cupH * 0.055 * (1 - fill);
    final surfaceW = cupW * 0.94 * (0.68 + 0.32 * fill);

    _brewKettle(canvas, size, pour);
    if (pour > 0.01) {
      _brewStream(canvas, size, surfaceY, pour);
    }
    _brewCup(
      canvas,
      size,
      cx: cx,
      rimY: rimY,
      baseY: baseY,
      cupW: cupW,
      cupH: cupH,
      fill: fill,
      surfaceY: surfaceY,
      surfaceW: surfaceW,
      pour: pour,
    );
    if (fill > 0.25) {
      _brewSteam(canvas, size, cx, surfaceY, fill);
    }
    _brewBeans(canvas, size);

    _text(
      canvas,
      '$grams',
      Offset(w * 0.47, h * 0.86),
      size: w * 0.13,
      weight: FontWeight.w700,
      align: TextAlign.right,
    );
    _text(
      canvas,
      'g',
      Offset(w * 0.50, h * 0.885),
      size: w * 0.055,
      color: const Color(0xFFF6A44A),
    );
    _text(
      canvas,
      'BREW WEIGHT',
      Offset(w * 0.50, h * 0.945),
      size: w * 0.032,
      color: Colors.white.withValues(alpha: 0.5),
      align: TextAlign.center,
      letterSpacing: 2.2,
    );
  }

  /// Wooden table the cup sits on: plank bands, grain streaks
  /// and a warm pool of lamplight.
  void _brewTable(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final tableTop = h * 0.72;
    final rect = Rect.fromLTWH(0, tableTop, w, h - tableTop);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF4A2A10), Color(0xFF241105)],
        ).createShader(rect),
    );
    // Plank seams and long grain streaks.
    for (var i = 0; i < 3; i++) {
      final y = tableTop + (h - tableTop) * (0.3 + i * 0.32);
      canvas.drawLine(
        Offset(0, y),
        Offset(w, y),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.35)
          ..strokeWidth = 1.4,
      );
    }
    for (var i = 0; i < 26; i++) {
      final y = tableTop + _rand(i, 41) * (h - tableTop);
      final x = _rand(i, 42) * w * 0.7;
      final len = w * (0.12 + _rand(i, 43) * 0.3);
      canvas.drawLine(
        Offset(x, y),
        Offset(x + len, y + (_rand(i, 44) - 0.5) * 3),
        Paint()
          ..color = const Color(0xFF8A5A2B)
              .withValues(alpha: 0.10 + _rand(i, 45) * 0.14)
          ..strokeWidth = 1.1,
      );
    }
    // Lamplight pool on the tabletop.
    final pool = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.76),
      width: w * 0.95,
      height: h * 0.22,
    );
    canvas.drawOval(
      pool,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF59E0B).withValues(alpha: 0.20),
            const Color(0xFFF59E0B).withValues(alpha: 0),
          ],
        ).createShader(pool),
    );
  }

  /// Matte gooseneck kettle cropped by the top edge, its spout
  /// curving down to the pour point above the cup. The kettle
  /// tips a little further while pouring.
  void _brewKettle(Canvas canvas, Size size, double pour) {
    final w = size.width;
    final h = size.height;
    final tip = Offset(w * 0.5, h * 0.235);
    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(-0.06 * pour);
    canvas.translate(-tip.dx, -tip.dy);
    // Kettle body, cropped by the top of the card.
    final body = Path()
      ..moveTo(w * 0.52, -h * 0.06)
      ..quadraticBezierTo(w * 0.80, -h * 0.04, w * 0.82, h * 0.10)
      ..quadraticBezierTo(w * 0.83, h * 0.20, w * 0.72, h * 0.225)
      ..lineTo(w * 0.58, h * 0.20)
      ..quadraticBezierTo(w * 0.50, h * 0.10, w * 0.52, -h * 0.06)
      ..close();
    final bodyRect = Rect.fromLTWH(w * 0.48, -h * 0.06, w * 0.38, h * 0.3);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [
            Color(0xFF5B4632),
            Color(0xFF2E2118),
            Color(0xFF17100B),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(bodyRect),
    );
    // Brushed-metal sheen band on the body.
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.58, -h * 0.06, w * 0.05, h * 0.3),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.13)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.restore();
    // Gooseneck spout: a tapered curve from body to pour point.
    final spout = Path()
      ..moveTo(w * 0.60, h * 0.20)
      ..cubicTo(
        w * 0.545,
        h * 0.27,
        w * 0.53,
        h * 0.27,
        tip.dx + w * 0.012,
        tip.dy,
      )
      ..lineTo(tip.dx - w * 0.012, tip.dy)
      ..cubicTo(
        w * 0.525,
        h * 0.245,
        w * 0.54,
        h * 0.235,
        w * 0.575,
        h * 0.165,
      )
      ..close();
    canvas.drawPath(
      spout,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF6B543C), Color(0xFF241812)],
        ).createShader(
          Rect.fromLTWH(w * 0.48, h * 0.16, w * 0.22, h * 0.12),
        ),
    );
    // Highlight along the top of the spout.
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.585, h * 0.175)
        ..cubicTo(w * 0.545, h * 0.24, w * 0.53, h * 0.25, tip.dx, tip.dy),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.28),
    );
    canvas.restore();
  }

  /// Tapered pour stream with a bright core, a slight wobble,
  /// splash droplets and expanding ripple rings where it lands.
  void _brewStream(
    Canvas canvas,
    Size size,
    double surfaceY,
    double pour,
  ) {
    final w = size.width;
    final h = size.height;
    final top = Offset(w * 0.5, h * 0.235);
    final wobble = math.sin(t * math.pi * 2 * 7) * w * 0.0022;
    final bottom = Offset(w * 0.5 + wobble, surfaceY);
    final topHalf = w * 0.011 * pour;
    final botHalf = w * 0.0055 * pour;
    final stream = Path()
      ..moveTo(top.dx - topHalf, top.dy)
      ..quadraticBezierTo(
        top.dx - topHalf * 0.6 + wobble * 0.4,
        (top.dy + bottom.dy) / 2,
        bottom.dx - botHalf,
        bottom.dy,
      )
      ..lineTo(bottom.dx + botHalf, bottom.dy)
      ..quadraticBezierTo(
        top.dx + topHalf * 0.6 + wobble * 0.4,
        (top.dy + bottom.dy) / 2,
        top.dx + topHalf,
        top.dy,
      )
      ..close();
    canvas.drawPath(
      stream,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFB45309).withValues(alpha: 0.85 * pour),
            const Color(0xFFF59E0B).withValues(alpha: 0.95 * pour),
          ],
        ).createShader(Rect.fromPoints(top, bottom)),
    );
    // Bright core line inside the stream.
    canvas.drawLine(
      Offset(top.dx - topHalf * 0.3, top.dy + 2),
      Offset(bottom.dx - botHalf * 0.3, bottom.dy),
      Paint()
        ..color = const Color(0xFFFDE68A).withValues(alpha: 0.75 * pour)
        ..strokeWidth = w * 0.0035
        ..strokeCap = StrokeCap.round,
    );
    // Ripple rings spreading from the impact point.
    for (var i = 0; i < 3; i++) {
      final phase = (t * 3.2 + i / 3) % 1.0;
      final rx = w * (0.02 + phase * 0.13);
      canvas.drawOval(
        Rect.fromCenter(
          center: bottom,
          width: rx * 2,
          height: rx * 0.42,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFFFDE68A)
              .withValues(alpha: (1 - phase) * 0.55 * pour),
      );
    }
    // Splash droplets on little parabolic hops.
    for (var i = 0; i < 7; i++) {
      final phase = (t * 5 + _rand(i, 51)) % 1.0;
      final dir = _rand(i, 52) > 0.5 ? 1.0 : -1.0;
      final dx = dir * phase * w * (0.03 + _rand(i, 53) * 0.05);
      final dy = -math.sin(phase * math.pi) * h * 0.028;
      canvas.drawCircle(
        Offset(bottom.dx + dx, bottom.dy + dy),
        w * 0.0045 * (1 - phase * 0.5),
        Paint()
          ..color =
              const Color(0xFFFBBF24).withValues(alpha: 0.9 * pour),
      );
    }
  }

  /// Glazed ceramic cup: saucer and scale slab beneath, coffee
  /// with crema inside, gloss highlight and a shaded handle.
  void _brewCup(
    Canvas canvas,
    Size size, {
    required double cx,
    required double rimY,
    required double baseY,
    required double cupW,
    required double cupH,
    required double fill,
    required double surfaceY,
    required double surfaceW,
    required double pour,
  }) {
    final w = size.width;
    final h = size.height;
    // Digital scale slab under the saucer.
    _groundShadow(canvas, Offset(cx, baseY + h * 0.062), cupW * 1.55,
        h * 0.05, 0.5);
    final slab = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, baseY + h * 0.048),
        width: cupW * 1.34,
        height: h * 0.034,
      ),
      Radius.circular(h * 0.014),
    );
    canvas.drawRRect(
      slab,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF3F3A36), Color(0xFF171310)],
        ).createShader(slab.outerRect),
    );
    canvas.drawLine(
      Offset(cx - cupW * 0.62, baseY + h * 0.033),
      Offset(cx + cupW * 0.62, baseY + h * 0.033),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..strokeWidth = 1.2,
    );
    // Saucer: layered ellipses with a shaded well.
    final saucerY = baseY + h * 0.028;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, saucerY),
        width: cupW * 1.30,
        height: h * 0.052,
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFFB8A88F),
            Color(0xFFF3E2C7),
            Color(0xFF8A7A5F),
          ],
          stops: const [0, 0.42, 1],
        ).createShader(
          Rect.fromCenter(
            center: Offset(cx, saucerY),
            width: cupW * 1.30,
            height: h * 0.052,
          ),
        ),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, saucerY - h * 0.004),
        width: cupW * 0.92,
        height: h * 0.034,
      ),
      Paint()..color = const Color(0xFFD9C6A5),
    );

    // Cup body outline, slightly tapered with a rounded foot.
    final left = cx - cupW / 2;
    final right = cx + cupW / 2;
    final body = Path()
      ..moveTo(left, rimY)
      ..cubicTo(
        left + cupW * 0.01,
        rimY + cupH * 0.55,
        left + cupW * 0.10,
        baseY - cupH * 0.06,
        left + cupW * 0.24,
        baseY,
      )
      ..lineTo(right - cupW * 0.24, baseY)
      ..cubicTo(
        right - cupW * 0.10,
        baseY - cupH * 0.06,
        right - cupW * 0.01,
        rimY + cupH * 0.55,
        right,
        rimY,
      )
      ..close();
    // Handle behind the body edge: thick shaded loop + gloss.
    final handleRect = Rect.fromLTWH(
      right - cupW * 0.06,
      rimY + cupH * 0.18,
      cupW * 0.36,
      cupH * 0.52,
    );
    canvas.drawArc(
      handleRect,
      -math.pi * 0.52,
      math.pi * 1.04,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.032
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFB49B78),
    );
    canvas.drawArc(
      handleRect.deflate(w * 0.006),
      -math.pi * 0.52,
      math.pi * 1.04,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.020
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFF3E2C7),
    );
    canvas.drawArc(
      handleRect.deflate(w * 0.013),
      -math.pi * 0.45,
      math.pi * 0.55,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.006
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.75),
    );

    // Ceramic body with a cylindrical light falloff.
    final bodyRect = Rect.fromLTWH(left, rimY, cupW, cupH);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF9C8668),
            Color(0xFFF7E8CE),
            Color(0xFFF3E2C7),
            Color(0xFFC9B28C),
            Color(0xFF7E6A4E),
          ],
          stops: const [0, 0.30, 0.52, 0.82, 1],
        ).createShader(bodyRect),
    );
    // Foot shadow where the cup meets the saucer.
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(
      Rect.fromLTWH(left, baseY - cupH * 0.16, cupW, cupH * 0.16),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: 0.28),
          ],
        ).createShader(
          Rect.fromLTWH(left, baseY - cupH * 0.16, cupW, cupH * 0.16),
        ),
    );
    // Vertical gloss streak down the lit side.
    canvas.drawRect(
      Rect.fromLTWH(
        left + cupW * 0.16,
        rimY + cupH * 0.06,
        cupW * 0.10,
        cupH * 0.80,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.38)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        left + cupW * 0.30,
        rimY + cupH * 0.10,
        cupW * 0.035,
        cupH * 0.62,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.restore();

    // Rim opening: outer lip, inner wall in shadow.
    final rimRect = Rect.fromCenter(
      center: Offset(cx, rimY),
      width: cupW,
      height: cupH * 0.25,
    );
    canvas.drawOval(rimRect, Paint()..color = const Color(0xFFF7E8CE));
    canvas.drawOval(
      rimRect.deflate(w * 0.012),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF6E5A40), Color(0xFFA68F6C)],
        ).createShader(rimRect),
    );

    if (fill > 0.01) {
      _brewCoffee(
        canvas,
        size,
        cx: cx,
        surfaceY: surfaceY,
        surfaceW: surfaceW,
        cupH: cupH,
        fill: fill,
        pour: pour,
      );
    }
    // Front lip highlight over the coffee edge.
    canvas.drawArc(
      rimRect,
      math.pi * 0.08,
      math.pi * 0.84,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.008
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.55),
    );
  }

  /// Coffee surface in perspective: dark body, amber crema with
  /// a slow swirl, a ring of bubbles at the edge and a specular
  /// streak. The surface wobbles gently while pouring and
  /// settles flat during the hold.
  void _brewCoffee(
    Canvas canvas,
    Size size, {
    required double cx,
    required double surfaceY,
    required double surfaceW,
    required double cupH,
    required double fill,
    required double pour,
  }) {
    final w = size.width;
    final wobble = math.sin(t * math.pi * 2 * 5) * 1.6 * pour;
    final rect = Rect.fromCenter(
      center: Offset(cx, surfaceY + wobble * 0.3),
      width: surfaceW,
      height: cupH * 0.23 * (0.62 + 0.38 * fill),
    );
    // Dark coffee body under the crema.
    canvas.drawOval(rect, Paint()..color = const Color(0xFF2A1406));
    // Crema: radial amber, darker at the rim.
    canvas.drawOval(
      rect.deflate(w * 0.006),
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.35),
          colors: const [
            Color(0xFFF2B25C),
            Color(0xFFC47A24),
            Color(0xFF7A3E0E),
            Color(0xFF3D1E05),
          ],
          stops: const [0, 0.45, 0.82, 1],
        ).createShader(rect),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(rect.deflate(w * 0.006)));
    // Slow crema swirl arcs, rotating with the loop.
    for (var i = 0; i < 3; i++) {
      final rr = surfaceW * (0.16 + i * 0.13);
      final start = t * math.pi * 2 * (0.5 + i * 0.22) + i * 2.1;
      canvas.drawArc(
        Rect.fromCenter(
          center: rect.center,
          width: rr * 2,
          height: rr * 0.42,
        ),
        start,
        math.pi * 1.15,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.010
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFFDE0B0).withValues(alpha: 0.30),
      );
    }
    // Specular streak from the lamp.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - surfaceW * 0.22, rect.center.dy - cupH * 0.02),
        width: surfaceW * 0.42,
        height: cupH * 0.045,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.restore();
    // Bubble ring hugging the edge of the surface.
    for (var i = 0; i < 22; i++) {
      final a = (i / 22) * math.pi * 2 + _rand(i, 61) * 0.2;
      final rr = 0.90 + _rand(i, 62) * 0.07;
      final bx = rect.center.dx + math.cos(a) * rect.width / 2 * rr;
      final by = rect.center.dy + math.sin(a) * rect.height / 2 * rr;
      canvas.drawCircle(
        Offset(bx, by),
        w * (0.0035 + _rand(i, 63) * 0.004),
        Paint()
          ..color =
              const Color(0xFFF6C87E).withValues(alpha: 0.55 + fill * 0.3),
      );
    }
    // A few stray bubbles drifting on the crema.
    for (var i = 0; i < 8; i++) {
      final bx = cx + (_rand(i, 64) - 0.5) * surfaceW * 0.7;
      final by = rect.center.dy +
          (_rand(i, 65) - 0.5) * rect.height * 0.55 +
          math.sin(t * math.pi * 2 + i) * 0.8;
      canvas.drawCircle(
        Offset(bx, by),
        w * 0.0032,
        Paint()..color = Colors.white.withValues(alpha: 0.4),
      );
    }
  }

  /// Layered steam: three blurred wisps that curl as they rise,
  /// thickening near the surface and dissolving at the top.
  void _brewSteam(
    Canvas canvas,
    Size size,
    double cx,
    double surfaceY,
    double fill,
  ) {
    final w = size.width;
    final h = size.height;
    final strength = _clamp01((fill - 0.25) / 0.5);
    for (var i = 0; i < 3; i++) {
      final baseX = cx + (i - 1) * w * 0.085;
      final phase = t * math.pi * 2 * 2 + i * 2.2;
      for (var s = 0; s < 6; s++) {
        final f = s / 5;
        final rise = (t * 0.9 + i * 0.33 + f * 0.16) % 1.0;
        final y = surfaceY - h * 0.02 - rise * h * 0.20;
        final x = baseX +
            math.sin(phase + rise * 5.2) * w * 0.028 * rise +
            rise * w * 0.02;
        final fade = math.sin(rise * math.pi);
        canvas.drawCircle(
          Offset(x, y),
          w * (0.016 + rise * 0.034),
          Paint()
            ..color = Colors.white
                .withValues(alpha: 0.10 * fade * strength)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
      }
      // A defined curl line inside the soft plume.
      final sway = math.sin(phase) * w * 0.02;
      canvas.drawPath(
        Path()
          ..moveTo(baseX, surfaceY - h * 0.015)
          ..cubicTo(
            baseX + sway,
            surfaceY - h * 0.08,
            baseX - sway,
            surfaceY - h * 0.14,
            baseX + sway * 0.6,
            surfaceY - h * 0.205,
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.009
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.20 * strength)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
  }

  /// Roasted beans scattered on the table, each with a centre
  /// crease and a waxy highlight.
  void _brewBeans(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const spots = [
      [0.16, 0.775, 0.5],
      [0.235, 0.805, -0.4],
      [0.80, 0.79, 0.9],
      [0.865, 0.82, -0.7],
      [0.13, 0.83, 1.2],
    ];
    for (var i = 0; i < spots.length; i++) {
      final x = w * spots[i][0];
      final y = h * spots[i][1];
      final bw = w * 0.042;
      final bh = bw * 0.72;
      _groundShadow(canvas, Offset(x, y + bh * 0.42), bw * 1.15,
          bh * 0.5, 0.45);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(spots[i][2]);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: bw,
        height: bh,
      );
      canvas.drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: const [
              Color(0xFF8A5426),
              Color(0xFF4E2A0E),
              Color(0xFF2A1406),
            ],
            stops: const [0, 0.6, 1],
          ).createShader(rect),
      );
      // Centre crease.
      canvas.drawPath(
        Path()
          ..moveTo(-bw * 0.42, 0)
          ..quadraticBezierTo(0, bh * 0.16, bw * 0.42, 0),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF1D0D03).withValues(alpha: 0.85),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-bw * 0.18, -bh * 0.2),
          width: bw * 0.4,
          height: bh * 0.3,
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.20)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.restore();
    }
  }


  // ---- Line B ----------------------------------------------------------
  //
  // The train accelerates out of each station, brakes into the
  // next and dwells there with doors lit before moving on. It
  // rests at Harbour, then runs the line back and rests at
  // Lakeside, so the loop never snaps around.

  /// Train position along the line, 0 at Lakeside, 3 at Harbour.
  double _lineTravel(double time) {
    final tt = time % 1.0;
    if (tt < 0.44) return _dwellJourney(tt / 0.44) * 3;
    if (tt < 0.56) return 3;
    if (tt < 0.97) return (1 - _dwellJourney((tt - 0.56) / 0.41)) * 3;
    return 0;
  }

  /// One-way journey 0..1 across three hops. Each hop spends
  /// 68% moving with smooth acceleration and braking, then 32%
  /// dwelling at the station.
  double _dwellJourney(double u) {
    final hop = (u * 3).floor().clamp(0, 2).toInt();
    final local = u * 3 - hop;
    final move = _smooth(local / 0.68);
    return (hop + move) / 3;
  }

  void _lineB(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF0B3B3F), Color(0xFF06272B), Color(0xFF04191D)],
      const Color(0xFF14B8A6),
      seed: 7,
    );
    final w = size.width;
    final h = size.height;
    _lineCity(canvas, size);
    _header(canvas, size, 'Line B', const Color(0xFF5EEAD4));

    const stations = ['Lakeside', 'Old Town', 'Museum', 'Harbour'];
    final x = w * 0.17;
    final ys = [for (var i = 0; i < 4; i++) h * (0.30 + i * 0.175)];
    final travel = _lineTravel(t);
    final trainY = ys.first + (ys.last - ys.first) * (travel / 3);
    // Speed from the travel curve, for vibration and blur cues.
    final speed =
        ((_lineTravel(t + 0.004) - _lineTravel(t - 0.004)).abs() / 0.008)
            .clamp(0.0, 14.0)
            .toDouble();
    final moving = _clamp01(speed / 9);
    final active = travel.round().clamp(0, 3).toInt();
    final dwelling = moving < 0.08;

    _lineTrack(canvas, size, x, ys, trainY);

    // Highlight pill glides with the train between station rows.
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.07, trainY - h * 0.052, w * 0.84, h * 0.104),
      Radius.circular(h * 0.052),
    );
    canvas.drawRRect(
      pill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            const Color(0xFF2DD4BF).withValues(alpha: 0.16),
            Colors.white.withValues(alpha: 0.05),
          ],
        ).createShader(pill.outerRect),
    );
    canvas.drawRRect(
      pill,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF2DD4BF).withValues(alpha: 0.45),
    );

    for (var i = 0; i < 4; i++) {
      _lineStationDot(
        canvas,
        size,
        Offset(x, ys[i]),
        passed: i <= active,
        active: i == active,
        dwelling: dwelling && i == active,
      );
      _text(
        canvas,
        stations[i],
        Offset(w * 0.30, ys[i] - h * 0.014),
        size: w * 0.062,
        color: Colors.white.withValues(alpha: i == active ? 0.98 : 0.55),
        weight: i == active ? FontWeight.w700 : FontWeight.w500,
      );
      // Small status line under the active station name.
      if (i == active) {
        _text(
          canvas,
          dwelling ? 'Now boarding' : 'Next stop',
          Offset(w * 0.30, ys[i] + h * 0.030),
          size: w * 0.034,
          color: const Color(0xFF5EEAD4).withValues(alpha: 0.9),
          weight: FontWeight.w600,
          letterSpacing: 0.6,
        );
      }
    }
    _lineTrain(canvas, size, Offset(x, trainY), moving, dwelling);
    // Low fog drifting across the bottom of the scene.
    for (var i = 0; i < 3; i++) {
      final fx = w * ((0.2 + i * 0.35 + t * 0.05) % 1.2 - 0.1);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(fx, h * (0.90 + i * 0.035)),
          width: w * 0.55,
          height: h * 0.07,
        ),
        Paint()
          ..color = const Color(0xFF99F6E4).withValues(alpha: 0.05)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }
  }

  /// Two layers of night skyline behind the station list, with
  /// lit windows that flicker very slightly.
  void _lineCity(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (var layer = 0; layer < 2; layer++) {
      final baseY = h * (layer == 0 ? 0.98 : 1.0);
      final shade = layer == 0
          ? const Color(0xFF0A3138).withValues(alpha: 0.75)
          : const Color(0xFF051E22).withValues(alpha: 0.9);
      var bx = -w * 0.04;
      var i = 0;
      while (bx < w) {
        final bw = w * (0.09 + _rand(i, 71 + layer) * 0.10);
        final bh = h * (0.16 + _rand(i, 73 + layer) * 0.34) *
            (layer == 0 ? 1.15 : 0.8);
        final top = baseY - bh;
        canvas.drawRect(
          Rect.fromLTWH(bx, top, bw, bh),
          Paint()..color = shade,
        );
        // Rooftop details: water tower, antenna, lit sign.
        if (_rand(i, 75 + layer) > 0.72) {
          canvas.drawRect(
            Rect.fromLTWH(bx + bw * 0.3, top - h * 0.028, bw * 0.4,
                h * 0.028),
            Paint()..color = shade,
          );
        }
        if (_rand(i, 76 + layer) > 0.8) {
          canvas.drawLine(
            Offset(bx + bw * 0.5, top),
            Offset(bx + bw * 0.5, top - h * 0.05),
            Paint()
              ..color = shade
              ..strokeWidth = 2,
          );
          final blink = 0.35 + 0.65 * _clamp01(
              math.sin(t * math.pi * 2 + i * 1.9));
          canvas.drawCircle(
            Offset(bx + bw * 0.5, top - h * 0.052),
            2.2,
            Paint()
              ..color =
                  const Color(0xFFF87171).withValues(alpha: blink),
          );
        }
        // Lit windows in a loose grid.
        final cols = (bw / (w * 0.028)).floor().clamp(1, 6).toInt();
        final rows = (bh / (h * 0.045)).floor().clamp(1, 10).toInt();
        for (var cxi = 0; cxi < cols; cxi++) {
          for (var ryi = 0; ryi < rows; ryi++) {
            final seed = i * 31 + cxi * 7 + ryi * 13 + layer * 101;
            if (_rand(seed, 77) < 0.58) continue;
            final warm = _rand(seed, 78) > 0.35;
            final flicker = 0.85 +
                0.15 * math.sin(t * math.pi * 2 * 3 + seed);
            canvas.drawRect(
              Rect.fromLTWH(
                bx + bw * (0.14 + cxi * 0.72 / cols),
                top + bh * (0.08 + ryi * 0.84 / rows),
                w * 0.011,
                h * 0.014,
              ),
              Paint()
                ..color = (warm
                        ? const Color(0xFFFCD34D)
                        : const Color(0xFFA5F3FC))
                    .withValues(
                  alpha: (layer == 0 ? 0.34 : 0.55) * flicker,
                ),
            );
          }
        }
        bx += bw + w * 0.012;
        i++;
      }
    }
  }

  /// Ballast bed, wooden sleepers, twin steel rails and the
  /// travelled section glowing teal, plus lineside signals.
  void _lineTrack(
    Canvas canvas,
    Size size,
    double x,
    List<double> ys,
    double trainY,
  ) {
    final w = size.width;
    final h = size.height;
    final top = ys.first - h * 0.055;
    final bottom = ys.last + h * 0.055;
    // Ballast strip.
    final bed = RRect.fromRectAndRadius(
      Rect.fromLTRB(x - w * 0.055, top, x + w * 0.055, bottom),
      Radius.circular(w * 0.05),
    );
    canvas.drawRRect(
      bed,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF04181B),
            Color(0xFF0C3338),
            Color(0xFF04181B),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(bed.outerRect),
    );
    // Gravel speckle in the ballast.
    for (var i = 0; i < 70; i++) {
      final gx = x + (_rand(i, 81) - 0.5) * w * 0.09;
      final gy = top + _rand(i, 82) * (bottom - top);
      canvas.drawCircle(
        Offset(gx, gy),
        1.1,
        Paint()
          ..color = Colors.white
              .withValues(alpha: 0.05 + _rand(i, 83) * 0.10),
      );
    }
    // Sleepers.
    final sleeperGap = h * 0.042;
    for (var y = top + sleeperGap * 0.5; y < bottom; y += sleeperGap) {
      final sleeper = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, y),
          width: w * 0.088,
          height: h * 0.016,
        ),
        Radius.circular(h * 0.006),
      );
      canvas.drawRRect(
        sleeper,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [Color(0xFF2A1D12), Color(0xFF4A3420),
                Color(0xFF241708)],
            stops: const [0, 0.5, 1],
          ).createShader(sleeper.outerRect),
      );
    }
    // Twin rails with a metallic sheen.
    for (final dx in [-0.026, 0.026]) {
      canvas.drawLine(
        Offset(x + w * dx, top),
        Offset(x + w * dx, bottom),
        Paint()
          ..color = const Color(0xFF9FB6B8).withValues(alpha: 0.75)
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        Offset(x + w * dx - 0.8, top),
        Offset(x + w * dx - 0.8, bottom),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.5)
          ..strokeWidth = 0.9,
      );
    }
    // Travelled section glow between the rails.
    canvas.drawLine(
      Offset(x, ys.first),
      Offset(x, trainY),
      Paint()
        ..color = const Color(0xFF2DD4BF).withValues(alpha: 0.55)
        ..strokeWidth = w * 0.020
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawLine(
      Offset(x, ys.first),
      Offset(x, trainY),
      Paint()
        ..color = const Color(0xFF5EEAD4)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    // Lineside signals beside each station: green when the
    // train has passed, red ahead of it.
    for (var i = 0; i < ys.length; i++) {
      final sx = x - w * 0.085;
      final sy = ys[i] + h * 0.045;
      canvas.drawLine(
        Offset(sx, sy),
        Offset(sx, sy - h * 0.038),
        Paint()
          ..color = const Color(0xFF6B7F82)
          ..strokeWidth = 2.4,
      );
      final head = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(sx, sy - h * 0.048),
          width: w * 0.026,
          height: h * 0.034,
        ),
        Radius.circular(w * 0.008),
      );
      canvas.drawRRect(head, Paint()..color = const Color(0xFF0A1F22));
      final green = trainY >= ys[i] - 2;
      final lamp = green ? const Color(0xFF34D399) : const Color(0xFFF87171);
      _glowDisc(canvas, Offset(sx, sy - h * 0.048), w * 0.030, lamp, 0.55);
      canvas.drawCircle(
        Offset(sx, sy - h * 0.048),
        w * 0.0075,
        Paint()..color = lamp,
      );
    }
  }

  void _lineStationDot(
    Canvas canvas,
    Size size,
    Offset center, {
    required bool passed,
    required bool active,
    required bool dwelling,
  }) {
    final w = size.width;
    // Expanding pulse ring while the train dwells here.
    if (dwelling) {
      final phase = (t * 4) % 1.0;
      canvas.drawCircle(
        center,
        w * (0.024 + phase * 0.035),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF2DD4BF)
              .withValues(alpha: (1 - phase) * 0.7),
      );
    }
    _glowDisc(
      canvas,
      center,
      w * 0.045,
      const Color(0xFF2DD4BF),
      active ? 0.5 : 0.16,
    );
    canvas.drawCircle(
      center,
      w * 0.021,
      Paint()..color = const Color(0xFF06272B),
    );
    canvas.drawCircle(
      center,
      w * 0.021,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..color = Colors.white.withValues(alpha: passed ? 0.95 : 0.5),
    );
    if (passed && !active) {
      canvas.drawCircle(
        center,
        w * 0.008,
        Paint()..color = const Color(0xFF2DD4BF),
      );
    }
  }

  /// Detailed train front: curved roof, split windshield with a
  /// reflection streak, destination blind, lit doors, headlight
  /// beams thrown down the track and a soft contact shadow. It
  /// vibrates faintly at speed and sits still while dwelling.
  void _lineTrain(
    Canvas canvas,
    Size size,
    Offset center,
    double moving,
    bool dwelling,
  ) {
    final w = size.width;
    final h = size.height;
    final tw = w * 0.115;
    final th = h * 0.115;
    final bob = math.sin(t * math.pi * 2 * 26) * 0.9 * moving;
    final c = center + Offset(0, bob);
    // Headlight beams down the track.
    for (final dx in [-0.30, 0.30]) {
      final lamp = Offset(c.dx + tw * dx, c.dy + th * 0.30);
      final beam = Path()
        ..moveTo(lamp.dx - tw * 0.06, lamp.dy)
        ..lineTo(lamp.dx + tw * 0.06, lamp.dy)
        ..lineTo(lamp.dx + tw * 0.42, lamp.dy + h * 0.13)
        ..lineTo(lamp.dx - tw * 0.42, lamp.dy + h * 0.13)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFDE68A).withValues(alpha: 0.30),
              const Color(0xFFFDE68A).withValues(alpha: 0),
            ],
          ).createShader(beam.getBounds())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    _groundShadow(
      canvas,
      Offset(c.dx, c.dy + th * 0.56),
      tw * 1.25,
      th * 0.22,
      0.45,
    );
    // Pantograph on the roof.
    final panto = Paint()
      ..color = const Color(0xFFB9CBCB).withValues(alpha: 0.85)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(c.dx - tw * 0.22, c.dy - th * 0.50),
      Offset(c.dx, c.dy - th * 0.66),
      panto,
    );
    canvas.drawLine(
      Offset(c.dx + tw * 0.22, c.dy - th * 0.50),
      Offset(c.dx, c.dy - th * 0.66),
      panto,
    );
    canvas.drawLine(
      Offset(c.dx - tw * 0.26, c.dy - th * 0.68),
      Offset(c.dx + tw * 0.26, c.dy - th * 0.68),
      panto,
    );
    // Body shell with a cylindrical sheen.
    final bodyRect = Rect.fromCenter(center: c, width: tw, height: th);
    final body = RRect.fromRectAndCorners(
      bodyRect,
      topLeft: Radius.circular(tw * 0.36),
      topRight: Radius.circular(tw * 0.36),
      bottomLeft: Radius.circular(tw * 0.18),
      bottomRight: Radius.circular(tw * 0.18),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF7FA8A8),
            Color(0xFFF4FBFA),
            Color(0xFFD7E8E6),
            Color(0xFF5E8484),
          ],
          stops: const [0, 0.34, 0.62, 1],
        ).createShader(bodyRect),
    );
    canvas.save();
    canvas.clipRRect(body);
    // Teal waist stripe.
    canvas.drawRect(
      Rect.fromLTWH(
        c.dx - tw / 2,
        c.dy + th * 0.10,
        tw,
        th * 0.13,
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF0F766E),
            Color(0xFF2DD4BF),
            Color(0xFF0F766E),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(bodyRect),
    );
    // Door seams and windows in the lower half; the door
    // windows glow warmer while boarding.
    for (final dx in [-0.27, 0.27]) {
      final door = Rect.fromCenter(
        center: Offset(c.dx + tw * dx, c.dy + th * 0.30),
        width: tw * 0.30,
        height: th * 0.34,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(door, Radius.circular(tw * 0.05)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFF33565A).withValues(alpha: 0.65),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            door.left + tw * 0.045,
            door.top + th * 0.04,
            door.width - tw * 0.09,
            th * 0.15,
          ),
          Radius.circular(tw * 0.04),
        ),
        Paint()
          ..color = (dwelling
                  ? const Color(0xFFFCD34D)
                  : const Color(0xFF164E52))
              .withValues(alpha: dwelling ? 0.92 : 0.9),
      );
    }
    canvas.restore();
    // Destination blind with amber dot-matrix glow.
    final blind = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy - th * 0.40),
        width: tw * 0.62,
        height: th * 0.13,
      ),
      Radius.circular(tw * 0.05),
    );
    canvas.drawRRect(blind, Paint()..color = const Color(0xFF10181A));
    _text(
      canvas,
      'B',
      Offset(c.dx, c.dy - th * 0.40),
      size: th * 0.105,
      color: const Color(0xFFFBBF24),
      weight: FontWeight.w700,
      align: TextAlign.center,
    );
    // Split windshield with glass gradient and reflection.
    for (final dx in [-0.235, 0.235]) {
      final glass = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(c.dx + tw * dx, c.dy - th * 0.17),
          width: tw * 0.40,
          height: th * 0.26,
        ),
        Radius.circular(tw * 0.09),
      );
      canvas.drawRRect(
        glass,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: const [
              Color(0xFF2C5A60),
              Color(0xFF0B2E33),
              Color(0xFF123F45),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(glass.outerRect),
      );
      canvas.save();
      canvas.clipRRect(glass);
      canvas.drawPath(
        Path()
          ..moveTo(glass.left + tw * 0.06, glass.bottom)
          ..lineTo(glass.left + tw * 0.22, glass.top)
          ..lineTo(glass.left + tw * 0.32, glass.top)
          ..lineTo(glass.left + tw * 0.16, glass.bottom)
          ..close(),
        Paint()..color = Colors.white.withValues(alpha: 0.20),
      );
      // Driver silhouette behind the left pane.
      if (dx < 0) {
        canvas.drawCircle(
          Offset(c.dx + tw * dx, c.dy - th * 0.13),
          tw * 0.085,
          Paint()..color = Colors.black.withValues(alpha: 0.55),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(c.dx + tw * dx, c.dy - th * 0.015),
            width: tw * 0.26,
            height: th * 0.13,
          ),
          Paint()..color = Colors.black.withValues(alpha: 0.55),
        );
      }
      canvas.restore();
    }
    // Headlights with glow, plus small red markers.
    for (final dx in [-0.30, 0.30]) {
      final lamp = Offset(c.dx + tw * dx, c.dy + th * 0.30);
      _glowDisc(canvas, lamp, tw * 0.30, const Color(0xFFFDE68A), 0.75);
      canvas.drawCircle(
        lamp,
        tw * 0.085,
        Paint()..color = const Color(0xFFFFF7D6),
      );
      canvas.drawCircle(
        lamp,
        tw * 0.085,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFFB45309).withValues(alpha: 0.7),
      );
    }
    // Bogies peeking under the body.
    for (final dx in [-0.28, 0.28]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(c.dx + tw * dx, c.dy + th * 0.52),
            width: tw * 0.30,
            height: th * 0.09,
          ),
          Radius.circular(th * 0.04),
        ),
        Paint()..color = const Color(0xFF12262A),
      );
    }
  }

  // ---- Calm ------------------------------------------------------------
  //
  // Breath cycle with rest built in: inhale (0-0.38), hold full
  // (0.38-0.52), exhale (0.52-0.90), hold empty (0.90-1). The
  // orb swells and settles like a volume of air, never reversing
  // abruptly.

  void _calm(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF3B1D7A), Color(0xFF241047), Color(0xFF150830)],
      const Color(0xFF8B5CF6),
      seed: 11,
      dustAlpha: 0.5,
    );
    final w = size.width;
    final h = size.height;
    _calmNebula(canvas, size);
    _header(canvas, size, 'Calm', const Color(0xFFC4B5FD));

    final center = Offset(w * 0.5, h * 0.54);
    final double breath;
    final String label;
    if (t < 0.38) {
      breath = _seg(t, 0, 0.38);
      label = 'Inhale';
    } else if (t < 0.52) {
      breath = 1;
      label = 'Hold';
    } else if (t < 0.90) {
      breath = 1 - _seg(t, 0.52, 0.90);
      label = 'Exhale';
    } else {
      breath = 0;
      label = 'Hold';
    }
    // A faint secondary swell, like the chest settling.
    final settle = math.sin(t * math.pi * 2) * 0.012;
    final base = w * 0.155;
    final orbR = base * (0.84 + breath * 0.40 + settle);

    // Soft shadow the orb casts on the ground of the scene.
    _groundShadow(
      canvas,
      Offset(center.dx, center.dy + base * 2.05),
      orbR * 2.5,
      base * 0.42,
      0.30 + breath * 0.12,
    );

    // Concentric aura rings that breathe with the orb.
    for (var i = 3; i >= 1; i--) {
      final r = base * (1.05 + i * 0.46 * (0.45 + breath * 0.75));
      final ringColor = Color.lerp(
        const Color(0xFF7C3AED),
        const Color(0xFF3B82F6),
        i / 3,
      )!;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = ringColor.withValues(alpha: 0.07 + breath * 0.06),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = ringColor.withValues(alpha: 0.20 + breath * 0.18),
      );
    }
    // Ripple rings emitted as the breath turns: they expand and
    // dissolve instead of jumping with the orb.
    for (var i = 0; i < 2; i++) {
      final phase = (t * 1.0 + i * 0.5) % 1.0;
      final r = orbR * (1.05 + phase * 1.5);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2 * (1 - phase) + 0.6
          ..color = const Color(0xFFC4B5FD)
              .withValues(alpha: (1 - phase) * 0.35),
      );
    }
    // Orbit arc with a glowing head, sweeping once per loop.
    final orbitR = base * 2.28;
    final orbitStart = -math.pi / 2 + t * math.pi * 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: orbitR),
      orbitStart,
      math.pi * 0.85,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.45),
    );
    final headAngle = orbitStart + math.pi * 0.85;
    final head = center +
        Offset(math.cos(headAngle), math.sin(headAngle)) * orbitR;
    _glowDisc(canvas, head, w * 0.045, const Color(0xFFC4B5FD), 0.8);
    canvas.drawCircle(head, w * 0.012, Paint()..color = Colors.white);

    _calmParticles(canvas, size, center, base, breath);
    _calmOrb(canvas, size, center, orbR, breath);

    _text(
      canvas,
      label,
      center,
      size: w * 0.052,
      color: const Color(0xFF312E81),
      weight: FontWeight.w700,
      align: TextAlign.center,
      letterSpacing: 0.4,
    );
    // Phase dots under the orb: the current phase is lit.
    final phaseIndex = t < 0.38 ? 0 : (t < 0.52 ? 1 : 2);
    for (var i = 0; i < 3; i++) {
      final dx = (i - 1) * w * 0.055;
      final lit = i == phaseIndex;
      if (lit) {
        _glowDisc(
          canvas,
          Offset(center.dx + dx, h * 0.90),
          w * 0.035,
          const Color(0xFFA78BFA),
          0.7,
        );
      }
      canvas.drawCircle(
        Offset(center.dx + dx, h * 0.90),
        lit ? w * 0.013 : w * 0.009,
        Paint()
          ..color = Colors.white.withValues(alpha: lit ? 0.95 : 0.35),
      );
    }
  }

  /// Blurred nebula clouds behind the orb for depth.
  void _calmNebula(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const blobs = <(double, double, double, int)>[
      (0.22, 0.30, 0.30, 0xFF6D28D9),
      (0.82, 0.36, 0.26, 0xFF2563EB),
      (0.68, 0.78, 0.32, 0xFF7C3AED),
      (0.18, 0.80, 0.24, 0xFF0EA5E9),
    ];
    for (var i = 0; i < blobs.length; i++) {
      final drift = math.sin(t * math.pi * 2 + i * 1.8) * w * 0.012;
      final c = Offset(w * blobs[i].$1 + drift, h * blobs[i].$2);
      final r = w * blobs[i].$3;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Color(blobs[i].$4).withValues(alpha: 0.30),
              Color(blobs[i].$4).withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }
  }

  /// Particles that drift outward on the inhale and settle back
  /// on the exhale, each with a short fading trail.
  void _calmParticles(
    Canvas canvas,
    Size size,
    Offset center,
    double base,
    double breath,
  ) {
    final w = size.width;
    for (var i = 0; i < 26; i++) {
      final angle = _rand(i, 91) * math.pi * 2 +
          t * math.pi * 2 * (0.05 + _rand(i, 92) * 0.08);
      final orbit = base *
          (1.35 + _rand(i, 93) * 1.15) *
          (0.92 + breath * 0.22);
      final pos = center +
          Offset(math.cos(angle), math.sin(angle) * 0.92) * orbit;
      final twinkle = 0.45 + 0.55 * _clamp01(
          math.sin(t * math.pi * 4 + i * 2.7));
      // Trail: two ghost points behind the direction of travel.
      for (var g = 1; g <= 2; g++) {
        final ga = angle - g * 0.05;
        final gp = center +
            Offset(math.cos(ga), math.sin(ga) * 0.92) * orbit;
        canvas.drawCircle(
          gp,
          w * 0.005 * (1 - g * 0.3),
          Paint()
            ..color = const Color(0xFFDDD6FE)
                .withValues(alpha: 0.20 * twinkle / g),
        );
      }
      canvas.drawCircle(
        pos,
        w * (0.004 + _rand(i, 94) * 0.005),
        Paint()
          ..color = const Color(0xFFEDE9FE)
              .withValues(alpha: 0.35 + 0.55 * twinkle),
      );
    }
  }

  /// Volumetric orb: offset radial gradient for a lit sphere,
  /// swirling inner nebula clipped to the disc, specular
  /// highlight, rim light and a breathing outer glow.
  void _calmOrb(
    Canvas canvas,
    Size size,
    Offset center,
    double orbR,
    double breath,
  ) {
    final w = size.width;
    // Outer glow that swells with the breath.
    _glowDisc(
      canvas,
      center,
      orbR * 1.9,
      const Color(0xFFA78BFA),
      0.38 + breath * 0.30,
    );
    // Sphere body: light falls from the upper left.
    canvas.drawCircle(
      center,
      orbR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.42, -0.48),
          radius: 1.25,
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFE9E4FF),
            Color(0xFFC4B5FD),
            Color(0xFF8B5CF6),
            Color(0xFF5B21B6),
          ],
          stops: const [0, 0.34, 0.62, 0.86, 1],
        ).createShader(Rect.fromCircle(center: center, radius: orbR)),
    );
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: orbR)),
    );
    // Inner nebula swirls rotating slowly inside the sphere.
    for (var i = 0; i < 3; i++) {
      final rr = orbR * (0.38 + i * 0.24);
      final start = t * math.pi * 2 * (0.35 - i * 0.08) + i * 2.4;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: rr),
        start,
        math.pi * 1.25,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = orbR * 0.16
          ..strokeCap = StrokeCap.round
          ..color = (i.isEven
                  ? const Color(0xFF7C3AED)
                  : const Color(0xFF38BDF8))
              .withValues(alpha: 0.16)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    // Tiny stars suspended inside the orb.
    for (var i = 0; i < 16; i++) {
      final a = _rand(i, 95) * math.pi * 2 + t * math.pi * 0.4;
      final rr = orbR * (0.25 + _rand(i, 96) * 0.62);
      final p = center + Offset(math.cos(a), math.sin(a)) * rr;
      canvas.drawCircle(
        p,
        w * 0.0035,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }
    // Terminator shading on the lower right.
    canvas.drawCircle(
      center + Offset(orbR * 0.55, orbR * 0.62),
      orbR * 0.95,
      Paint()
        ..color = const Color(0xFF3B1470).withValues(alpha: 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.restore();
    // Specular highlight.
    canvas.save();
    canvas.translate(
      center.dx - orbR * 0.38,
      center.dy - orbR * 0.44,
    );
    canvas.rotate(-0.6);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: orbR * 0.62,
        height: orbR * 0.34,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.restore();
    // Rim light along the lower edge.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: orbR * 0.985),
      math.pi * 0.15,
      math.pi * 0.7,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFDDD6FE)
            .withValues(alpha: 0.35 + breath * 0.35),
    );
  }

  // ---- Fern ------------------------------------------------------------
  //
  // Watering raises the moisture and the fronds unfurl
  // (0.03-0.45), the plant rests in full leaf with a flower and
  // a butterfly (0.45-0.68), then the soil slowly dries and the
  // fronds settle back (0.68-0.96) before resting.

  void _fern(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF14532D), Color(0xFF0B3520), Color(0xFF062114)],
      const Color(0xFF22C55E),
      seed: 13,
    );
    final w = size.width;
    final h = size.height;
    _fernLight(canvas, size);
    _header(canvas, size, 'Fern', const Color(0xFF86EFAC));

    final grow = _riseHoldFall(t, 0.03, 0.45, 0.68, 0.96);
    final moisture = (28 + grow * 54).round();
    final watering = _seg(t, 0.03, 0.09) * (1 - _seg(t, 0.38, 0.46));
    final potCx = w * 0.62;
    final potTop = h * 0.735;
    final soilY = potTop - h * 0.012;

    // Back fronds first, then the pot, then front fronds, so
    // the plant has real depth around the rim.
    _fernFronds(canvas, size, potCx, soilY, grow, back: true);
    _fernPot(canvas, size, potCx, potTop, grow);
    _fernFronds(canvas, size, potCx, soilY, grow, back: false);

    final bloom = _seg(grow, 0.68, 0.95);
    if (bloom > 0.01) {
      _fernFlower(canvas, size, potCx, soilY, bloom);
      _fernButterfly(canvas, size, potCx, soilY, bloom);
    }
    if (watering > 0.01) {
      _fernWater(canvas, size, potCx, soilY, watering);
    }

    // Moisture readout with a small droplet gauge.
    _text(
      canvas,
      '$moisture%',
      Offset(w * 0.07, h * 0.825),
      size: w * 0.115,
      weight: FontWeight.w700,
    );
    _text(
      canvas,
      'Moisture',
      Offset(w * 0.07, h * 0.90),
      size: w * 0.042,
      color: Colors.white.withValues(alpha: 0.65),
    );
    final barRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.07, h * 0.932, w * 0.30, h * 0.014),
      Radius.circular(h * 0.007),
    );
    canvas.drawRRect(
      barRect,
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          w * 0.07,
          h * 0.932,
          w * 0.30 * (moisture / 100),
          h * 0.014,
        ),
        Radius.circular(h * 0.007),
      ),
      Paint()
        ..shader = LinearGradient(
          colors: const [Color(0xFF38BDF8), Color(0xFF4ADE80)],
        ).createShader(barRect.outerRect),
    );
  }

  /// Window light: soft rays, background bokeh and blurred
  /// hanging leaves in the top corners.
  void _fernLight(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < 3; i++) {
      final x = w * (0.34 + i * 0.22);
      final sway = math.sin(t * math.pi * 2 + i) * w * 0.008;
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + w * 0.11, 0)
          ..lineTo(x + w * 0.03 + sway, h * 0.82)
          ..lineTo(x - w * 0.15 + sway, h * 0.82)
          ..close(),
        Paint()
          ..color = const Color(0xFFBBF7D0).withValues(alpha: 0.06)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
    // Bokeh discs floating in the background.
    for (var i = 0; i < 9; i++) {
      final bx = _rand(i, 101) * w;
      final by = h * (0.16 + _rand(i, 102) * 0.55);
      final br = w * (0.025 + _rand(i, 103) * 0.045);
      canvas.drawCircle(
        Offset(bx, by),
        br,
        Paint()
          ..color = const Color(0xFF86EFAC)
              .withValues(alpha: 0.05 + _rand(i, 104) * 0.06)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
    // Out-of-focus leaves hanging into the top corners.
    for (final side in [-1, 1]) {
      for (var i = 0; i < 4; i++) {
        final lx = side < 0 ? w * (0.02 + i * 0.055) : w * (0.98 - i * 0.055);
        final len = h * (0.10 + _rand(i, 105 + side) * 0.09);
        canvas.save();
        canvas.translate(lx, -h * 0.02);
        canvas.rotate(side * (0.25 + i * 0.16));
        canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(w * 0.035, len * 0.5, 0, len)
            ..quadraticBezierTo(-w * 0.035, len * 0.5, 0, 0),
          Paint()
            ..color = const Color(0xFF052E16).withValues(alpha: 0.55)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        canvas.restore();
      }
    }
  }

  /// A fan of fern fronds. Each frond is a curved stem carrying
  /// pairs of tapered leaflets with a centre vein; leaflets are
  /// longest mid-frond and shrink to the tip, and the whole
  /// frond sways gently and unfurls as [grow] rises.
  void _fernFronds(
    Canvas canvas,
    Size size,
    double cx,
    double soilY,
    double grow, {
    required bool back,
  }) {
    final w = size.width;
    final h = size.height;
    // Frond table: lean angle, length, stagger, layer.
    const fronds = <(double, double, double, bool)>[
      (-0.95, 0.34, 0.10, true),
      (-0.55, 0.44, 0.02, true),
      (-0.18, 0.50, 0.00, true),
      (0.22, 0.47, 0.05, true),
      (0.62, 0.40, 0.12, true),
      (0.98, 0.30, 0.18, true),
      (-0.72, 0.36, 0.16, false),
      (0.05, 0.42, 0.08, false),
      (0.80, 0.33, 0.22, false),
    ];
    for (var f = 0; f < fronds.length; f++) {
      final (lean, lenF, stagger, isBack) = fronds[f];
      if (isBack != back) continue;
      final local = _seg(grow, stagger, stagger + 0.55);
      if (local <= 0.01) continue;
      final sway = math.sin(t * math.pi * 2 * 1.5 + f * 1.3) * 0.022;
      final angle = lean * (0.55 + local * 0.45) + sway;
      final len = h * lenF * (0.35 + local * 0.65);
      // Quadratic stem: base, control (arched), tip drooping
      // outward under its own weight as it grows.
      final base = Offset(cx + math.sin(angle) * w * 0.02, soilY);
      final tip = base +
          Offset(
            math.sin(angle) * len,
            -math.cos(angle) * len + len * 0.16 * local,
          );
      final control = base +
          Offset(
            math.sin(angle) * len * 0.32,
            -math.cos(angle) * len * 0.72,
          );
      Offset pointAt(double s) {
        final a = (1 - s) * (1 - s);
        final b = 2 * (1 - s) * s;
        final c = s * s;
        return Offset(
          a * base.dx + b * control.dx + c * tip.dx,
          a * base.dy + b * control.dy + c * tip.dy,
        );
      }

      // Stem.
      final stem = Path()..moveTo(base.dx, base.dy);
      for (var s = 0.05; s <= 1.001; s += 0.05) {
        final p = pointAt(s.clamp(0.0, 1.0).toDouble());
        stem.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        stem,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.0085
          ..strokeCap = StrokeCap.round
          ..color = Color.lerp(
            const Color(0xFF166534),
            const Color(0xFF4ADE80),
            local * 0.7,
          )!,
      );
      // Leaflet pairs along the stem.
      const pairs = 13;
      for (var i = 1; i <= pairs; i++) {
        final s = i / (pairs + 0.5);
        final p = pointAt(s);
        final ahead = pointAt((s + 0.04).clamp(0.0, 1.0).toDouble());
        final tangent = math.atan2(ahead.dy - p.dy, ahead.dx - p.dx);
        // Leaflets unfurl from the base outward as it grows.
        final unfurl = _seg(local, s * 0.55, s * 0.55 + 0.4);
        if (unfurl <= 0.01) continue;
        final profile = math.sin(math.pi * (0.12 + s * 0.80));
        final leafLen = w * 0.105 * profile * unfurl *
            (back ? 0.92 : 1.0);
        for (final side in [-1, 1]) {
          final leafAngle = tangent + side * (1.05 - s * 0.25);
          final leafTip = p +
              Offset(
                math.cos(leafAngle) * leafLen,
                math.sin(leafAngle) * leafLen + leafLen * 0.18,
              );
          final mid = Offset(
            (p.dx + leafTip.dx) / 2,
            (p.dy + leafTip.dy) / 2,
          );
          final perp = Offset(
            -math.sin(leafAngle),
            math.cos(leafAngle),
          );
          final halfWidth = leafLen * 0.16;
          final leaf = Path()
            ..moveTo(p.dx, p.dy)
            ..quadraticBezierTo(
              mid.dx + perp.dx * halfWidth,
              mid.dy + perp.dy * halfWidth,
              leafTip.dx,
              leafTip.dy,
            )
            ..quadraticBezierTo(
              mid.dx - perp.dx * halfWidth,
              mid.dy - perp.dy * halfWidth,
              p.dx,
              p.dy,
            )
            ..close();
          final shade = Color.lerp(
            const Color(0xFF15803D),
            const Color(0xFF86EFAC),
            0.25 + s * 0.55 + (side > 0 ? 0.12 : 0),
          )!;
          canvas.drawPath(
            leaf,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  shade.withValues(alpha: back ? 0.88 : 1.0),
                  Color.lerp(shade, const Color(0xFFDCFCE7), 0.35)!,
                ],
              ).createShader(leaf.getBounds()),
          );
          // Centre vein.
          canvas.drawLine(
            p,
            leafTip,
            Paint()
              ..color = const Color(0xFF14532D).withValues(alpha: 0.45)
              ..strokeWidth = 1.0,
          );
        }
      }
      // Young fronds end in a tight fiddlehead curl.
      if (local < 0.85) {
        final curlR = w * 0.020 * (1 - local * 0.6);
        canvas.drawArc(
          Rect.fromCircle(center: tip, radius: curlR),
          angle,
          math.pi * 1.7,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.007
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF4ADE80),
        );
      }
    }
  }

  /// Terracotta pot with a rolled rim, speckled clay texture,
  /// shaded sides, dark moist soil with granules and a saucer.
  void _fernPot(
    Canvas canvas,
    Size size,
    double cx,
    double potTop,
    double grow,
  ) {
    final w = size.width;
    final h = size.height;
    final potBottom = h * 0.915;
    _groundShadow(
      canvas,
      Offset(cx, potBottom + h * 0.035),
      w * 0.34,
      h * 0.045,
      0.5,
    );
    // Saucer.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, potBottom + h * 0.022),
        width: w * 0.30,
        height: h * 0.045,
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF9A4A28),
            Color(0xFFE0784A),
            Color(0xFF7C3A1E),
          ],
          stops: const [0, 0.42, 1],
        ).createShader(
          Rect.fromCenter(
            center: Offset(cx, potBottom + h * 0.022),
            width: w * 0.30,
            height: h * 0.045,
          ),
        ),
    );
    // Body: tapered trapezoid with cylindrical shading.
    final body = Path()
      ..moveTo(cx - w * 0.115, potTop)
      ..lineTo(cx + w * 0.115, potTop)
      ..lineTo(cx + w * 0.088, potBottom)
      ..quadraticBezierTo(
        cx,
        potBottom + h * 0.012,
        cx - w * 0.088,
        potBottom,
      )
      ..close();
    final bodyRect = Rect.fromLTRB(
      cx - w * 0.115,
      potTop,
      cx + w * 0.115,
      potBottom,
    );
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF8A3F20),
            Color(0xFFE88A5C),
            Color(0xFFD96F42),
            Color(0xFFA34E2A),
            Color(0xFF6E3319),
          ],
          stops: const [0, 0.30, 0.52, 0.82, 1],
        ).createShader(bodyRect),
    );
    canvas.save();
    canvas.clipPath(body);
    // Clay speckle and horizontal throwing rings.
    for (var i = 0; i < 90; i++) {
      final sx = cx + (_rand(i, 111) - 0.5) * w * 0.21;
      final sy = potTop + _rand(i, 112) * (potBottom - potTop);
      canvas.drawCircle(
        Offset(sx, sy),
        0.9 + _rand(i, 113) * 1.1,
        Paint()
          ..color = (i.isEven ? Colors.white : Colors.black)
              .withValues(alpha: 0.05 + _rand(i, 114) * 0.08),
      );
    }
    for (var i = 1; i <= 3; i++) {
      final y = potTop + (potBottom - potTop) * i / 4;
      canvas.drawLine(
        Offset(cx - w * 0.12, y),
        Offset(cx + w * 0.12, y),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.10)
          ..strokeWidth = 2,
      );
      canvas.drawLine(
        Offset(cx - w * 0.12, y + 2),
        Offset(cx + w * 0.12, y + 2),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.08)
          ..strokeWidth = 1.4,
      );
    }
    // Damp band creeping up from the base as moisture rises.
    final dampH = (potBottom - potTop) * 0.45 * grow;
    canvas.drawRect(
      Rect.fromLTRB(cx - w * 0.12, potBottom - dampH, cx + w * 0.12,
          potBottom + h * 0.02),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF5C2A12).withValues(alpha: 0),
            const Color(0xFF5C2A12).withValues(alpha: 0.45 * grow),
          ],
        ).createShader(
          Rect.fromLTRB(
            cx - w * 0.12,
            potBottom - dampH,
            cx + w * 0.12,
            potBottom,
          ),
        ),
    );
    // Gloss streak on the lit side.
    canvas.drawRect(
      Rect.fromLTWH(
        cx - w * 0.075,
        potTop + h * 0.02,
        w * 0.028,
        potBottom - potTop - h * 0.04,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.restore();
    // Rolled rim band.
    final rim = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        cx - w * 0.132,
        potTop - h * 0.030,
        w * 0.264,
        h * 0.046,
      ),
      Radius.circular(h * 0.014),
    );
    canvas.drawRRect(
      rim,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF9A4A28),
            Color(0xFFF09A6B),
            Color(0xFFDE7A4C),
            Color(0xFF7C3A1E),
          ],
          stops: const [0, 0.32, 0.62, 1],
        ).createShader(rim.outerRect),
    );
    canvas.drawLine(
      Offset(cx - w * 0.125, potTop - h * 0.027),
      Offset(cx + w * 0.125, potTop - h * 0.027),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 1.6,
    );
    // Soil surface inside the rim: darker and glossier as the
    // moisture climbs, with granules and tiny pebbles.
    final soilRect = Rect.fromCenter(
      center: Offset(cx, potTop - h * 0.028),
      width: w * 0.235,
      height: h * 0.034,
    );
    canvas.drawOval(
      soilRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [
            Color.lerp(
              const Color(0xFF5B4632),
              const Color(0xFF2E1D10),
              grow,
            )!,
            Color.lerp(
              const Color(0xFF3A2A1A),
              const Color(0xFF170D05),
              grow,
            )!,
          ],
        ).createShader(soilRect),
    );
    for (var i = 0; i < 46; i++) {
      final a = _rand(i, 115) * math.pi * 2;
      final rr = math.sqrt(_rand(i, 116)) * 0.92;
      final gx = soilRect.center.dx + math.cos(a) * soilRect.width / 2 * rr;
      final gy =
          soilRect.center.dy + math.sin(a) * soilRect.height / 2 * rr;
      canvas.drawCircle(
        Offset(gx, gy),
        1.0 + _rand(i, 117) * 1.8,
        Paint()
          ..color = Color.lerp(
            const Color(0xFF8A6F4D),
            const Color(0xFF4A3520),
            _rand(i, 118),
          )!
              .withValues(alpha: 0.9),
      );
    }
    if (grow > 0.4) {
      // Wet sheen on the soil.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx - w * 0.04, soilRect.center.dy - h * 0.004),
          width: w * 0.13,
          height: h * 0.016,
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.14 * grow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
  }

  /// Falling droplets with highlights, splash crowns and ripple
  /// rings where they land on the soil.
  void _fernWater(
    Canvas canvas,
    Size size,
    double cx,
    double soilY,
    double watering,
  ) {
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < 5; i++) {
      final phase = (t * 2.6 + _rand(i, 121)) % 1.0;
      final dx = cx + (_rand(i, 122) - 0.5) * w * 0.30;
      final startY = h * 0.20;
      // Gravity: the droplet accelerates as it falls.
      final y = startY + phase * phase * (soilY - startY);
      final stretch = 1 + phase * 0.7;
      final dropW = w * 0.013;
      final dropH = w * 0.020 * stretch;
      final drop = Path()
        ..moveTo(dx, y - dropH)
        ..quadraticBezierTo(dx - dropW, y - dropH * 0.1, dx - dropW * 0.8,
            y + dropH * 0.35)
        ..quadraticBezierTo(dx, y + dropH * 0.75, dx + dropW * 0.8,
            y + dropH * 0.35)
        ..quadraticBezierTo(dx + dropW, y - dropH * 0.1, dx, y - dropH)
        ..close();
      canvas.drawPath(
        drop,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.3),
            colors: [
              const Color(0xFFE0F2FE).withValues(alpha: 0.95 * watering),
              const Color(0xFF38BDF8).withValues(alpha: 0.85 * watering),
              const Color(0xFF0369A1).withValues(alpha: 0.9 * watering),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(drop.getBounds()),
      );
      canvas.drawCircle(
        Offset(dx - dropW * 0.32, y - dropH * 0.05),
        w * 0.0032,
        Paint()..color = Colors.white.withValues(alpha: 0.9 * watering),
      );
      // Splash when the droplet lands.
      if (phase > 0.86) {
        final splash = (phase - 0.86) / 0.14;
        for (var sIdx = 0; sIdx < 5; sIdx++) {
          final dir = (sIdx - 2) / 2;
          final sx = dx + dir * splash * w * 0.035;
          final sy = soilY - math.sin(splash * math.pi) * h * 0.020;
          canvas.drawCircle(
            Offset(sx, sy),
            w * 0.0035 * (1 - splash * 0.4),
            Paint()
              ..color = const Color(0xFF7DD3FC)
                  .withValues(alpha: 0.85 * watering),
          );
        }
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(dx, soilY),
            width: w * (0.02 + splash * 0.07),
            height: h * (0.006 + splash * 0.014),
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = const Color(0xFFBAE6FD)
                .withValues(alpha: (1 - splash) * 0.6 * watering),
        );
      }
    }
  }

  /// A small blossom cluster on its own stem at full growth:
  /// layered petals with vein shading and a dotted centre.
  void _fernFlower(
    Canvas canvas,
    Size size,
    double cx,
    double soilY,
    double bloom,
  ) {
    final w = size.width;
    final h = size.height;
    final sway = math.sin(t * math.pi * 2 * 1.5 + 0.8) * w * 0.008;
    final head = Offset(
      cx + w * 0.155 + sway,
      soilY - h * 0.30 * bloom,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx + w * 0.03, soilY)
        ..quadraticBezierTo(
          cx + w * 0.10,
          soilY - h * 0.16 * bloom,
          head.dx,
          head.dy,
        ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.007
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF22C55E),
    );
    // Two buds beside the open flower.
    for (final bud in [0.55, 0.8]) {
      final bp = Offset(
        head.dx + w * 0.045 * bud,
        head.dy + h * 0.045 * bud,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: bp,
          width: w * 0.026 * bloom,
          height: w * 0.036 * bloom,
        ),
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.4),
            colors: const [Color(0xFFFBCFE8), Color(0xFFDB2777)],
          ).createShader(
            Rect.fromCenter(
              center: bp,
              width: w * 0.026,
              height: w * 0.036,
            ),
          ),
      );
    }
    // Petals: back layer deeper pink, front layer pale.
    for (var layer = 0; layer < 2; layer++) {
      final petals = layer == 0 ? 6 : 5;
      final petalLen = w * (layer == 0 ? 0.052 : 0.042) * bloom;
      for (var i = 0; i < petals; i++) {
        final a = (i / petals) * math.pi * 2 + layer * 0.5 +
            math.sin(t * math.pi * 2) * 0.04;
        canvas.save();
        canvas.translate(head.dx, head.dy);
        canvas.rotate(a);
        final petalRect = Rect.fromLTWH(
          petalLen * 0.12,
          -petalLen * 0.34,
          petalLen,
          petalLen * 0.68,
        );
        canvas.drawOval(
          petalRect,
          Paint()
            ..shader = LinearGradient(
              colors: layer == 0
                  ? const [Color(0xFFF472B6), Color(0xFFFBCFE8)]
                  : const [Color(0xFFF9A8D4), Color(0xFFFDF2F8)],
            ).createShader(petalRect),
        );
        canvas.drawLine(
          Offset(petalLen * 0.18, 0),
          Offset(petalLen * 1.02, 0),
          Paint()
            ..color = const Color(0xFFDB2777).withValues(alpha: 0.35)
            ..strokeWidth = 1.1,
        );
        canvas.restore();
      }
    }
    // Golden centre with pollen dots.
    _glowDisc(canvas, head, w * 0.045 * bloom,
        const Color(0xFFFBBF24), 0.55);
    canvas.drawCircle(
      head,
      w * 0.016 * bloom,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          colors: const [Color(0xFFFDE68A), Color(0xFFF59E0B)],
        ).createShader(
          Rect.fromCircle(center: head, radius: w * 0.016),
        ),
    );
    for (var i = 0; i < 7; i++) {
      final a = _rand(i, 131) * math.pi * 2;
      final rr = w * 0.010 * bloom * _rand(i, 132);
      canvas.drawCircle(
        head + Offset(math.cos(a), math.sin(a)) * rr,
        w * 0.0028,
        Paint()..color = const Color(0xFFB45309),
      );
    }
  }

  /// Butterfly with two wing pairs, spots, a segmented body and
  /// antennae, fluttering around the flower on a bobbing path.
  void _fernButterfly(
    Canvas canvas,
    Size size,
    double cx,
    double soilY,
    double bloom,
  ) {
    final w = size.width;
    final h = size.height;
    final orbit = t * math.pi * 2;
    final bx = cx - w * 0.16 + math.sin(orbit * 0.9) * w * 0.045;
    final by = soilY - h * 0.34 * bloom +
        math.sin(orbit * 2.3) * h * 0.022;
    final flap = math.sin(t * math.pi * 2 * 7) * 0.5 + 0.5;
    final wingScale = (0.35 + flap * 0.65) * bloom;
    // Soft shadow on the leaves below.
    _groundShadow(
      canvas,
      Offset(bx + w * 0.02, by + h * 0.10),
      w * 0.11 * bloom,
      h * 0.02,
      0.25,
    );
    canvas.save();
    canvas.translate(bx, by);
    canvas.rotate(math.sin(orbit * 0.9) * 0.18);
    for (final side in [-1, 1]) {
      canvas.save();
      canvas.scale(side * wingScale, bloom);
      // Forewing.
      final fore = Path()
        ..moveTo(0, 0)
        ..cubicTo(
          w * 0.030,
          -w * 0.055,
          w * 0.075,
          -w * 0.062,
          w * 0.082,
          -w * 0.030,
        )
        ..cubicTo(
          w * 0.086,
          -w * 0.004,
          w * 0.040,
          w * 0.010,
          0,
          w * 0.006,
        )
        ..close();
      canvas.drawPath(
        fore,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [
              Color(0xFFF59E0B),
              Color(0xFFFBBF24),
              Color(0xFFFDE68A),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(fore.getBounds()),
      );
      // Hindwing.
      final hind = Path()
        ..moveTo(0, w * 0.006)
        ..cubicTo(
          w * 0.045,
          w * 0.012,
          w * 0.068,
          w * 0.038,
          w * 0.052,
          w * 0.058,
        )
        ..cubicTo(
          w * 0.038,
          w * 0.072,
          w * 0.010,
          w * 0.045,
          0,
          w * 0.020,
        )
        ..close();
      canvas.drawPath(
        hind,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [Color(0xFFD97706), Color(0xFFF59E0B)],
          ).createShader(hind.getBounds()),
      );
      // Wing veins and spots.
      final vein = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0xFF92400E).withValues(alpha: 0.45);
      canvas.drawLine(Offset.zero, Offset(w * 0.078, -w * 0.034), vein);
      canvas.drawLine(
        Offset(0, w * 0.006),
        Offset(w * 0.050, w * 0.052),
        vein,
      );
      canvas.drawCircle(
        Offset(w * 0.058, -w * 0.034),
        w * 0.009,
        Paint()..color = const Color(0xFF7C2D12).withValues(alpha: 0.8),
      );
      canvas.drawCircle(
        Offset(w * 0.058, -w * 0.034),
        w * 0.004,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        Offset(w * 0.038, w * 0.040),
        w * 0.006,
        Paint()..color = const Color(0xFF7C2D12).withValues(alpha: 0.7),
      );
      canvas.restore();
    }
    // Segmented body, head and antennae.
    for (var i = 0; i < 4; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, w * (0.004 + i * 0.013) * bloom),
          width: w * (0.016 - i * 0.002) * bloom,
          height: w * 0.016 * bloom,
        ),
        Paint()..color = const Color(0xFF451A03),
      );
    }
    canvas.drawCircle(
      Offset(0, -w * 0.012 * bloom),
      w * 0.010 * bloom,
      Paint()..color = const Color(0xFF451A03),
    );
    for (final side in [-1, 1]) {
      final tipA = Offset(
        side * w * 0.030 * bloom,
        -w * 0.042 * bloom,
      );
      canvas.drawPath(
        Path()
          ..moveTo(0, -w * 0.016 * bloom)
          ..quadraticBezierTo(
            side * w * 0.018 * bloom,
            -w * 0.036 * bloom,
            tipA.dx,
            tipA.dy,
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF451A03),
      );
      canvas.drawCircle(
        tipA,
        w * 0.004 * bloom,
        Paint()..color = const Color(0xFFF59E0B),
      );
    }
    canvas.restore();
  }

  // ---- Tempo -----------------------------------------------------------
  //
  // A wooden pyramid metronome under a spotlight. The needle
  // swings with true pendulum motion (fast through the centre,
  // lingering at the extremes), leaves motion-blur ghosts at
  // speed, and each beat at 120 BPM fires a pulse that decays
  // like a struck bell.

  /// Needle angle at loop time [time]: one full swing per
  /// second, so extremes land on every 0.5 s beat.
  double _tempoAngle(double time) {
    return -math.pi / 2 + math.sin(time * math.pi * 2 * 8) * 0.60;
  }

  void _tempo(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF7F1D1D), Color(0xFF4C0E12), Color(0xFF2A0608)],
      const Color(0xFFEF4444),
      seed: 17,
    );
    final w = size.width;
    final h = size.height;
    _tempoStage(canvas, size);
    _header(canvas, size, 'Tempo', const Color(0xFFFCA5A5));

    final pivot = Offset(w * 0.5, h * 0.72);
    final radius = w * 0.40;
    // Beat pulse: flashes at each extreme, decays exponentially.
    final beatPhase = (t * 16 + 0.5) % 1.0;
    final pulse = math.exp(-beatPhase * 5.5);
    final beatIndex = (t * 16 + 0.5).floor() % 5;

    _tempoBody(canvas, size, pivot, radius);
    _tempoScale(canvas, size, pivot, radius, beatIndex, pulse);

    // Motion-blur ghosts trail the needle, stronger at speed.
    final speed = math.cos(t * math.pi * 2 * 8).abs();
    for (var g = 4; g >= 1; g--) {
      final ghostAngle = _tempoAngle(t - g * 0.0035);
      _tempoNeedle(
        canvas,
        size,
        pivot,
        radius,
        ghostAngle,
        alpha: 0.16 * speed * (1 - g / 5),
        ghost: true,
      );
    }
    _tempoNeedle(canvas, size, pivot, radius, _tempoAngle(t),
        alpha: 1, ghost: false);

    // Expanding beat ring from the bob at each extreme.
    final bobAngle = _tempoAngle(t);
    final bob = pivot +
        Offset(math.cos(bobAngle), math.sin(bobAngle)) * radius * 0.70;
    if (pulse > 0.04) {
      canvas.drawCircle(
        bob,
        w * (0.05 + (1 - pulse) * 0.09),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * pulse + 0.6
          ..color = const Color(0xFFFCA5A5)
              .withValues(alpha: pulse * 0.65),
      );
      _glowDisc(canvas, bob, w * 0.13, const Color(0xFFF87171),
          0.35 + pulse * 0.45);
    }
    _tempoDisc(canvas, size, pivot, pulse);
  }

  /// Wood-panel backdrop, spotlight cone with dust, and the
  /// floor the metronome stands on.
  void _tempoStage(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Vertical wood planks behind the instrument.
    for (var i = 0; i < 6; i++) {
      final x = w * i / 6;
      canvas.drawRect(
        Rect.fromLTWH(x, 0, w / 6, h),
        Paint()
          ..color = (i.isEven
                  ? const Color(0xFF5C1214)
                  : const Color(0xFF4A0D10))
              .withValues(alpha: 0.55),
      );
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, h),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.30)
          ..strokeWidth = 1.4,
      );
    }
    for (var i = 0; i < 22; i++) {
      final x = _rand(i, 141) * w;
      final y = _rand(i, 142) * h * 0.8;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + (_rand(i, 143) - 0.5) * 6, y + h * 0.10),
        Paint()
          ..color = const Color(0xFFB45309)
              .withValues(alpha: 0.05 + _rand(i, 144) * 0.07)
          ..strokeWidth = 1.1,
      );
    }
    // Spotlight cone from above.
    final cone = Path()
      ..moveTo(w * 0.40, 0)
      ..lineTo(w * 0.60, 0)
      ..lineTo(w * 0.92, h * 0.94)
      ..lineTo(w * 0.08, h * 0.94)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFFDE68A).withValues(alpha: 0.13),
            const Color(0xFFFDE68A).withValues(alpha: 0.015),
          ],
        ).createShader(cone.getBounds())
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    // Floor line and warm pool.
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.925, w, h * 0.075),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF3A0A0C), Color(0xFF1D0405)],
        ).createShader(Rect.fromLTWH(0, h * 0.925, w, h * 0.075)),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.935),
        width: w * 0.80,
        height: h * 0.07,
      ),
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF59E0B).withValues(alpha: 0.16),
            const Color(0xFFF59E0B).withValues(alpha: 0),
          ],
        ).createShader(
          Rect.fromCenter(
            center: Offset(w * 0.5, h * 0.935),
            width: w * 0.80,
            height: h * 0.07,
          ),
        ),
    );
  }

  /// Pyramid wooden body with bevelled edges, a recessed face
  /// panel, brass corner screws and a base plinth.
  void _tempoBody(
    Canvas canvas,
    Size size,
    Offset pivot,
    double radius,
  ) {
    final w = size.width;
    final h = size.height;
    _groundShadow(
      canvas,
      Offset(pivot.dx, h * 0.928),
      w * 0.62,
      h * 0.04,
      0.55,
    );
    final topY = pivot.dy - radius * 1.02;
    final baseY = h * 0.918;
    final body = Path()
      ..moveTo(pivot.dx - w * 0.115, topY)
      ..lineTo(pivot.dx + w * 0.115, topY)
      ..lineTo(pivot.dx + w * 0.27, baseY)
      ..lineTo(pivot.dx - w * 0.27, baseY)
      ..close();
    final bodyRect = body.getBounds();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF3A1408),
            Color(0xFF8A4A1E),
            Color(0xFF6E3410),
            Color(0xFF2A0E04),
          ],
          stops: const [0, 0.34, 0.62, 1],
        ).createShader(bodyRect),
    );
    canvas.save();
    canvas.clipPath(body);
    // Wood grain running down the pyramid.
    for (var i = 0; i < 30; i++) {
      final gx = pivot.dx + (_rand(i, 151) - 0.5) * w * 0.48;
      canvas.drawPath(
        Path()
          ..moveTo(gx, topY)
          ..quadraticBezierTo(
            gx + (_rand(i, 152) - 0.5) * w * 0.05,
            (topY + baseY) / 2,
            gx + (gx - pivot.dx) * 0.35,
            baseY,
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = (i.isEven
                  ? const Color(0xFFB45309)
                  : const Color(0xFF2A0E04))
              .withValues(alpha: 0.16 + _rand(i, 153) * 0.14),
      );
    }
    // Recessed face panel.
    final panel = Path()
      ..moveTo(pivot.dx - w * 0.085, topY + h * 0.022)
      ..lineTo(pivot.dx + w * 0.085, topY + h * 0.022)
      ..lineTo(pivot.dx + w * 0.225, baseY - h * 0.018)
      ..lineTo(pivot.dx - w * 0.225, baseY - h * 0.018)
      ..close();
    canvas.drawPath(
      panel,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF2A0E04), Color(0xFF471A08)],
        ).createShader(panel.getBounds()),
    );
    canvas.drawPath(
      panel,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.28),
    );
    canvas.restore();
    // Bevel highlights on the pyramid edges.
    canvas.drawLine(
      Offset(pivot.dx - w * 0.115, topY),
      Offset(pivot.dx - w * 0.27, baseY),
      Paint()
        ..color = const Color(0xFFFBBF24).withValues(alpha: 0.35)
        ..strokeWidth = 2,
    );
    canvas.drawLine(
      Offset(pivot.dx - w * 0.115, topY),
      Offset(pivot.dx + w * 0.115, topY),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.30)
        ..strokeWidth = 2,
    );
    // Base plinth with brass feet.
    final plinth = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(pivot.dx, baseY + h * 0.010),
        width: w * 0.58,
        height: h * 0.030,
      ),
      Radius.circular(h * 0.010),
    );
    canvas.drawRRect(
      plinth,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF6E3410), Color(0xFF2A0E04)],
        ).createShader(plinth.outerRect),
    );
    for (final dx in [-0.24, 0.24]) {
      canvas.drawCircle(
        Offset(pivot.dx + w * dx, baseY + h * 0.028),
        w * 0.012,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: const [Color(0xFFFDE68A), Color(0xFFB45309)],
          ).createShader(
            Rect.fromCircle(
              center: Offset(pivot.dx + w * dx, baseY + h * 0.028),
              radius: w * 0.012,
            ),
          ),
      );
    }
  }

  /// Engraved brass scale arc: major and minor ticks, tempo
  /// numbers, and five beat lamps that light in sequence.
  void _tempoScale(
    Canvas canvas,
    Size size,
    Offset pivot,
    double radius,
    int beatIndex,
    double pulse,
  ) {
    final w = size.width;
    // Brass arc plate, spanning only the needle's swing.
    const arcStart = -math.pi / 2 - 0.72;
    const arcSweep = 1.44;
    canvas.drawArc(
      Rect.fromCircle(center: pivot, radius: radius),
      arcStart,
      arcSweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.030
        ..color = const Color(0xFF92400E).withValues(alpha: 0.55),
    );
    canvas.drawArc(
      Rect.fromCircle(center: pivot, radius: radius),
      arcStart,
      arcSweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFFBBF24).withValues(alpha: 0.65),
    );
    const labels = ['40', '60', '80', '100', '120'];
    for (var i = 0; i <= 24; i++) {
      final a = arcStart + (i / 24) * arcSweep;
      final dir = Offset(math.cos(a), math.sin(a));
      final major = i % 6 == 0;
      canvas.drawLine(
        pivot + dir * (radius * (major ? 0.895 : 0.935)),
        pivot + dir * radius,
        Paint()
          ..color = Colors.white
              .withValues(alpha: major ? 0.85 : 0.45)
          ..strokeWidth = major ? 2.6 : 1.5
          ..strokeCap = StrokeCap.round,
      );
      if (major) {
        final labelPos = pivot + dir * (radius * 0.815);
        _text(
          canvas,
          labels[i ~/ 6],
          labelPos,
          size: w * 0.030,
          color: const Color(0xFFFDE68A).withValues(alpha: 0.85),
          weight: FontWeight.w600,
          align: TextAlign.center,
        );
      }
    }
    // Beat lamps along the outside of the arc.
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + (i / 4 - 0.5) * 1.24;
      final c = pivot +
          Offset(math.cos(a), math.sin(a)) * radius * 1.13;
      final lit = beatIndex == i;
      final glow = lit ? pulse : 0.0;
      if (glow > 0.03) {
        _glowDisc(canvas, c, w * 0.055, const Color(0xFFF87171),
            0.75 * glow);
      }
      canvas.drawCircle(
        c,
        w * (0.016 + glow * 0.008),
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: [
              Color.lerp(
                const Color(0xFF7F1D1D),
                const Color(0xFFFECACA),
                glow,
              )!,
              Color.lerp(
                const Color(0xFF450A0A),
                const Color(0xFFEF4444),
                glow,
              )!,
            ],
          ).createShader(Rect.fromCircle(center: c, radius: w * 0.024)),
      );
    }
  }

  /// Tapered steel needle with a sliding brass bob: shaded
  /// weight, centre screw and a counterweight below the pivot.
  /// Ghost copies are drawn translucent for motion blur.
  void _tempoNeedle(
    Canvas canvas,
    Size size,
    Offset pivot,
    double radius,
    double angle, {
    required double alpha,
    required bool ghost,
  }) {
    if (alpha <= 0.01) return;
    final w = size.width;
    final h = size.height;
    final dir = Offset(math.cos(angle), math.sin(angle));
    final perp = Offset(-dir.dy, dir.dx);
    final tip = pivot + dir * radius * 1.02;
    final tail = pivot - dir * radius * 0.16;
    // Tapered needle blade.
    final blade = Path()
      ..moveTo(tail.dx + perp.dx * w * 0.006,
          tail.dy + perp.dy * w * 0.006)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(tail.dx - perp.dx * w * 0.006,
          tail.dy - perp.dy * w * 0.006)
      ..close();
    canvas.drawPath(
      blade,
      Paint()
        ..color = (ghost ? const Color(0xFFFCA5A5) : Colors.white)
            .withValues(alpha: alpha * (ghost ? 0.8 : 0.96)),
    );
    if (!ghost) {
      // Steel sheen along one edge of the blade.
      canvas.drawLine(
        pivot + perp * w * 0.003,
        tip,
        Paint()
          ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.8)
          ..strokeWidth = 1.2,
      );
      // Counterweight below the pivot.
      canvas.drawCircle(
        tail,
        w * 0.020,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: const [Color(0xFFFDE68A), Color(0xFF92400E)],
          ).createShader(Rect.fromCircle(center: tail, radius: w * 0.02)),
      );
    }
    // Sliding bob weight, rotated to stay square on the needle.
    final bob = pivot + dir * radius * 0.70;
    canvas.save();
    canvas.translate(bob.dx, bob.dy);
    canvas.rotate(angle + math.pi / 2);
    final bobRect = Rect.fromCenter(
      center: Offset.zero,
      width: w * 0.105,
      height: h * 0.070,
    );
    final bobShape = RRect.fromRectAndRadius(
      bobRect,
      Radius.circular(w * 0.026),
    );
    canvas.drawRRect(
      bobShape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            const Color(0xFF991B1B).withValues(alpha: alpha),
            const Color(0xFFF87171).withValues(alpha: alpha),
            const Color(0xFFFECACA).withValues(alpha: alpha),
            const Color(0xFFB91C1C).withValues(alpha: alpha),
          ],
          stops: const [0, 0.38, 0.58, 1],
        ).createShader(bobRect),
    );
    if (!ghost) {
      // Slot the needle passes through, and the centre screw.
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: w * 0.014,
          height: h * 0.070,
        ),
        Paint()..color = const Color(0xFF450A0A).withValues(alpha: 0.8),
      );
      canvas.drawCircle(
        Offset.zero,
        w * 0.013,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: const [Color(0xFFFDE68A), Color(0xFFB45309)],
          ).createShader(
            Rect.fromCircle(center: Offset.zero, radius: w * 0.013),
          ),
      );
      canvas.drawLine(
        Offset(-w * 0.008, 0),
        Offset(w * 0.008, 0),
        Paint()
          ..color = const Color(0xFF78350F)
          ..strokeWidth = 1.6,
      );
      // Top highlight on the bob.
      canvas.drawLine(
        Offset(-w * 0.038, -h * 0.028),
        Offset(w * 0.038, -h * 0.028),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  /// Dark readout disc with a brass ring at the pivot; it
  /// breathes a fraction larger on each beat.
  void _tempoDisc(
    Canvas canvas,
    Size size,
    Offset pivot,
    double pulse,
  ) {
    final w = size.width;
    final h = size.height;
    final discR = w * 0.195 * (1 + pulse * 0.018);
    _glowDisc(canvas, pivot, discR * 1.45, const Color(0xFFEF4444),
        0.30 + pulse * 0.30);
    canvas.drawCircle(
      pivot + const Offset(0, 4),
      discR,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(
      pivot,
      discR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.42),
          colors: const [
            Color(0xFF571114),
            Color(0xFF2A0608),
            Color(0xFF160304),
          ],
          stops: const [0, 0.6, 1],
        ).createShader(Rect.fromCircle(center: pivot, radius: discR)),
    );
    // Brass ring with a moving sheen point.
    canvas.drawCircle(
      pivot,
      discR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..color = const Color(0xFFFCA5A5)
            .withValues(alpha: 0.75 + pulse * 0.25),
    );
    canvas.drawArc(
      Rect.fromCircle(center: pivot, radius: discR),
      -math.pi * 0.85 + t * math.pi * 0.4,
      math.pi * 0.45,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.65),
    );
    // Pivot cap.
    canvas.drawCircle(
      pivot,
      w * 0.014,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          colors: const [Color(0xFFFDE68A), Color(0xFFB45309)],
        ).createShader(
          Rect.fromCircle(center: pivot, radius: w * 0.014),
        ),
    );
    _text(
      canvas,
      '120',
      Offset(w * 0.5, pivot.dy - h * 0.030),
      size: w * 0.115,
      weight: FontWeight.w700,
      align: TextAlign.center,
    );
    _text(
      canvas,
      'BPM',
      Offset(w * 0.5, pivot.dy + h * 0.052),
      size: w * 0.040,
      color: Colors.white.withValues(alpha: 0.65),
      align: TextAlign.center,
      letterSpacing: 2.4,
    );
  }

  // ---- Tide ------------------------------------------------------------
  //
  // Layered night sea under a cratered moon: distant swell,
  // foam-crested waves, a lighthouse sweeping its beam, and a
  // sailboat whose hull pitch follows the wave slope with a
  // lazy secondary roll. The tide height eases through its
  // turning points like real water.

  /// Surface height of wave layer [layer] at horizontal [x].
  double _tideWaveY(double x, double baseY, int layer) {
    final speed = 0.7 + layer * 0.45;
    final amp = 7.0 + layer * 3.2;
    return baseY +
        layer * 16 +
        math.sin(x * 0.014 + t * math.pi * 2 * speed + layer * 1.7) *
            amp +
        math.sin(x * 0.033 - t * math.pi * 2 * speed * 1.6) * amp * 0.35;
  }

  void _tide(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF123B7A), Color(0xFF0A2550), Color(0xFF061736)],
      const Color(0xFF3B82F6),
      seed: 19,
      dustAlpha: 0.55,
    );
    final w = size.width;
    final h = size.height;
    _tideMoon(canvas, size);
    _tideBirds(canvas, size);
    _header(canvas, size, 'Tide', const Color(0xFF93C5FD));

    // Tide height 0.6 m to 2.4 m, easing at high and low water.
    final phase = math.sin(t * math.pi * 2 - math.pi / 2);
    final metres = 1.5 + phase * 0.9;
    final rising = math.cos(t * math.pi * 2 - math.pi / 2) > 0;
    final baseY = h * (0.60 - phase * 0.085);

    _tideLighthouse(canvas, size, baseY);
    // Back two wave layers, then the boat, then front layers so
    // the hull sits in the water rather than on it.
    _tideWaveLayer(canvas, size, baseY, 0);
    _tideWaveLayer(canvas, size, baseY, 1);
    _tideMoonReflection(canvas, size, baseY);
    _tideBoat(canvas, size, baseY);
    _tideWaveLayer(canvas, size, baseY, 2);
    _tideWaveLayer(canvas, size, baseY, 3);
    _tideSparkle(canvas, size, baseY);

    _text(
      canvas,
      metres.toStringAsFixed(1),
      Offset(w * 0.07, h * 0.845),
      size: w * 0.115,
      weight: FontWeight.w700,
    );
    _text(
      canvas,
      'm',
      Offset(w * 0.07 + w * 0.175, h * 0.872),
      size: w * 0.050,
      color: const Color(0xFF93C5FD),
    );
    // Rising / falling label with a bobbing direction arrow.
    final arrowBob = math.sin(t * math.pi * 2 * 2) * 2.2;
    final labelY = h * 0.90;
    _text(
      canvas,
      rising ? 'Rising' : 'Falling',
      Offset(w * 0.93, labelY),
      size: w * 0.045,
      color: Colors.white.withValues(alpha: 0.88),
      align: TextAlign.right,
    );
    final arrowX = w * 0.93 - w * 0.205;
    final arrowY = labelY + (rising ? -arrowBob : arrowBob);
    final dir = rising ? -1.0 : 1.0;
    canvas.drawPath(
      Path()
        ..moveTo(arrowX, arrowY + dir * h * 0.016)
        ..lineTo(arrowX - w * 0.016, arrowY - dir * h * 0.010)
        ..lineTo(arrowX + w * 0.016, arrowY - dir * h * 0.010)
        ..close(),
      Paint()..color = const Color(0xFF93C5FD),
    );
  }

  /// Cratered moon with terminator shading and a wide halo.
  void _tideMoon(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final moon = Offset(w * 0.80, h * 0.235);
    final moonR = w * 0.052;
    _glowDisc(canvas, moon, w * 0.17, const Color(0xFFE2E8F0), 0.45);
    _glowDisc(canvas, moon, w * 0.085, Colors.white, 0.5);
    canvas.drawCircle(
      moon,
      moonR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.42),
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFE2E8F0),
            Color(0xFFB6C2D4),
            Color(0xFF8494AC),
          ],
          stops: const [0, 0.5, 0.82, 1],
        ).createShader(Rect.fromCircle(center: moon, radius: moonR)),
    );
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: moon, radius: moonR)),
    );
    // Maria: large soft dark patches.
    for (var i = 0; i < 4; i++) {
      final p = moon +
          Offset(
            (_rand(i, 161) - 0.5) * moonR * 1.1,
            (_rand(i, 162) - 0.5) * moonR * 1.1,
          );
      canvas.drawCircle(
        p,
        moonR * (0.28 + _rand(i, 163) * 0.3),
        Paint()
          ..color = const Color(0xFF94A7BE).withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    // Craters: dark bowl with a lit lower rim.
    const craters = <(double, double, double)>[
      (-0.32, -0.18, 0.20),
      (0.28, 0.30, 0.26),
      (0.42, -0.38, 0.15),
      (-0.08, 0.48, 0.14),
      (0.05, -0.05, 0.11),
    ];
    for (final (dx, dy, rr) in craters) {
      final c = moon + Offset(dx * moonR, dy * moonR);
      canvas.drawCircle(
        c,
        rr * moonR,
        Paint()..color = const Color(0xFF9FB0C4).withValues(alpha: 0.65),
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: rr * moonR),
        math.pi * 0.15,
        math.pi * 0.8,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Colors.white.withValues(alpha: 0.65),
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: rr * moonR),
        math.pi * 1.15,
        math.pi * 0.8,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFF64748B).withValues(alpha: 0.7),
      );
    }
    // Terminator shadow creeping from the lower right.
    canvas.drawCircle(
      moon + Offset(moonR * 0.85, moonR * 0.55),
      moonR * 1.02,
      Paint()
        ..color = const Color(0xFF0A2550).withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.restore();
  }

  /// Two distant gulls drifting across the sky.
  void _tideBirds(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < 2; i++) {
      final bx = w * ((0.15 + i * 0.22 + t * 0.06) % 1.0);
      final by = h * (0.20 + i * 0.055) +
          math.sin(t * math.pi * 2 * 2 + i * 2) * 3;
      final flap = math.sin(t * math.pi * 2 * 5 + i * 1.7) * 0.35;
      final wing = w * 0.028;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF0B1E3A).withValues(alpha: 0.75);
      canvas.drawPath(
        Path()
          ..moveTo(bx - wing, by + wing * flap)
          ..quadraticBezierTo(bx - wing * 0.4, by - wing * 0.35, bx, by)
          ..quadraticBezierTo(
              bx + wing * 0.4, by - wing * 0.35, bx + wing,
              by + wing * flap),
        paint,
      );
    }
  }

  /// Rocky point with a striped lighthouse and a slowly
  /// sweeping beam.
  void _tideLighthouse(Canvas canvas, Size size, double baseY) {
    final w = size.width;
    final h = size.height;
    final rockBase = baseY + h * 0.075;
    // Rock silhouette.
    final rock = Path()
      ..moveTo(-w * 0.02, rockBase)
      ..lineTo(w * 0.03, rockBase - h * 0.075)
      ..lineTo(w * 0.10, rockBase - h * 0.105)
      ..lineTo(w * 0.17, rockBase - h * 0.07)
      ..lineTo(w * 0.22, rockBase)
      ..close();
    canvas.drawPath(
      rock,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF1E3A5F), Color(0xFF081A33)],
        ).createShader(rock.getBounds()),
    );
    // Foam where waves meet the rock.
    for (var i = 0; i < 6; i++) {
      final fx = w * (0.02 + i * 0.035);
      final fy = rockBase - h * 0.006 +
          math.sin(t * math.pi * 2 * 2 + i * 1.4) * 2;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(fx, fy),
          width: w * 0.045,
          height: h * 0.012,
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
    final towerX = w * 0.105;
    final towerTop = rockBase - h * 0.235;
    final towerBase = rockBase - h * 0.095;
    // Sweeping beam behind the tower head.
    final sweep = math.sin(t * math.pi * 2) * 0.5;
    final lamp = Offset(towerX, towerTop - h * 0.012);
    for (final side in [-1, 1]) {
      final beamAngle = side * (0.32 + sweep * 0.22);
      final end = lamp +
          Offset(
            math.cos(beamAngle) * side * w * 0.42,
            math.sin(beamAngle) * h * 0.30 + h * 0.05,
          );
      final beam = Path()
        ..moveTo(lamp.dx, lamp.dy - h * 0.008)
        ..lineTo(end.dx, end.dy - h * 0.055)
        ..lineTo(end.dx, end.dy + h * 0.055)
        ..lineTo(lamp.dx, lamp.dy + h * 0.008)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              const Color(0xFFFDE68A).withValues(alpha: 0.20),
              const Color(0xFFFDE68A).withValues(alpha: 0),
            ],
          ).createShader(beam.getBounds())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
    // Tower with red and white bands and cylindrical shading.
    final tower = Path()
      ..moveTo(towerX - w * 0.026, towerBase)
      ..lineTo(towerX - w * 0.019, towerTop)
      ..lineTo(towerX + w * 0.019, towerTop)
      ..lineTo(towerX + w * 0.026, towerBase)
      ..close();
    canvas.save();
    canvas.clipPath(tower);
    final bands = 4;
    for (var i = 0; i < bands; i++) {
      final y0 = towerTop + (towerBase - towerTop) * i / bands;
      final y1 = towerTop + (towerBase - towerTop) * (i + 1) / bands;
      canvas.drawRect(
        Rect.fromLTRB(towerX - w * 0.03, y0, towerX + w * 0.03, y1),
        Paint()
          ..color = i.isEven
              ? const Color(0xFFF1F5F9)
              : const Color(0xFFDC2626),
      );
    }
    canvas.drawRect(
      Rect.fromLTRB(towerX - w * 0.03, towerTop, towerX + w * 0.03,
          towerBase),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.black.withValues(alpha: 0.35),
            Colors.white.withValues(alpha: 0.18),
            Colors.black.withValues(alpha: 0.45),
          ],
          stops: const [0, 0.42, 1],
        ).createShader(
          Rect.fromLTRB(
              towerX - w * 0.03, towerTop, towerX + w * 0.03, towerBase),
        ),
    );
    canvas.restore();
    // Gallery, lamp room and cap.
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(towerX, towerTop - h * 0.004),
        width: w * 0.052,
        height: h * 0.010,
      ),
      Paint()..color = const Color(0xFF1E293B),
    );
    _glowDisc(canvas, lamp, w * 0.075, const Color(0xFFFDE68A), 0.85);
    canvas.drawRect(
      Rect.fromCenter(
        center: lamp,
        width: w * 0.034,
        height: h * 0.026,
      ),
      Paint()..color = const Color(0xFFFFF7D6),
    );
    canvas.drawPath(
      Path()
        ..moveTo(towerX - w * 0.028, towerTop - h * 0.026)
        ..lineTo(towerX, towerTop - h * 0.052)
        ..lineTo(towerX + w * 0.028, towerTop - h * 0.026)
        ..close(),
      Paint()..color = const Color(0xFF991B1B),
    );
  }

  /// One wave layer: vertical depth gradient, a foam crest line
  /// broken into dashes, and soft foam patches in the troughs.
  void _tideWaveLayer(
    Canvas canvas,
    Size size,
    double baseY,
    int layer,
  ) {
    final w = size.width;
    final h = size.height;
    const tops = [
      Color(0xFF1E40AF),
      Color(0xFF1D4ED8),
      Color(0xFF2563EB),
      Color(0xFF2E6FF2),
    ];
    const bottoms = [
      Color(0xFF0A2550),
      Color(0xFF0C2E63),
      Color(0xFF103A7D),
      Color(0xFF14479A),
    ];
    final alphas = [0.55, 0.78, 0.90, 0.96];
    final path = Path()..moveTo(-4, h + 4);
    for (var x = -4.0; x <= w + 4; x += 6) {
      path.lineTo(x, _tideWaveY(x, baseY, layer));
    }
    path
      ..lineTo(w + 4, h + 4)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            tops[layer].withValues(alpha: alphas[layer]),
            bottoms[layer].withValues(alpha: alphas[layer]),
          ],
        ).createShader(Rect.fromLTWH(0, baseY, w, h - baseY)),
    );
    // Foam crest: short bright dashes riding the surface,
    // denser on the front layers.
    final dashCount = 14 + layer * 6;
    for (var i = 0; i < dashCount; i++) {
      final fx = ((i / dashCount) +
              _rand(i, 171 + layer) * 0.03 +
              t * 0.012 * (layer + 1)) %
          1.0;
      final x = fx * w;
      final y = _tideWaveY(x, baseY, layer);
      final len = w * (0.018 + _rand(i, 172 + layer) * 0.035);
      final twinkle = 0.5 +
          0.5 * math.sin(t * math.pi * 4 + i * 2.1 + layer);
      canvas.drawLine(
        Offset(x - len / 2, y + 1),
        Offset(x + len / 2, y + 1),
        Paint()
          ..color = Colors.white
              .withValues(alpha: (0.14 + layer * 0.09) * twinkle + 0.08)
          ..strokeWidth = 1.8 + layer * 0.5
          ..strokeCap = StrokeCap.round,
      );
    }
    // Foam patches drifting in the troughs of front layers.
    if (layer >= 2) {
      for (var i = 0; i < 5; i++) {
        final fx = (_rand(i, 173 + layer) + t * 0.02) % 1.0;
        final x = fx * w;
        final y = _tideWaveY(x, baseY, layer) + h * 0.035;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, y),
            width: w * (0.07 + _rand(i, 174) * 0.06),
            height: h * 0.016,
          ),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.10)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
    }
  }

  /// Shimmering moonlight column on the water under the moon.
  void _tideMoonReflection(Canvas canvas, Size size, double baseY) {
    final w = size.width;
    final h = size.height;
    final moonX = w * 0.80;
    for (var i = 0; i < 22; i++) {
      final f = i / 22;
      final y = baseY + h * 0.03 + f * h * 0.34;
      final spread = w * (0.02 + f * 0.10);
      final x = moonX +
          (_rand(i, 181) - 0.5) * spread +
          math.sin(t * math.pi * 4 + i * 1.6) * w * 0.008;
      final len = w * (0.02 + f * 0.05) * (0.6 + _rand(i, 182) * 0.7);
      final shimmer = 0.35 +
          0.65 * _clamp01(math.sin(t * math.pi * 6 + i * 2.4));
      canvas.drawLine(
        Offset(x - len / 2, y),
        Offset(x + len / 2, y),
        Paint()
          ..color = const Color(0xFFE2E8F0)
              .withValues(alpha: 0.34 * shimmer * (1 - f * 0.55))
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// Sparkle glints scattered over the front water.
  void _tideSparkle(Canvas canvas, Size size, double baseY) {
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < 26; i++) {
      final x = _rand(i, 191) * w;
      final y = baseY + h * 0.06 + _rand(i, 192) * h * 0.30;
      final twinkle = _clamp01(
        math.sin(t * math.pi * 2 * 3 + i * 2.9),
      );
      if (twinkle < 0.55) continue;
      final len = w * 0.012 * twinkle;
      canvas.drawLine(
        Offset(x - len, y),
        Offset(x + len, y),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.5 * twinkle)
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        Offset(x, y - len * 0.5),
        Offset(x, y + len * 0.5),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35 * twinkle)
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// Detailed sailboat: planked hull, cabin with a lit window,
  /// billowing shaded sails with seams, rigging, a fluttering
  /// flag, stern lantern, wake foam and a soft reflection. Pitch
  /// follows the wave slope; roll lags behind it.
  void _tideBoat(Canvas canvas, Size size, double baseY) {
    final w = size.width;
    final h = size.height;
    final boatX = w * 0.56;
    final surfaceY = _tideWaveY(boatX, baseY, 1);
    final slope = (_tideWaveY(boatX + 14, baseY, 1) -
            _tideWaveY(boatX - 14, baseY, 1)) /
        28;
    final pitch = slope * 0.55;
    final roll = math.sin(t * math.pi * 2 * 1.15 + 0.7) * 0.035;
    final boatY = surfaceY - h * 0.006 +
        math.sin(t * math.pi * 2 * 1.3) * 1.6;

    // Reflection smear under the hull.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(boatX, boatY + h * 0.055),
        width: w * 0.30,
        height: h * 0.045,
      ),
      Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    // Wake foam trailing behind the stern.
    for (var i = 0; i < 6; i++) {
      final f = i / 6;
      final wx = boatX - w * (0.10 + f * 0.16);
      final wy = _tideWaveY(wx, baseY, 2) + h * 0.012;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(wx, wy),
          width: w * (0.05 + f * 0.07),
          height: h * (0.010 + f * 0.012),
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.20 * (1 - f))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    canvas.save();
    canvas.translate(boatX, boatY);
    canvas.rotate(pitch + roll);
    final hullW = w * 0.235;
    final mastTop = -h * 0.205;

    // Rigging behind the sails.
    final rig = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 1.1;
    canvas.drawLine(
      Offset(0, mastTop),
      Offset(hullW * 0.52, -h * 0.012),
      rig,
    );
    canvas.drawLine(
      Offset(0, mastTop),
      Offset(-hullW * 0.50, -h * 0.012),
      rig,
    );
    canvas.drawLine(
      Offset(0, mastTop + h * 0.05),
      Offset(-hullW * 0.30, -h * 0.012),
      rig,
    );

    // Mainsail: billowing curve, shaded cloth, horizontal seams.
    final main = Path()
      ..moveTo(w * 0.006, mastTop + h * 0.008)
      ..cubicTo(
        w * 0.055,
        mastTop + h * 0.075,
        w * 0.085,
        -h * 0.055,
        hullW * 0.44,
        -h * 0.030,
      )
      ..lineTo(w * 0.006, -h * 0.030)
      ..close();
    canvas.drawPath(
      main,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFFCBD5E1),
            Color(0xFFFFFFFF),
            Color(0xFFE2E8F0),
            Color(0xFF94A3B8),
          ],
          stops: const [0, 0.38, 0.72, 1],
        ).createShader(main.getBounds()),
    );
    canvas.save();
    canvas.clipPath(main);
    for (var i = 1; i <= 4; i++) {
      final y = mastTop + (h * 0.175) * i / 5;
      canvas.drawPath(
        Path()
          ..moveTo(0, y)
          ..quadraticBezierTo(w * 0.06, y + h * 0.012, w * 0.13, y),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = const Color(0xFF94A3B8).withValues(alpha: 0.55),
      );
    }
    // Moonlit sheen down the sail belly.
    canvas.drawRect(
      Rect.fromLTWH(w * 0.045, mastTop, w * 0.028, h * 0.19),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.restore();
    // Sail number stripe.
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.012, -h * 0.075)
        ..quadraticBezierTo(
            w * 0.055, -h * 0.068, w * 0.088, -h * 0.072)
        ..lineTo(w * 0.086, -h * 0.058)
        ..quadraticBezierTo(w * 0.052, -h * 0.054, w * 0.012, -h * 0.060)
        ..close(),
      Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.9),
    );

    // Jib sail in warm amber cloth.
    final jib = Path()
      ..moveTo(-w * 0.006, mastTop + h * 0.030)
      ..cubicTo(
        -w * 0.045,
        mastTop + h * 0.095,
        -w * 0.070,
        -h * 0.060,
        -hullW * 0.42,
        -h * 0.030,
      )
      ..lineTo(-w * 0.006, -h * 0.030)
      ..close();
    canvas.drawPath(
      jib,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: const [
            Color(0xFFB45309),
            Color(0xFFF59E0B),
            Color(0xFFFBBF24),
            Color(0xFFD97706),
          ],
          stops: const [0, 0.4, 0.72, 1],
        ).createShader(jib.getBounds()),
    );
    canvas.save();
    canvas.clipPath(jib);
    for (var i = 1; i <= 3; i++) {
      final y = mastTop + h * 0.04 + (h * 0.14) * i / 4;
      canvas.drawPath(
        Path()
          ..moveTo(0, y)
          ..quadraticBezierTo(-w * 0.05, y + h * 0.010, -w * 0.11, y),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = const Color(0xFF92400E).withValues(alpha: 0.5),
      );
    }
    canvas.restore();

    // Mast, boom and fluttering flag.
    canvas.drawLine(
      Offset(0, mastTop - h * 0.006),
      Offset(0, h * 0.005),
      Paint()
        ..color = const Color(0xFF6B3A14)
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(0, -h * 0.028),
      Offset(hullW * 0.46, -h * 0.028),
      Paint()
        ..color = const Color(0xFF6B3A14)
        ..strokeWidth = 3,
    );
    final flagWave = math.sin(t * math.pi * 2 * 6) * h * 0.006;
    canvas.drawPath(
      Path()
        ..moveTo(0, mastTop - h * 0.006)
        ..quadraticBezierTo(
          w * 0.028,
          mastTop - h * 0.014 + flagWave,
          w * 0.055,
          mastTop - h * 0.004 + flagWave * 1.6,
        )
        ..quadraticBezierTo(
          w * 0.028,
          mastTop + h * 0.004 + flagWave,
          0,
          mastTop + h * 0.010,
        )
        ..close(),
      Paint()..color = const Color(0xFFEF4444),
    );

    // Cabin with a warm lit window and roof.
    final cabin = RRect.fromRectAndRadius(
      Rect.fromLTWH(-hullW * 0.20, -h * 0.052, hullW * 0.34, h * 0.040),
      Radius.circular(h * 0.010),
    );
    canvas.drawRRect(
      cabin,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFFF8FAFC), Color(0xFFB6C2D4)],
        ).createShader(cabin.outerRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
            -hullW * 0.155, -h * 0.045, hullW * 0.13, h * 0.022),
        Radius.circular(h * 0.006),
      ),
      Paint()..color = const Color(0xFFFCD34D),
    );
    _glowDisc(
      canvas,
      Offset(-hullW * 0.09, -h * 0.034),
      w * 0.045,
      const Color(0xFFFCD34D),
      0.45,
    );

    // Hull: curved sheer, planked wood, gunwale rim, stripe.
    final hull = Path()
      ..moveTo(-hullW * 0.52, -h * 0.014)
      ..quadraticBezierTo(0, h * 0.004, hullW * 0.54, -h * 0.020)
      ..quadraticBezierTo(
        hullW * 0.40,
        h * 0.038,
        hullW * 0.10,
        h * 0.048,
      )
      ..quadraticBezierTo(
        -hullW * 0.28,
        h * 0.050,
        -hullW * 0.44,
        h * 0.026,
      )
      ..quadraticBezierTo(
        -hullW * 0.52,
        h * 0.008,
        -hullW * 0.52,
        -h * 0.014,
      )
      ..close();
    canvas.drawPath(
      hull,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            Color(0xFFFBBF24),
            Color(0xFFD97706),
            Color(0xFF92400E),
            Color(0xFF5C2A06),
          ],
          stops: const [0, 0.42, 0.78, 1],
        ).createShader(hull.getBounds()),
    );
    canvas.save();
    canvas.clipPath(hull);
    // Plank seams following the hull curve.
    for (var i = 1; i <= 3; i++) {
      final y = -h * 0.006 + i * h * 0.014;
      canvas.drawPath(
        Path()
          ..moveTo(-hullW * 0.54, y)
          ..quadraticBezierTo(0, y + h * 0.016, hullW * 0.56, y - h * 0.004),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = const Color(0xFF451A03).withValues(alpha: 0.45),
      );
    }
    // Waterline stripe.
    canvas.drawRect(
      Rect.fromLTWH(-hullW * 0.56, h * 0.030, hullW * 1.12, h * 0.008),
      Paint()..color = const Color(0xFF7F1D1D).withValues(alpha: 0.85),
    );
    // Portholes with brass rims.
    for (var i = 0; i < 3; i++) {
      final px = -hullW * 0.28 + i * hullW * 0.24;
      canvas.drawCircle(
        Offset(px, h * 0.012),
        w * 0.0095,
        Paint()..color = const Color(0xFFFDE68A),
      );
      canvas.drawCircle(
        Offset(px, h * 0.012),
        w * 0.0095,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFF92400E),
      );
    }
    canvas.restore();
    // Gunwale rim highlight.
    canvas.drawPath(
      Path()
        ..moveTo(-hullW * 0.52, -h * 0.014)
        ..quadraticBezierTo(0, h * 0.004, hullW * 0.54, -h * 0.020),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFEF3C7),
    );
    // Stern lantern.
    final lantern = Offset(-hullW * 0.50, -h * 0.038);
    canvas.drawLine(
      Offset(-hullW * 0.50, -h * 0.012),
      lantern,
      Paint()
        ..color = const Color(0xFF451A03)
        ..strokeWidth = 2.2,
    );
    final flicker = 0.8 + 0.2 * math.sin(t * math.pi * 2 * 9);
    _glowDisc(canvas, lantern, w * 0.05, const Color(0xFFFBBF24),
        0.65 * flicker);
    canvas.drawCircle(
      lantern,
      w * 0.009,
      Paint()..color = const Color(0xFFFFF7D6),
    );
    canvas.restore();

    // Foam collar where the hull meets the water.
    for (var i = 0; i < 7; i++) {
      final fx = boatX + (i - 3) * w * 0.038;
      final fy = _tideWaveY(fx, baseY, 2) + h * 0.006;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(fx, fy),
          width: w * 0.055,
          height: h * 0.014,
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
  }

  @override
  bool shouldRepaint(_LivePainter old) =>
      old.style != style || old.t != t;
}
