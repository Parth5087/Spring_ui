import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../core/spring_accessibility.dart';
import '../core/spring_haptics.dart';
import '../core/spring_motion.dart';

/// The six live home-screen style scenes for [SpringLiveWidget].
///
/// Every scene is drawn entirely in code with [CustomPaint] —
/// no image, video, GIF or asset of any kind. Layered materials,
/// contact shadows, film grain, a slow cinematic camera drift,
/// moving light and drifting particles give the painted scenes
/// their realistic feel, and the live readout rolls per digit.
///
/// Motion follows real timelines — rise, hold, settle, fall,
/// rest — instead of ping-ponging back the way it came, and
/// every live number rolls per digit: only the digit that
/// changed moves, and the old digit is gone before the new one
/// is readable.
enum SpringLiveWidgetStyle {
  /// A roadside tea stall: chai boils in an aluminium pot over a
  /// blue gas flame, then pours from a height into a cutting
  /// glass that fills with layered amber chai and froth.
  brew,

  /// A train brakes into each station, dwells with its doors
  /// open, then accelerates away: Lakeside, Old Town, Museum
  /// and Harbour.
  lineB,

  /// A volumetric breathing orb with an inner nebula, expanding
  /// rings and drifting particles: Inhale, Hold, Exhale.
  calm,

  /// A real potted fern: arching fronds unfurl leaflet by
  /// leaflet as watering lifts the soil moisture from 28% to
  /// 82%, and a butterfly visits at full growth.
  fern,

  /// A wooden metronome with an engraved brass scale, swinging
  /// at a true 120 BPM.
  tempo,

  /// A moonlit tide between 0.6 m and 2.4 m, with a lighthouse
  /// beam and a detailed sailboat pitching on the swell.
  tide,
}

/// A looping live widget card with a realistic animated scene.
///
/// Dark glowing card with the widget name top-left, `7:42`
/// top-right and the live value along the bottom, like a phone
/// home-screen widget. Tap to replay. When the system asks for
/// reduced motion the card holds a settled frame instead of
/// looping.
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
  /// One full scene loop. Eight seconds keeps the metronome at
  /// exactly 120 BPM (sixteen beats per loop) and gives every
  /// other scene room to rise, hold, settle and rest.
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
    // Reduced motion (system setting or an always-reduce motion
    // theme): hold the settled frame instead of looping.
    if (context.springMotion.shouldReduceMotion(context)) {
      _c.stop();
      _c.value = 0.62;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  void _replay() {
    SpringHaptics.selection();
    if (context.springMotion.shouldReduceMotion(context)) {
      _c.value = 0.62;
    } else {
      _c.value = 0;
      _c.repeat();
    }
  }

  /// Human-readable name and live value for assistive technology.
  /// The painted readout itself is decorative canvas, so the
  /// meaning it carries is retained here instead.
  ({String label, String value}) get _semantics => switch (widget.style) {
        SpringLiveWidgetStyle.brew => (
            label: 'Brew live widget',
            value: 'Chai boiling, then pouring into a cutting glass',
          ),
        SpringLiveWidgetStyle.lineB => (
            label: 'Line B live widget',
            value:
                'Train stopping at Lakeside, Old Town, Museum and Harbour',
          ),
        SpringLiveWidgetStyle.calm => (
            label: 'Calm live widget',
            value: 'Breathing cycle: inhale, hold, exhale',
          ),
        SpringLiveWidgetStyle.fern => (
            label: 'Fern live widget',
            value: 'Soil moisture rising from 28 to 82 percent',
          ),
        SpringLiveWidgetStyle.tempo => (
            label: 'Tempo live widget',
            value: 'Metronome at 120 beats per minute',
          ),
        SpringLiveWidgetStyle.tide => (
            label: 'Tide live widget',
            value: 'Tide between 0.6 and 2.4 metres',
          ),
      };

  @override
  Widget build(BuildContext context) {
    final lite = context.springQuality == SpringMotionQuality.lite;
    final semantics = _semantics;
    return Semantics(
      value: semantics.value,
      hint: 'Double tap to replay',
      child: SpringFocusable(
        label: semantics.label,
        onActivate: _replay,
        child: GestureDetector(
          onTap: _replay,
          excludeFromSemantics: true,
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
              // The scene repaints every frame; keep it in its own
              // layer so neighbouring cards do not repaint with it.
              child: RepaintBoundary(
                child: SpringDecorative(
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) {
                      return CustomPaint(
                        painter:
                            _LivePainter(widget.style, _c.value, lite: lite),
                        size: Size.infinite,
                        isComplex: true,
                        willChange: true,
                      );
                    },
                  ),
                ),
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
/// Returns 0 before [a] and 1 after [b], so a scene can hold a
/// settled state, act, then hold again instead of reversing.
double _seg(double t, double a, double b) {
  return _smooth((t - a) / (b - a));
}

/// A rise-hold-fall-rest cycle: rises over [a]..[b], holds at 1
/// until [c], falls over [c]..[d], then rests at 0 until the
/// loop wraps. Nothing ever snaps straight back.
double _riseHoldFall(double t, double a, double b, double c, double d) {
  if (t < b) return _seg(t, a, b);
  if (t < c) return 1;
  return 1 - _seg(t, c, d);
}

/// Linear interpolation between two doubles.
double _lerp(double a, double b, double f) => a + (b - a) * f;

/// Ease-out cubic: fast approach, gentle braking to a stop.
double _easeOut(double x) {
  final v = 1 - _clamp01(x);
  return 1 - v * v * v;
}

/// Ease-in cubic: slow pull-away, gathering speed.
double _easeIn(double x) {
  final v = _clamp01(x);
  return v * v * v;
}

/// A single anticipatory pulse inside [a]..[b]: 0 at both
/// ends, 1 in the middle. Used for the small gather/crouch
/// before a main action, so motion starts with intent rather
/// than jumping straight into the large movement.
double _pulseWindow(double t, double a, double b) {
  if (t <= a || t >= b) return 0;
  return math.sin((t - a) / (b - a) * math.pi);
}

/// Damped follow-through after an event at [start]: an
/// oscillation that begins and ends at 0 and decays over
/// [duration], like a pot, hull, frond or train body settling
/// on its suspension after the main movement stops.
double _settle(double t, double start, double duration,
    {double cycles = 2.5}) {
  final x = (t - start) / duration;
  if (x < 0 || x >= 1) return 0;
  return math.exp(-4.2 * x) * math.sin(x * math.pi * 2 * cycles);
}

/// Back-out spring progress: reaches 1 with a small physical
/// overshoot (about 4%) and settles exactly on 1, for doors,
/// unfurling fronds and other parts that arrive with weight.
double _spring01(double x) {
  final v = _clamp01(x) - 1;
  return 1 + 2.2 * v * v * v + 1.2 * v * v;
}

/// Loop position [lag] earlier, wrapped, so a secondary part
/// can trail the main motion with state continuity across
/// the loop boundary instead of snapping at the wrap.
double _lagged(double t, double lag) => (t - lag) % 1.0;

/// Deterministic pseudo-random value in 0..1 for grain, stars,
/// soil granules and other scattered detail. Same input, same
/// output, so texture never shimmers between frames.
double _rand(int i, int seed) {
  final v = math.sin(i * 127.1 + seed * 311.7) * 43758.5453;
  return v - v.floorToDouble();
}

/// Rotates [p] by [angle] radians (clockwise on screen).
Offset _rot(Offset p, double angle) {
  final c = math.cos(angle);
  final s = math.sin(angle);
  return Offset(p.dx * c - p.dy * s, p.dx * s + p.dy * c);
}

class _LivePainter extends CustomPainter {
  const _LivePainter(this.style, this.t, {this.lite = false});

  final SpringLiveWidgetStyle style;

  /// Lite quality: the shared atmosphere layers (film grain,
  /// dust, foreground motes) thin out. Each scene's own subject,
  /// timing and readout are unchanged, so the six scenes keep
  /// their identity on low-end devices.
  final bool lite;

  /// Loop position, 0..1 over eight seconds.
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    // A slow cinematic camera over the painted scene: a gentle
    // push-in, pan or roll per scene, always eased and always
    // scaled just enough that no edge of the card is exposed.
    // This is what makes the coding-only scenes feel filmed
    // rather than flat, without any image asset.
    final cam = _camera(size);
    canvas.save();
    canvas.translate(
      size.width / 2 + cam.dx,
      size.height / 2 + cam.dy,
    );
    canvas.rotate(cam.angle);
    canvas.scale(cam.scale);
    canvas.translate(-size.width / 2, -size.height / 2);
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
    canvas.restore();
    _foregroundDepth(canvas, size);
    _atmosphere(canvas, size);
    _rim(canvas, size);
  }

  /// Eased camera offset, roll and zoom for this scene.
  ({double dx, double dy, double angle, double scale}) _camera(
    Size size,
  ) {
    final wave = math.sin(t * math.pi * 2);
    final wave2 = math.sin(t * math.pi * 4 + 1.2);
    final w = size.width;
    switch (style) {
      case SpringLiveWidgetStyle.brew:
        // Slow push-in toward the pour, easing back at rest.
        final push = _riseHoldFall(t, 0.02, 0.55, 0.82, 0.99);
        final settle = _settle(t, 0.60, 0.20);
        return (
          dx: -w * 0.012 * wave,
          dy: -w * 0.006 * wave2 + w * 0.004 * settle,
          angle: 0.0016 * settle,
          scale: 1.035 + 0.030 * push + 0.006 * settle,
        );
      case SpringLiveWidgetStyle.lineB:
        // Push-in and pan that follows the train's arrival.
        final arrive = _seg(t, 0.04, 0.72);
        final u = (t * 4) % 1.0;
        final stopSettle = _settle(u, 0.34, 0.18);
        final departLean = _pulseWindow(u, 0.63, 0.70);
        return (
          dx: _lerp(w * 0.020, -w * 0.022, arrive) - w * 0.006 * departLean,
          dy: -w * 0.004 * wave2 + w * 0.0035 * stopSettle,
          angle: 0.0018 * stopSettle,
          scale: 1.040 + 0.035 * arrive + 0.005 * stopSettle,
        );
      case SpringLiveWidgetStyle.calm:
        // The whole frame breathes with the orb.
        final breath = _riseHoldFall(t, 0, 0.375, 0.5, 0.875);
        final gather = _pulseWindow(t, 0.90, 1.0);
        return (
          dx: 0,
          dy: -w * 0.010 * breath + w * 0.004 * gather,
          angle: 0,
          scale: 1.030 + 0.038 * breath - 0.008 * gather,
        );
      case SpringLiveWidgetStyle.fern:
        // A barely-there sway, like air moving the leaves.
        final settle = _settle(t, 0.48, 0.22);
        return (
          dx: w * 0.010 * wave,
          dy: -w * 0.004 * wave2 + w * 0.003 * settle,
          angle: 0.0045 * wave + 0.002 * settle,
          scale: 1.045 + 0.014 * (0.5 + 0.5 * wave) + 0.005 * settle,
        );
      case SpringLiveWidgetStyle.tempo:
        // A tiny pulse on every beat at 120 BPM.
        final beat = math.pow(
          0.5 + 0.5 * math.cos(t * math.pi * 32),
          6,
        ).toDouble();
        return (
          dx: 0,
          dy: -w * 0.005 * beat,
          // Counter-roll trailing the needle by a fraction of
          // a beat, so the frame reacts after the click.
          angle: 0.0035 * math.sin(t * math.pi * 16 - 0.6),
          scale: 1.040 + 0.010 * beat,
        );
      case SpringLiveWidgetStyle.tide:
        // The frame rolls and heaves with the swell.
        return (
          dx: -w * 0.014 * wave,
          dy: w * 0.008 * math.sin(t * math.pi * 4 + 0.75),
          // Roll lags the swell, like a camera on the water.
          angle: 0.006 * math.sin(t * math.pi * 2 - 0.45),
          scale: 1.045 + 0.016 * (0.5 + 0.5 * wave),
        );
    }
  }

  /// Photographed-feel finishing pass, painted in code: a soft
  /// moving light bloom, drifting scene particles (steam motes,
  /// platform sparkle, breath dust, dew, beat dust, sea spray),
  /// a gentle top/bottom falloff and fine grain. Kept light so
  /// the scene's own readout stays readable underneath.
  /// Accent light colour for this scene.
  Color get _accent => switch (style) {
        SpringLiveWidgetStyle.brew => const Color(0xFFF6A44A),
        SpringLiveWidgetStyle.lineB => const Color(0xFF5EEAD4),
        SpringLiveWidgetStyle.calm => const Color(0xFFC4B5FD),
        SpringLiveWidgetStyle.fern => const Color(0xFF86EFAC),
        SpringLiveWidgetStyle.tempo => const Color(0xFFF5C97B),
        SpringLiveWidgetStyle.tide => const Color(0xFF7DD3FC),
      };

  /// Near-camera depth planes in front of the scene: three
  /// layers of drifting motes at different sizes, speeds and
  /// parallax offsets (nearer = larger, faster, more travel),
  /// plus a slow diagonal light sheen. This foreground layer
  /// is what separates the subject from the card surface.
  /// Kept above the readout band and very faint so the live
  /// value underneath stays readable.
  void _foregroundDepth(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (var depth = 0; depth < 3; depth++) {
      final parallax =
          math.sin(t * math.pi * 2 + depth * 1.3) * (1.5 + depth * 2.6);
      final lift =
          math.cos(t * math.pi * 2 + depth * 0.9) * (1.0 + depth * 1.4);
      for (var i = 0; i < (lite ? 3 : 7); i++) {
        final seed = depth * 31 + i;
        final drift = (_rand(seed, 901) + t * (0.010 + depth * 0.012)) % 1.0;
        final x = drift * w + parallax;
        final y = h * (0.10 + _rand(seed, 902) * 0.62) + lift;
        final r = 0.7 + depth * 0.75 + _rand(seed, 903) * 0.6;
        if (depth == 2) {
          if (!lite) {
            _glow(canvas, Offset(x, y), r * 5.5, _accent, 0.055);
          }
        }
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()..color = _accent.withValues(alpha: 0.05 + depth * 0.045),
        );
      }
    }
    // Slow light sheen travelling across the card surface.
    final sheenX =
        w * (0.18 + 0.64 * (0.5 + 0.5 * math.sin(t * math.pi * 2 - 0.8)));
    final sheen = Rect.fromLTWH(sheenX - w * 0.16, 0, w * 0.32, h);
    canvas.drawRect(
      sheen,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.035),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(sheen),
    );
  }

  void _atmosphere(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final accent = _accent;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.16),
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: 0.22),
          ],
          stops: const [0, 0.22, 0.72, 1],
        ).createShader(rect),
    );
    final bloomX = w * (0.5 + 0.20 * math.sin(t * math.pi * 2));
    _glow(
      canvas,
      Offset(bloomX, h * 0.38),
      w * 0.42,
      accent,
      0.09 + 0.03 * math.sin(t * math.pi * 4),
    );
    for (var i = 0; i < (lite ? 10 : 24); i++) {
      final speed = 0.012 + _rand(i, 41) * 0.03;
      final drift = (t * speed * 8 + _rand(i, 42)) % 1.0;
      final x = (_rand(i, 43) * 0.92 + 0.04) * w +
          math.sin(t * math.pi * 2 + i * 1.9) * 7;
      final y = h * (0.92 - drift * 0.78);
      final fade = math.sin(drift * math.pi);
      final twinkle =
          0.45 + 0.55 * math.sin(t * math.pi * 4 + i * 2.1);
      canvas.drawCircle(
        Offset(x, y),
        i % 7 == 0 ? 2.0 : 1.1,
        Paint()
          ..color = accent.withValues(
            alpha: (0.13 + 0.26 * fade) * twinkle.abs(),
          ),
      );
    }
    _grain(canvas, size, 71, 0.035);
  }

  @override
  bool shouldRepaint(_LivePainter oldDelegate) {
    return oldDelegate.style != style ||
        oldDelegate.t != t ||
        oldDelegate.lite != lite;
  }

  // ---- shared painting helpers ---------------------------------------

  /// Layered backdrop: a diagonal colour wash, a soft radial
  /// glow behind the subject, drifting dust motes, a vignette
  /// that darkens the corners and fine film grain over it all.
  void _bg(
    Canvas canvas,
    Size size,
    List<Color> colors,
    Color glow, {
    int seed = 1,
    double dustAlpha = 0.30,
    Offset glowAt = const Offset(0.5, 0.42),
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
    final c = Offset(size.width * glowAt.dx, size.height * glowAt.dy);
    final r = size.width * 0.68;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            glow.withValues(alpha: 0.40),
            glow.withValues(alpha: 0.12),
            glow.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // Dust motes drifting slowly upward, twinkling as they go.
    for (var i = 0; i < (lite ? 8 : 20); i++) {
      final speed = 0.010 + _rand(i, seed) * 0.022;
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
    _grain(canvas, size, seed, 0.045);
  }

  /// Fine deterministic film grain: tiny light and dark specks
  /// that give painted surfaces a photographed texture.
  void _grain(Canvas canvas, Size size, int seed, double alpha) {
    for (var i = 0; i < (lite ? 28 : 110); i++) {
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

  /// A soft contact shadow: a radial-gradient ellipse, so the
  /// edge dissolves without a blur filter.
  void _softShadow(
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
        ..shader = RadialGradient(
          colors: [
            Colors.black.withValues(alpha: alpha),
            Colors.black.withValues(alpha: alpha * 0.45),
            Colors.black.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );
  }

  /// A soft radial glow disc for lamps, flames and headlights.
  void _glow(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double alpha,
  ) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.32),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  /// Strokes [path] with round caps and joins.
  void _stroke(
    Canvas canvas,
    Path path,
    Color color,
    double width, {
    double alpha = 1,
  }) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: color.a * alpha),
    );
  }

  /// A straight stroked line with round caps.
  void _line(
    Canvas canvas,
    Offset a,
    Offset b,
    Color color,
    double width, {
    double alpha = 1,
  }) {
    canvas.drawLine(
      a,
      b,
      Paint()
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: color.a * alpha),
    );
  }

  /// Card rim: a hairline border and a faint top sheen, like
  /// light catching the edge of the glass.
  void _rim(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.75);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(36)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.22),
    );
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

  /// Paints one line of text centred vertically on [at].
  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    double size = 16,
    Color color = Colors.white,
    FontWeight weight = FontWeight.w600,
    TextAlign align = TextAlign.left,
    double letterSpacing = 0,
    double opacity = 1,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size,
          color: color.withValues(alpha: color.a * opacity),
          fontWeight: weight,
          height: 1.0,
          letterSpacing: letterSpacing,
          fontFeatures: const [FontFeature.tabularFigures()],
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: 0.35 * opacity),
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

  /// Widget name with a pulsing live dot top-left, `7:42`
  /// top-right — the home-screen widget chrome.
  void _header(Canvas canvas, Size size, String name, Color color) {
    final y = size.height * 0.09;
    final pulse = 0.55 + 0.45 * math.sin(t * math.pi * 4);
    _glow(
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

  /// Where the current readout step sits: readouts update in
  /// short steps like a real sensor, and each step's digits
  /// roll during the first part of the step, then hold.
  ({double stepStart, double phase}) _step(double step) {
    final index = (t / step).floorToDouble();
    final start = index * step;
    final phase = _clamp01((t - start) / step / 0.62);
    return (stepStart: start, phase: phase);
  }

  /// Per-digit rolling readout. [prev] and [current] are the
  /// same length; a slot whose character did not change stays
  /// perfectly still, a changed digit rolls out and fades fully
  /// before its replacement fades in, clipped to its slot, so
  /// old and new are never readable together. [direction] is
  /// +1 when the value is rising, -1 when falling.
  void _rolling(
    Canvas canvas, {
    required Offset center,
    required String prev,
    required String current,
    required double phase,
    required double fontSize,
    required Color color,
    String suffix = '',
    Color? suffixColor,
    int direction = 1,
  }) {
    final slotW = fontSize * 0.64;
    final suffixSize = fontSize * 0.46;
    var suffixW = 0.0;
    if (suffix.isNotEmpty) {
      final probe = TextPainter(
        text: TextSpan(
          text: suffix,
          style: TextStyle(
            fontSize: suffixSize,
            fontWeight: FontWeight.w700,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      suffixW = probe.width + fontSize * 0.14;
    }
    final totalW = slotW * current.length + suffixW;
    var x = center.dx - totalW / 2;
    for (var i = 0; i < current.length; i++) {
      final slotCenter = Offset(x + slotW / 2, center.dy);
      final oldChar = i < prev.length ? prev[i] : ' ';
      final newChar = current[i];
      // Digits roll right-to-left with a small stagger, and
      // each slot is strictly sequential: the old digit is
      // fully out and faded (by 0.42) before its replacement
      // begins to enter (at 0.52), so the two are never
      // readable together.
      final delay = (current.length - 1 - i) * 0.045;
      final local = _clamp01((phase - delay) / (1 - delay));
      final out = _smooth(_clamp01(local / 0.42));
      final inn = _smooth(_clamp01((local - 0.52) / 0.48));
      if (oldChar == newChar || phase >= 1) {
        if (newChar != ' ') {
          _text(
            canvas,
            newChar,
            slotCenter,
            size: fontSize,
            color: color,
            weight: FontWeight.w700,
            align: TextAlign.center,
          );
        }
      } else {
        canvas.save();
        canvas.clipRect(
          Rect.fromCenter(
            center: slotCenter,
            width: slotW,
            height: fontSize * 1.22,
          ),
        );
        if (oldChar != ' ') {
          _text(
            canvas,
            oldChar,
            slotCenter +
                Offset(0, -direction * fontSize * 0.62 * out),
            size: fontSize,
            color: color,
            weight: FontWeight.w700,
            align: TextAlign.center,
            opacity: 1 - out,
          );
        }
        if (newChar != ' ') {
          _text(
            canvas,
            newChar,
            slotCenter +
                Offset(0, direction * fontSize * 0.62 * (1 - inn)),
            size: fontSize,
            color: color,
            weight: FontWeight.w700,
            align: TextAlign.center,
            opacity: inn,
          );
        }
        canvas.restore();
      }
      x += slotW;
    }
    if (suffix.isNotEmpty) {
      _text(
        canvas,
        suffix,
        Offset(x + fontSize * 0.14, center.dy + fontSize * 0.16),
        size: suffixSize,
        color: suffixColor ?? color,
        weight: FontWeight.w700,
      );
    }
  }

  // ---- Brew: a roadside tea stall -------------------------------------
  //
  // Timeline: chai boils and froths in the pot on the burner
  // (0.00-0.10), the pot lifts and tilts (0.10-0.18) and pours
  // from a height into the cutting glass (0.16-0.52), settles
  // back on the flame (0.52-0.60), the full glass steams and
  // its froth settles (0.60-0.78), then the level slowly drops
  // as it is drunk (0.78-0.96) and rests before the loop.

  void _brew(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF331A08), Color(0xFF1E0E04), Color(0xFF120701)],
      const Color(0xFFF59E0B),
      seed: 3,
      glowAt: const Offset(0.62, 0.38),
    );
    final w = size.width;
    final h = size.height;

    double fillAt(double time) {
      return _riseHoldFall(time, 0.16, 0.52, 0.78, 0.96);
    }

    final fill = fillAt(t);
    final lift = _seg(t, 0.10, 0.18) * (1 - _seg(t, 0.52, 0.60));
    final pour = _seg(t, 0.16, 0.205) * (1 - _seg(t, 0.475, 0.535));
    // Anticipation: the pot gathers and dips a fraction
    // before the lift, boil surging as it is disturbed.
    // Follow-through: it rocks on the burner after landing,
    // and steadies with a small overshoot as the pour starts.
    final gather = _pulseWindow(t, 0.055, 0.105);
    final pourSettle = _settle(t, 0.205, 0.16);
    final landSettle = _settle(t, 0.60, 0.20);
    final boil = _clamp01(0.45 + 0.55 * (1 - lift) + gather * 0.18);

    _brewStall(canvas, size);
    _brewCounter(canvas, size);
    _brewStove(canvas, size);

    // The pot travels from the burner up and over the glass on
    // a shallow arc, tilting as it goes.
    final potW = w * 0.36;
    final potH = h * 0.235;
    final stoveCenter = Offset(w * 0.335, h * 0.505);
    final pourCenter = Offset(w * 0.475, h * 0.305);
    final arc = math.sin(lift * math.pi) * h * 0.018;
    final potCenter = Offset(
      _lerp(stoveCenter.dx, pourCenter.dx, lift) - gather * w * 0.006,
      _lerp(stoveCenter.dy, pourCenter.dy, lift) -
          arc +
          gather * h * 0.010 +
          landSettle * h * 0.006,
    );
    final potAngle =
        lift * 0.60 - gather * 0.045 + pourSettle * 0.018 + landSettle * 0.030;
    final lip = potCenter +
        _rot(Offset(potW * 0.485, -potH * 0.44), potAngle);

    final glassCx = w * 0.685;
    final glassRimY = h * 0.545;
    final glassBaseY = h * 0.745;
    final surfaceY = _lerp(glassBaseY - h * 0.035, glassRimY + h * 0.012,
        fill);

    _softShadow(
      canvas,
      Offset(potCenter.dx, h * 0.685),
      potW * (1.15 - lift * 0.25) * (1 + gather * 0.06),
      h * 0.045,
      0.45 - lift * 0.18 + gather * 0.08,
    );
    _brewPot(
      canvas,
      size,
      center: potCenter,
      potW: potW,
      potH: potH,
      angle: potAngle,
      boil: boil,
      lift: lift,
    );
    if (pour > 0.01) {
      _brewStream(
        canvas,
        size,
        from: lip,
        to: Offset(glassCx, surfaceY),
        pour: pour,
      );
    }
    _brewGlass(
      canvas,
      size,
      cx: glassCx,
      rimY: glassRimY,
      baseY: glassBaseY,
      fill: fill,
      pour: pour,
    );
    _brewGarnish(canvas, size);
    // Steam from the pot always, from the glass once it is full
    // enough to be hot.
    _steam(
      canvas,
      size,
      origin: potCenter + Offset(-potW * 0.10, -potH * 0.52),
      strength: boil,
      seed: 0,
      height: h * 0.17,
    );
    if (fill > 0.3) {
      _steam(
        canvas,
        size,
        origin: Offset(glassCx, surfaceY - h * 0.01),
        strength: _clamp01((fill - 0.3) / 0.5),
        seed: 3,
        height: h * 0.15,
      );
    }
    _header(canvas, size, 'Brew', const Color(0xFFF6A44A));

    // Fill readout on the counter front, rolling per digit.
    final step = _step(0.018);
    String pct(double time) {
      final v = (fillAt(time) * 100).round();
      return v.toString().padLeft(3, ' ');
    }

    final prevPct = pct(step.stepStart - 0.018);
    final currPct = pct(step.stepStart);
    _rolling(
      canvas,
      center: Offset(w * 0.5, h * 0.875),
      prev: prevPct,
      current: currPct,
      phase: step.phase,
      fontSize: w * 0.115,
      color: Colors.white,
      suffix: '%',
      suffixColor: const Color(0xFFF6A44A),
      direction: currPct.compareTo(prevPct) >= 0 ? 1 : -1,
    );
    _text(
      canvas,
      'CUTTING CHAI',
      Offset(w * 0.5, h * 0.948),
      size: w * 0.032,
      color: Colors.white.withValues(alpha: 0.52),
      align: TextAlign.center,
      letterSpacing: 2.4,
    );
  }

  /// The stall behind the counter: plank wall, a hand-painted
  /// sign, a shelf of steel glasses and jars, and a bare warm
  /// bulb hanging on its cord.
  void _brewStall(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Vertical wall planks with gaps and grain.
    for (var i = 0; i < 9; i++) {
      final x = w * i / 9;
      canvas.drawRect(
        Rect.fromLTWH(x, 0, w / 9 - 2, h * 0.68),
        Paint()
          ..color = const Color(0xFF3D2110)
              .withValues(alpha: 0.25 + _rand(i, 301) * 0.3),
      );
      for (var g = 0; g < 3; g++) {
        final gx = x + _rand(i * 3 + g, 302) * w / 9;
        _line(
          canvas,
          Offset(gx, h * 0.04),
          Offset(gx + (_rand(g, 303) - 0.5) * 4, h * 0.66),
          const Color(0xFF59331A),
          1.1,
          alpha: 0.35,
        );
      }
    }
    // Painted sign board.
    final sign = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.045, h * 0.145, w * 0.27, h * 0.105),
      Radius.circular(w * 0.018),
    );
    canvas.drawRRect(
      sign,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF14532D), Color(0xFF0B3520)],
        ).createShader(sign.outerRect),
    );
    canvas.drawRRect(
      sign.deflate(3),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFFF6C87E).withValues(alpha: 0.75),
    );
    _text(
      canvas,
      'CHAI',
      Offset(w * 0.18, h * 0.185),
      size: w * 0.058,
      color: const Color(0xFFFDE68A),
      weight: FontWeight.w800,
      align: TextAlign.center,
      letterSpacing: 3,
    );
    _text(
      canvas,
      'HOT · FRESH',
      Offset(w * 0.18, h * 0.228),
      size: w * 0.026,
      color: Colors.white.withValues(alpha: 0.75),
      align: TextAlign.center,
      letterSpacing: 1.6,
    );
    // Shelf with steel glasses and storage jars, kept dim so it
    // reads as background depth.
    final shelfY = h * 0.335;
    canvas.drawRect(
      Rect.fromLTWH(w * 0.03, shelfY, w * 0.30, h * 0.014),
      Paint()..color = const Color(0xFF4A2A10),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.03, shelfY, w * 0.30, 2),
      Paint()..color = const Color(0xFF8A5A2B).withValues(alpha: 0.8),
    );
    for (var i = 0; i < 4; i++) {
      final gx = w * (0.065 + i * 0.052);
      final gw = w * 0.036;
      final gh = h * (0.052 + _rand(i, 304) * 0.014);
      final glass = Path()
        ..moveTo(gx, shelfY - gh)
        ..lineTo(gx + gw, shelfY - gh)
        ..lineTo(gx + gw * 0.86, shelfY)
        ..lineTo(gx + gw * 0.14, shelfY)
        ..close();
      canvas.drawPath(
        glass,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [
              Color(0xFF6B7280),
              Color(0xFFD1D5DB),
              Color(0xFF4B5563),
            ],
            stops: const [0, 0.4, 1],
          ).createShader(Rect.fromLTWH(gx, shelfY - gh, gw, gh)),
      );
    }
    // A jar of tea leaves at the end of the shelf.
    final jarX = w * 0.272;
    final jarW = w * 0.042;
    final jarH = h * 0.085;
    final jar = RRect.fromRectAndRadius(
      Rect.fromLTWH(jarX, shelfY - jarH, jarW, jarH),
      Radius.circular(w * 0.008),
    );
    canvas.drawRRect(
      jar,
      Paint()..color = const Color(0xFF3F2A12).withValues(alpha: 0.92),
    );
    for (var f = 0; f < 10; f++) {
      canvas.drawCircle(
        Offset(
          jarX + _rand(f, 305) * jarW,
          shelfY - _rand(f, 306) * jarH * 0.82,
        ),
        1.4,
        Paint()..color = const Color(0xFF86B04C).withValues(alpha: 0.75),
      );
    }
    _line(
      canvas,
      Offset(jarX + jarW * 0.22, shelfY - jarH * 0.92),
      Offset(jarX + jarW * 0.22, shelfY - jarH * 0.10),
      Colors.white,
      2.2,
      alpha: 0.28,
    );
    canvas.drawRect(
      Rect.fromLTWH(jarX - 1, shelfY - jarH - h * 0.012, jarW + 2, h * 0.014),
      Paint()..color = const Color(0xFF9CA3AF),
    );
    // Hanging bulb: cord, socket, glass envelope, filament.
    final bulb = Offset(w * 0.80, h * 0.235);
    final sway = math.sin(t * math.pi * 2 * 0.5) * w * 0.004;
    _line(
      canvas,
      Offset(w * 0.80, 0),
      bulb + Offset(sway, -h * 0.045),
      const Color(0xFF1F2937),
      2.2,
    );
    final bc = bulb + Offset(sway, 0);
    _glow(canvas, bc, w * 0.20, const Color(0xFFFBBF24), 0.55);
    canvas.drawRect(
      Rect.fromCenter(
        center: bc + Offset(0, -h * 0.038),
        width: w * 0.030,
        height: h * 0.030,
      ),
      Paint()..color = const Color(0xFF374151),
    );
    final envelope = Path()
      ..moveTo(bc.dx - w * 0.016, bc.dy - h * 0.026)
      ..cubicTo(
        bc.dx - w * 0.040,
        bc.dy - h * 0.005,
        bc.dx - w * 0.034,
        bc.dy + h * 0.038,
        bc.dx,
        bc.dy + h * 0.046,
      )
      ..cubicTo(
        bc.dx + w * 0.034,
        bc.dy + h * 0.038,
        bc.dx + w * 0.040,
        bc.dy - h * 0.005,
        bc.dx + w * 0.016,
        bc.dy - h * 0.026,
      )
      ..close();
    canvas.drawPath(
      envelope,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.1),
          colors: [
            const Color(0xFFFFF7D6).withValues(alpha: 0.98),
            const Color(0xFFFCD34D).withValues(alpha: 0.85),
            const Color(0xFFF59E0B).withValues(alpha: 0.35),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(envelope.getBounds()),
    );
    // Filament zigzag.
    final filament = Path()..moveTo(bc.dx - w * 0.014, bc.dy - h * 0.018);
    for (var i = 1; i <= 4; i++) {
      filament.lineTo(
        bc.dx - w * 0.014 + w * 0.007 * i,
        bc.dy + (i.isOdd ? h * 0.010 : -h * 0.002),
      );
    }
    _stroke(canvas, filament, const Color(0xFFFFFBEB), 1.8);
  }

  /// Wooden counter: a perspective top the stove and glass sit
  /// on, and a plank front that carries the readout.
  void _brewCounter(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final backY = h * 0.665;
    final frontY = h * 0.775;
    // Counter top in perspective.
    final top = Path()
      ..moveTo(0, backY)
      ..lineTo(w, backY)
      ..lineTo(w, frontY)
      ..lineTo(0, frontY)
      ..close();
    canvas.drawPath(
      top,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF5C3617), Color(0xFF7A4A21)],
        ).createShader(Rect.fromLTWH(0, backY, w, frontY - backY)),
    );
    // Plank seams running front to back, converging slightly.
    for (var i = 0; i <= 6; i++) {
      final bx = w * i / 6;
      final fx = w * 0.5 + (bx - w * 0.5) * 1.18;
      _line(
        canvas,
        Offset(bx, backY),
        Offset(fx, frontY),
        const Color(0xFF2E1A08),
        1.6,
        alpha: 0.55,
      );
    }
    // Grain streaks and old chai ring stains on the top.
    for (var i = 0; i < 22; i++) {
      final y = backY + _rand(i, 311) * (frontY - backY);
      final x = _rand(i, 312) * w * 0.75;
      _line(
        canvas,
        Offset(x, y),
        Offset(x + w * (0.08 + _rand(i, 313) * 0.22), y),
        const Color(0xFF9A6836),
        1.1,
        alpha: 0.16 + _rand(i, 314) * 0.16,
      );
    }
    for (var i = 0; i < 3; i++) {
      final cx = w * (0.16 + i * 0.30);
      final cy = backY + (frontY - backY) * (0.45 + _rand(i, 315) * 0.4);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: w * 0.085,
          height: h * 0.020,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = const Color(0xFF3A2008).withValues(alpha: 0.4),
      );
    }
    // Warm pool of bulb light on the counter.
    final pool = Rect.fromCenter(
      center: Offset(w * 0.58, h * 0.72),
      width: w * 1.0,
      height: h * 0.20,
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
    // Counter front: vertical planks, darker, with a top edge
    // highlight where the top overhangs.
    final front = Rect.fromLTWH(0, frontY, w, h - frontY);
    canvas.drawRect(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF3E2410), Color(0xFF1D0E04)],
        ).createShader(front),
    );
    for (var i = 0; i <= 7; i++) {
      final x = w * i / 7;
      _line(
        canvas,
        Offset(x, frontY),
        Offset(x, h),
        Colors.black,
        1.6,
        alpha: 0.4,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(0, frontY, w, 3),
      Paint()..color = const Color(0xFFB07B3F).withValues(alpha: 0.85),
    );
  }

  /// The gas burner under the pot: iron frame, ring of blue
  /// flame cones flickering, control knob and rubber pipe.
  void _brewStove(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.335;
    final ringY = h * 0.632;
    // Flame glow first, so it lights the counter around it.
    final flicker = 0.85 + 0.15 * math.sin(t * math.pi * 2 * 9);
    _glow(
      canvas,
      Offset(cx, ringY),
      w * 0.21,
      const Color(0xFF3B82F6),
      0.34 * flicker,
    );
    // Stove body: a squat iron box in perspective.
    final body = Path()
      ..moveTo(cx - w * 0.175, h * 0.685)
      ..lineTo(cx - w * 0.155, ringY + h * 0.012)
      ..lineTo(cx + w * 0.155, ringY + h * 0.012)
      ..lineTo(cx + w * 0.175, h * 0.685)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF111827),
            Color(0xFF374151),
            Color(0xFF1F2937),
            Color(0xFF0B1120),
          ],
          stops: const [0, 0.38, 0.7, 1],
        ).createShader(body.getBounds()),
    );
    // Burner ring and grate bars.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, ringY + h * 0.008),
        width: w * 0.30,
        height: h * 0.034,
      ),
      Paint()..color = const Color(0xFF0F172A),
    );
    for (var i = -2; i <= 2; i++) {
      _line(
        canvas,
        Offset(cx + i * w * 0.055, ringY - h * 0.006),
        Offset(cx + i * w * 0.055, ringY + h * 0.022),
        const Color(0xFF4B5563),
        3.2,
      );
    }
    // Blue flame cones around the ring, each flickering on its
    // own phase, pale core inside a deeper blue sheath.
    for (var i = 0; i < 13; i++) {
      final f = i / 12;
      final fx = cx + (f - 0.5) * w * 0.255;
      final edge = 1 - (f - 0.5).abs() * 0.9;
      final wob = 0.82 +
          0.18 * math.sin(t * math.pi * 2 * 11 + i * 1.93) +
          0.08 * math.sin(t * math.pi * 2 * 23 + i * 4.1);
      final fh = h * 0.052 * edge * wob;
      final fw = w * 0.016;
      final base = Offset(fx, ringY + h * 0.010);
      final lean = math.sin(t * math.pi * 2 * 7 + i * 2.2) * w * 0.003;
      final flame = Path()
        ..moveTo(base.dx - fw, base.dy)
        ..quadraticBezierTo(
          base.dx - fw * 0.55,
          base.dy - fh * 0.62,
          base.dx + lean,
          base.dy - fh,
        )
        ..quadraticBezierTo(
          base.dx + fw * 0.55,
          base.dy - fh * 0.62,
          base.dx + fw,
          base.dy,
        )
        ..close();
      canvas.drawPath(
        flame,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              const Color(0xFF1D4ED8).withValues(alpha: 0.95),
              const Color(0xFF38BDF8).withValues(alpha: 0.85),
              const Color(0xFFBAE6FD).withValues(alpha: 0.25),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(flame.getBounds()),
      );
      // Pale inner cone.
      final core = Path()
        ..moveTo(base.dx - fw * 0.45, base.dy)
        ..quadraticBezierTo(
          base.dx - fw * 0.25,
          base.dy - fh * 0.34,
          base.dx + lean * 0.6,
          base.dy - fh * 0.55,
        )
        ..quadraticBezierTo(
          base.dx + fw * 0.25,
          base.dy - fh * 0.34,
          base.dx + fw * 0.45,
          base.dy,
        )
        ..close();
      canvas.drawPath(
        core,
        Paint()..color = const Color(0xFFE0F2FE).withValues(alpha: 0.9),
      );
    }
    // Control knob and the rubber gas pipe curling away.
    final knob = Offset(cx + w * 0.115, h * 0.668);
    canvas.drawCircle(
      knob,
      w * 0.020,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: const [Color(0xFF6B7280), Color(0xFF111827)],
        ).createShader(Rect.fromCircle(center: knob, radius: w * 0.02)),
    );
    _line(
      canvas,
      knob,
      knob + Offset(w * 0.011, -h * 0.010),
      const Color(0xFFF87171),
      2.4,
    );
    _stroke(
      canvas,
      Path()
        ..moveTo(cx + w * 0.17, h * 0.672)
        ..cubicTo(
          cx + w * 0.26,
          h * 0.66,
          cx + w * 0.30,
          h * 0.71,
          cx + w * 0.38,
          h * 0.735,
        ),
      const Color(0xFF7F1D1D),
      w * 0.016,
    );
    _stroke(
      canvas,
      Path()
        ..moveTo(cx + w * 0.17, h * 0.668)
        ..cubicTo(
          cx + w * 0.26,
          h * 0.656,
          cx + w * 0.30,
          h * 0.705,
          cx + w * 0.38,
          h * 0.73,
        ),
      const Color(0xFFDC2626),
      w * 0.006,
      alpha: 0.7,
    );
  }

  /// The aluminium pot: brushed and dented metal, soot-darkened
  /// base, rolled rim, wire handles, and chai boiling inside
  /// with a froth ring that climbs as the boil strengthens. A
  /// striped cloth grips the handle while it is lifted.
  void _brewPot(
    Canvas canvas,
    Size size, {
    required Offset center,
    required double potW,
    required double potH,
    required double angle,
    required double boil,
    required double lift,
  }) {
    final w = size.width;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final left = -potW / 2;
    final right = potW / 2;
    final top = -potH / 2;
    final bottom = potH / 2;
    // Wire handles on both sides.
    for (final side in [-1.0, 1.0]) {
      final hx = side * potW * 0.50;
      _stroke(
        canvas,
        Path()
          ..moveTo(hx, top + potH * 0.16)
          ..cubicTo(
            hx + side * potW * 0.13,
            top + potH * 0.10,
            hx + side * potW * 0.14,
            top + potH * 0.42,
            hx + side * potW * 0.02,
            top + potH * 0.50,
          ),
        const Color(0xFF9CA3AF),
        w * 0.011,
      );
      _stroke(
        canvas,
        Path()
          ..moveTo(hx, top + potH * 0.16)
          ..cubicTo(
            hx + side * potW * 0.13,
            top + potH * 0.10,
            hx + side * potW * 0.14,
            top + potH * 0.42,
            hx + side * potW * 0.02,
            top + potH * 0.50,
          ),
        const Color(0xFFE5E7EB),
        w * 0.004,
        alpha: 0.8,
      );
    }
    // Body: slightly bellied cylinder, narrower at the base.
    final body = Path()
      ..moveTo(left, top)
      ..cubicTo(
        left - potW * 0.012,
        top + potH * 0.42,
        left + potW * 0.045,
        bottom - potH * 0.10,
        left + potW * 0.16,
        bottom,
      )
      ..lineTo(right - potW * 0.16, bottom)
      ..cubicTo(
        right - potW * 0.045,
        bottom - potH * 0.10,
        right + potW * 0.012,
        top + potH * 0.42,
        right,
        top,
      )
      ..close();
    final bodyRect = Rect.fromLTRB(left, top, right, bottom);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF4B5563),
            Color(0xFF9CA3AF),
            Color(0xFFF3F4F6),
            Color(0xFFD1D5DB),
            Color(0xFF8A6D4B),
            Color(0xFF374151),
          ],
          stops: const [0, 0.18, 0.38, 0.58, 0.84, 1],
        ).createShader(bodyRect),
    );
    canvas.save();
    canvas.clipPath(body);
    // Brushed horizontal turning lines.
    for (var i = 0; i < 16; i++) {
      final y = top + potH * (0.08 + i * 0.055);
      _line(
        canvas,
        Offset(left, y),
        Offset(right, y),
        i.isEven ? Colors.white : const Color(0xFF6B7280),
        1.0,
        alpha: 0.10 + _rand(i, 321) * 0.10,
      );
    }
    // Dents: soft dark arcs with a bright lower lip.
    for (var i = 0; i < 5; i++) {
      final dx = left + potW * (0.18 + _rand(i, 322) * 0.64);
      final dy = top + potH * (0.30 + _rand(i, 323) * 0.5);
      final dr = potW * (0.05 + _rand(i, 324) * 0.05);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(dx, dy), radius: dr),
        math.pi * 1.05,
        math.pi * 0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = const Color(0xFF374151).withValues(alpha: 0.35),
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(dx, dy + 2), radius: dr),
        math.pi * 0.1,
        math.pi * 0.8,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white.withValues(alpha: 0.4),
      );
    }
    // Chai drips dried down the front.
    for (var i = 0; i < 4; i++) {
      final dx = left + potW * (0.24 + _rand(i, 325) * 0.55);
      final len = potH * (0.16 + _rand(i, 326) * 0.3);
      _line(
        canvas,
        Offset(dx, top + potH * 0.06),
        Offset(dx + (_rand(i, 327) - 0.5) * 3, top + potH * 0.06 + len),
        const Color(0xFF92400E),
        w * 0.007,
        alpha: 0.35,
      );
    }
    // Soot and heat tint creeping up from the base.
    final soot = Rect.fromLTRB(left, bottom - potH * 0.34, right, bottom);
    canvas.drawRect(
      soot,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF78350F).withValues(alpha: 0),
            const Color(0xFF451A03).withValues(alpha: 0.55),
            Colors.black.withValues(alpha: 0.8),
          ],
          stops: const [0, 0.6, 1],
        ).createShader(soot),
    );
    // Vertical specular band.
    canvas.drawRect(
      Rect.fromLTWH(
        left + potW * 0.27,
        top + potH * 0.05,
        potW * 0.075,
        potH * 0.86,
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.55),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(bodyRect),
    );
    canvas.restore();
    // Rolled rim and the chai surface inside it.
    final rimRect = Rect.fromCenter(
      center: Offset(0, top),
      width: potW,
      height: potH * 0.20,
    );
    canvas.drawOval(
      rimRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF6B7280),
            Color(0xFFF9FAFB),
            Color(0xFF9CA3AF),
            Color(0xFF4B5563),
          ],
          stops: const [0, 0.38, 0.72, 1],
        ).createShader(rimRect),
    );
    final surface = rimRect.deflate(w * 0.014);
    canvas.drawOval(
      surface,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.2, -0.3),
          colors: const [
            Color(0xFFF2B25C),
            Color(0xFFC47A24),
            Color(0xFF7A3E0E),
            Color(0xFF4A2408),
          ],
          stops: const [0, 0.5, 0.85, 1],
        ).createShader(surface),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(surface));
    // Boiling bubbles: each swells, then pops, on its own phase.
    final bubbleCount = (10 + boil * 16).round();
    for (var i = 0; i < bubbleCount; i++) {
      final phase = (t * (1.6 + boil * 1.8) + _rand(i, 331)) % 1.0;
      final bx = (_rand(i, 332) - 0.5) * surface.width * 0.86;
      final by = top + (_rand(i, 333) - 0.5) * surface.height * 0.72;
      final br = w * (0.006 + _rand(i, 334) * 0.013) *
          math.sin(phase * math.pi) *
          (0.5 + boil * 0.7);
      if (br < 0.6) continue;
      canvas.drawCircle(
        Offset(bx, by),
        br,
        Paint()
          ..color =
              const Color(0xFFFDE0B0).withValues(alpha: 0.35 + boil * 0.4),
      );
      canvas.drawCircle(
        Offset(bx - br * 0.3, by - br * 0.3),
        br * 0.32,
        Paint()..color = Colors.white.withValues(alpha: 0.75),
      );
    }
    // Froth ring hugging the wall, thicker as the boil climbs.
    for (var i = 0; i < 26; i++) {
      final a = i / 26 * math.pi * 2;
      final rr = 0.88 + _rand(i, 335) * 0.08;
      final fx = math.cos(a) * surface.width / 2 * rr;
      final fy = top + math.sin(a) * surface.height / 2 * rr;
      final fr = w * (0.008 + _rand(i, 336) * 0.010) * (0.6 + boil * 0.6);
      canvas.drawCircle(
        Offset(fx, fy),
        fr,
        Paint()
          ..color = const Color(0xFFF7DCAE)
              .withValues(alpha: 0.55 + boil * 0.35),
      );
    }
    canvas.restore();
    // Front rim highlight.
    canvas.drawArc(
      rimRect,
      math.pi * 0.06,
      math.pi * 0.88,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.009
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.65),
    );
    // Striped cloth over the far handle while the pot is lifted.
    if (lift > 0.03) {
      canvas.save();
      canvas.translate(left - potW * 0.06, top + potH * 0.20);
      canvas.rotate(0.25);
      final cloth = RRect.fromRectAndRadius(
        Rect.fromLTWH(-potW * 0.10, -potH * 0.05, potW * 0.20, potH * 0.34),
        Radius.circular(w * 0.02),
      );
      canvas.drawRRect(
        cloth,
        Paint()
          ..color =
              const Color(0xFFF3E2C7).withValues(alpha: 0.95 * lift),
      );
      for (var i = 0; i < 4; i++) {
        canvas.drawRect(
          Rect.fromLTWH(
            -potW * 0.10,
            -potH * 0.05 + i * potH * 0.085,
            potW * 0.20,
            potH * 0.030,
          ),
          Paint()
            ..color =
                const Color(0xFFDC2626).withValues(alpha: 0.8 * lift),
        );
      }
      canvas.restore();
    }
    canvas.restore();
  }

  /// The pour: a tapered amber stream falling from a height,
  /// thinning as it accelerates, with a bright core, splash
  /// droplets and ripple rings where it lands in the glass.
  void _brewStream(
    Canvas canvas,
    Size size, {
    required Offset from,
    required Offset to,
    required double pour,
  }) {
    final w = size.width;
    final h = size.height;
    final wobble = math.sin(t * math.pi * 2 * 6) * w * 0.0024;
    final bottom = Offset(to.dx + wobble, to.dy);
    // The stream leaves the lip at an angle, then gravity
    // straightens it into a vertical fall.
    final ctrl = Offset(
      from.dx + w * 0.045 * pour,
      from.dy + (bottom.dy - from.dy) * 0.30,
    );
    final topHalf = w * 0.0135 * pour;
    final botHalf = w * 0.0060 * pour;
    final stream = Path()
      ..moveTo(from.dx - topHalf, from.dy)
      ..quadraticBezierTo(
        ctrl.dx - topHalf * 0.7,
        ctrl.dy,
        bottom.dx - botHalf,
        bottom.dy,
      )
      ..lineTo(bottom.dx + botHalf, bottom.dy)
      ..quadraticBezierTo(
        ctrl.dx + topHalf * 0.7,
        ctrl.dy,
        from.dx + topHalf,
        from.dy,
      )
      ..close();
    canvas.drawPath(
      stream,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF92400E).withValues(alpha: 0.9 * pour),
            const Color(0xFFD97706).withValues(alpha: 0.95 * pour),
            const Color(0xFFF59E0B).withValues(alpha: 0.95 * pour),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(stream.getBounds()),
    );
    // Bright core and a darker trailing edge.
    _stroke(
      canvas,
      Path()
        ..moveTo(from.dx - topHalf * 0.35, from.dy + 2)
        ..quadraticBezierTo(
          ctrl.dx - topHalf * 0.3,
          ctrl.dy,
          bottom.dx - botHalf * 0.3,
          bottom.dy,
        ),
      const Color(0xFFFDE68A),
      w * 0.004,
      alpha: 0.8 * pour,
    );
    // Stray droplets breaking off the stream as it falls.
    for (var i = 0; i < 6; i++) {
      final phase = (t * 2.6 + _rand(i, 341)) % 1.0;
      final dy = _lerp(from.dy, bottom.dy, phase * phase);
      final dx = _lerp(from.dx, bottom.dx, phase) +
          (_rand(i, 342) - 0.5) * w * 0.035 * phase;
      canvas.drawCircle(
        Offset(dx, dy),
        w * 0.0042 * (1 - phase * 0.4),
        Paint()
          ..color =
              const Color(0xFFFBBF24).withValues(alpha: 0.85 * pour),
      );
    }
    // Ripple rings and splash crown at the impact point.
    for (var i = 0; i < 3; i++) {
      final phase = (t * 3.4 + i / 3) % 1.0;
      final rx = w * (0.016 + phase * 0.075);
      canvas.drawOval(
        Rect.fromCenter(
          center: bottom,
          width: rx * 2,
          height: rx * 0.40,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..color = const Color(0xFFFDE68A)
              .withValues(alpha: (1 - phase) * 0.6 * pour),
      );
    }
    for (var i = 0; i < 8; i++) {
      final phase = (t * 5.2 + _rand(i, 343)) % 1.0;
      final dir = _rand(i, 344) > 0.5 ? 1.0 : -1.0;
      final dx = dir * phase * w * (0.025 + _rand(i, 345) * 0.05);
      final dy = -math.sin(phase * math.pi) * h * 0.030;
      canvas.drawCircle(
        Offset(bottom.dx + dx, bottom.dy + dy),
        w * 0.0048 * (1 - phase * 0.5),
        Paint()
          ..color =
              const Color(0xFFFBBF24).withValues(alpha: 0.9 * pour),
      );
    }
  }

  /// The cutting-chai glass: fluted, thick-based, filling with
  /// layered amber chai under a creamy froth cap, condensation
  /// beading on the outside and residue rings as it empties.
  void _brewGlass(
    Canvas canvas,
    Size size, {
    required double cx,
    required double rimY,
    required double baseY,
    required double fill,
    required double pour,
  }) {
    final w = size.width;
    final h = size.height;
    final topW = w * 0.205;
    final botW = w * 0.158;
    final glassH = baseY - rimY;
    _softShadow(
      canvas,
      Offset(cx, baseY + h * 0.012),
      topW * 1.45,
      h * 0.040,
      0.5,
    );
    // Saucer-less stall glass sits straight on the counter; a
    // warm reflection pool under it.
    final pool = Rect.fromCenter(
      center: Offset(cx, baseY + h * 0.006),
      width: topW * 1.5,
      height: h * 0.045,
    );
    canvas.drawOval(
      pool,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF59E0B).withValues(alpha: 0.16 + fill * 0.14),
            const Color(0xFFF59E0B).withValues(alpha: 0),
          ],
        ).createShader(pool),
    );
    // Glass outline: straight fluted sides, heavy base.
    final outline = Path()
      ..moveTo(cx - topW / 2, rimY)
      ..lineTo(cx - botW / 2, baseY - glassH * 0.07)
      ..quadraticBezierTo(
        cx - botW / 2,
        baseY,
        cx - botW / 2 + w * 0.02,
        baseY,
      )
      ..lineTo(cx + botW / 2 - w * 0.02, baseY)
      ..quadraticBezierTo(
        cx + botW / 2,
        baseY,
        cx + botW / 2,
        baseY - glassH * 0.07,
      )
      ..lineTo(cx + topW / 2, rimY)
      ..close();
    // Back wall of the glass, faintly green-tinted.
    canvas.drawPath(
      outline,
      Paint()..color = const Color(0xFFD9E8E2).withValues(alpha: 0.16),
    );
    canvas.save();
    canvas.clipPath(outline);
    if (fill > 0.005) {
      // Surface slosh: the level rocks while the stream lands
      // and keeps rocking, decaying, after the pour stops.
      final slosh = math.sin(t * math.pi * 2 * 3.2) * h * 0.004 * pour +
          _settle(t, 0.535, 0.22) * h * 0.006 * fill;
      final surfaceY =
          _lerp(baseY - h * 0.035, rimY + h * 0.012, fill) + slosh;
      // Chai body: deep amber at the base, milky gold above,
      // with slow lighter swirls while it is being poured.
      final chaiRect = Rect.fromLTRB(
        cx - topW / 2,
        surfaceY,
        cx + topW / 2,
        baseY,
      );
      canvas.drawRect(
        chaiRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [
              Color(0xFFF2B25C),
              Color(0xFFD97706),
              Color(0xFF92400E),
              Color(0xFF5C2A06),
            ],
            stops: const [0, 0.35, 0.75, 1],
          ).createShader(chaiRect),
      );
      // Milky swirl bands drifting through the chai.
      for (var i = 0; i < 4; i++) {
        final fy = surfaceY +
            (baseY - surfaceY) * (0.18 + i * 0.22) +
            math.sin(t * math.pi * 2 * 1.5 + i * 1.8) * h * 0.006 *
                (0.3 + pour);
        final swirl = Path()
          ..moveTo(cx - topW / 2, fy)
          ..cubicTo(
            cx - topW * 0.18,
            fy - h * 0.016,
            cx + topW * 0.16,
            fy + h * 0.016,
            cx + topW / 2,
            fy - h * 0.006,
          )
          ..lineTo(cx + topW / 2, fy + h * 0.020)
          ..cubicTo(
            cx + topW * 0.16,
            fy + h * 0.034,
            cx - topW * 0.18,
            fy + h * 0.002,
            cx - topW / 2,
            fy + h * 0.020,
          )
          ..close();
        canvas.drawPath(
          swirl,
          Paint()
            ..color = const Color(0xFFFDE0B0)
                .withValues(alpha: 0.10 + pour * 0.14),
        );
      }
      // Froth cap: creamy band with bubbles, doming slightly
      // while the pour agitates it, settling flat after.
      final frothH = h * (0.016 + pour * 0.014) * _clamp01(fill * 3);
      final froth = Path()
        ..moveTo(cx - topW / 2, surfaceY + frothH + slosh * 0.8)
        ..quadraticBezierTo(
          cx,
          surfaceY - frothH * (0.7 + pour * 0.8),
          cx + topW / 2,
          surfaceY + frothH - slosh * 0.8,
        )
        ..lineTo(cx + topW / 2, surfaceY + frothH * 1.7 - slosh * 0.8)
        ..quadraticBezierTo(
          cx,
          surfaceY + frothH * 0.9,
          cx - topW / 2,
          surfaceY + frothH * 1.7,
        )
        ..close();
      canvas.drawPath(
        froth,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [Color(0xFFFFF3D6), Color(0xFFF2C078)],
          ).createShader(froth.getBounds()),
      );
      for (var i = 0; i < 18; i++) {
        final bx = cx + (_rand(i, 351) - 0.5) * topW * 0.88;
        final by = surfaceY +
            (_rand(i, 352) - 0.35) * frothH * 1.5 +
            math.sin(t * math.pi * 2 * 3 + i * 2.1) * 0.8 * pour;
        canvas.drawCircle(
          Offset(bx, by),
          w * (0.004 + _rand(i, 353) * 0.007),
          Paint()
            ..color = const Color(0xFFFFFBEB)
                .withValues(alpha: 0.55 + _rand(i, 354) * 0.35),
        );
      }
    }
    // Residue rings left on the glass as the level falls.
    if (fill < 0.92 && fill > 0.02) {
      for (var i = 0; i < 3; i++) {
        final ry = rimY + glassH * (0.14 + i * 0.16);
        final levelY = _lerp(baseY - h * 0.035, rimY + h * 0.012, fill);
        if (ry < levelY - h * 0.01) {
          final rw = _lerp(topW, botW, (ry - rimY) / glassH);
          _line(
            canvas,
            Offset(cx - rw / 2 + 3, ry),
            Offset(cx + rw / 2 - 3, ry),
            const Color(0xFFF2C078),
            2.0,
            alpha: 0.30 - i * 0.07,
          );
        }
      }
    }
    // Fluted ribs down the glass.
    for (var i = 0; i < 7; i++) {
      final f = i / 6;
      final tx = cx + (f - 0.5) * topW * 0.92;
      final bx = cx + (f - 0.5) * botW * 0.92;
      _line(
        canvas,
        Offset(tx, rimY + glassH * 0.04),
        Offset(bx, baseY - glassH * 0.10),
        Colors.white,
        w * 0.006,
        alpha: 0.10 + 0.10 * math.sin(f * math.pi),
      );
      _line(
        canvas,
        Offset(tx + w * 0.008, rimY + glassH * 0.04),
        Offset(bx + w * 0.008, baseY - glassH * 0.10),
        const Color(0xFF134E4A),
        w * 0.004,
        alpha: 0.12,
      );
    }
    // Thick base with refraction brightening.
    final baseRect = Rect.fromLTRB(
      cx - botW / 2,
      baseY - glassH * 0.11,
      cx + botW / 2,
      baseY,
    );
    canvas.drawRect(
      baseRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFE7F2EC).withValues(alpha: 0.10),
            const Color(0xFFE7F2EC).withValues(alpha: 0.42),
          ],
        ).createShader(baseRect),
    );
    canvas.restore();
    // Rim ellipse and front lip.
    final rimRect = Rect.fromCenter(
      center: Offset(cx, rimY),
      width: topW,
      height: glassH * 0.11,
    );
    canvas.drawOval(
      rimRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.008
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.drawArc(
      rimRect,
      math.pi * 0.05,
      math.pi * 0.9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.010
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.85),
    );
    // Side highlights and condensation beads.
    _line(
      canvas,
      Offset(cx - topW * 0.36, rimY + glassH * 0.10),
      Offset(cx - botW * 0.36, baseY - glassH * 0.16),
      Colors.white,
      w * 0.012,
      alpha: 0.38,
    );
    _line(
      canvas,
      Offset(cx + topW * 0.40, rimY + glassH * 0.14),
      Offset(cx + botW * 0.40, baseY - glassH * 0.20),
      Colors.white,
      w * 0.007,
      alpha: 0.22,
    );
    for (var i = 0; i < 16; i++) {
      final f = _rand(i, 361);
      final y = rimY + glassH * (0.16 + f * 0.62);
      final halfW = _lerp(topW, botW, (y - rimY) / glassH) / 2;
      final x = cx + (_rand(i, 362) - 0.5) * 2 * halfW * 0.82;
      final r = w * (0.0035 + _rand(i, 363) * 0.004);
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
      canvas.drawCircle(
        Offset(x - r * 0.3, y - r * 0.3),
        r * 0.4,
        Paint()..color = Colors.white.withValues(alpha: 0.8),
      );
    }
  }

  /// Ginger, cardamom and a tea strainer on the counter — the
  /// ingredients that make it masala chai.
  void _brewGarnish(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Ginger rhizome: knobbly tan lobes with a pale cut face.
    final g = Offset(w * 0.155, h * 0.728);
    _softShadow(canvas, g + Offset(0, h * 0.018), w * 0.17, h * 0.03, 0.5);
    const lobes = <(double, double, double, double)>[
      (-0.045, 0.004, 0.052, 0.030),
      (-0.008, -0.010, 0.058, 0.036),
      (0.034, 0.002, 0.050, 0.030),
      (0.012, 0.014, 0.046, 0.026),
      (-0.028, 0.016, 0.040, 0.024),
    ];
    for (var i = 0; i < lobes.length; i++) {
      final rect = Rect.fromCenter(
        center: g + Offset(w * lobes[i].$1, h * lobes[i].$2),
        width: w * lobes[i].$3,
        height: h * lobes[i].$4,
      );
      canvas.drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.45),
            colors: const [
              Color(0xFFE8C896),
              Color(0xFFC69A5E),
              Color(0xFF8A6238),
            ],
            stops: const [0, 0.6, 1],
          ).createShader(rect),
      );
      // Skin rings on each lobe.
      canvas.drawArc(
        rect.deflate(w * 0.008),
        math.pi * 0.15,
        math.pi * 0.7,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = const Color(0xFF8A6238).withValues(alpha: 0.55),
      );
    }
    // Cut face showing pale fibrous flesh.
    final cut = Rect.fromCenter(
      center: g + Offset(w * 0.058, h * 0.010),
      width: w * 0.034,
      height: h * 0.030,
    );
    canvas.drawOval(cut, Paint()..color = const Color(0xFFF2DFB2));
    canvas.drawOval(
      cut.deflate(w * 0.006),
      Paint()..color = const Color(0xFFF7EBC8),
    );
    for (var i = 0; i < 6; i++) {
      final a = i / 6 * math.pi * 2;
      _line(
        canvas,
        cut.center,
        cut.center + Offset(math.cos(a) * w * 0.011, math.sin(a) * h * 0.010),
        const Color(0xFFD9BE82),
        1.0,
        alpha: 0.7,
      );
    }
    // Cardamom pods scattered near the glass: green, ribbed,
    // pointed at both ends.
    const pods = <(double, double, double)>[
      (0.545, 0.748, 0.5),
      (0.578, 0.760, -0.4),
      (0.520, 0.762, 1.1),
      (0.815, 0.752, 0.9),
      (0.848, 0.738, -0.7),
    ];
    for (final pod in pods) {
      final c = Offset(w * pod.$1, h * pod.$2);
      _softShadow(canvas, c + Offset(0, h * 0.008), w * 0.045, h * 0.014, 0.45);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(pod.$3);
      final len = w * 0.042;
      final wid = w * 0.017;
      final shape = Path()
        ..moveTo(-len / 2, 0)
        ..quadraticBezierTo(-len * 0.1, -wid, len / 2, 0)
        ..quadraticBezierTo(-len * 0.1, wid, -len / 2, 0)
        ..close();
      canvas.drawPath(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [
              Color(0xFF86B04C),
              Color(0xFF4D7C2A),
              Color(0xFF2F5218),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(shape.getBounds()),
      );
      for (var r = -1; r <= 1; r++) {
        _stroke(
          canvas,
          Path()
            ..moveTo(-len * 0.42, r * wid * 0.34)
            ..quadraticBezierTo(0, r * wid * 0.52, len * 0.42, r * wid * 0.2),
          const Color(0xFF2F5218),
          1.0,
          alpha: 0.65,
        );
      }
      _line(
        canvas,
        Offset(-len * 0.3, -wid * 0.4),
        Offset(len * 0.25, -wid * 0.3),
        Colors.white,
        1.4,
        alpha: 0.4,
      );
      canvas.restore();
    }
    // Tea strainer resting by the stove: mesh bowl and handle.
    final st = Offset(w * 0.265, h * 0.742);
    _softShadow(canvas, st + Offset(0, h * 0.010), w * 0.11, h * 0.02, 0.45);
    _line(
      canvas,
      st + Offset(w * 0.035, 0),
      st + Offset(w * 0.115, h * 0.016),
      const Color(0xFF9CA3AF),
      w * 0.010,
    );
    canvas.drawOval(
      Rect.fromCenter(center: st, width: w * 0.085, height: h * 0.030),
      Paint()
        ..shader = RadialGradient(
          colors: const [Color(0xFF6B4A26), Color(0xFF3A2812)],
        ).createShader(
          Rect.fromCenter(center: st, width: w * 0.085, height: h * 0.03),
        ),
    );
    canvas.drawOval(
      Rect.fromCenter(center: st, width: w * 0.085, height: h * 0.030),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFFD1D5DB),
    );
    for (var i = -3; i <= 3; i++) {
      _line(
        canvas,
        st + Offset(i * w * 0.011, -h * 0.012),
        st + Offset(i * w * 0.011, h * 0.012),
        const Color(0xFFD1D5DB),
        0.8,
        alpha: 0.5,
      );
    }
  }

  /// Layered steam: soft gradient puffs that curl as they rise
  /// and dissolve, with a faint defined curl inside the plume.
  /// No blur filter — the radial gradients do the softening.
  void _steam(
    Canvas canvas,
    Size size, {
    required Offset origin,
    required double strength,
    required int seed,
    required double height,
  }) {
    final w = size.width;
    if (strength <= 0.02) return;
    for (var i = 0; i < 3; i++) {
      final baseX = origin.dx + (i - 1) * w * 0.045;
      for (var s = 0; s < 7; s++) {
        final rise = (t * 0.85 + i * 0.31 + s * 0.145 + seed * 0.17) % 1.0;
        final y = origin.dy - rise * height;
        final x = baseX +
            math.sin(rise * 5.4 + i * 2.2 + seed) * w * 0.030 * rise +
            rise * w * 0.022;
        final fade = math.sin(rise * math.pi);
        final r = w * (0.020 + rise * 0.045);
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Colors.white.withValues(alpha: 0.16 * fade * strength),
                Colors.white.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(center: Offset(x, y), radius: r),
            ),
        );
      }
      final sway = math.sin(t * math.pi * 2 * 1.4 + i * 2.2 + seed) * w * 0.016;
      _stroke(
        canvas,
        Path()
          ..moveTo(baseX, origin.dy)
          ..cubicTo(
            baseX + sway,
            origin.dy - height * 0.36,
            baseX - sway,
            origin.dy - height * 0.68,
            baseX + sway * 0.6 + w * 0.018,
            origin.dy - height,
          ),
        Colors.white,
        w * 0.008,
        alpha: 0.16 * strength,
      );
    }
  }

  // ---- Line B: a train arriving at the station -------------------------
  //
  // Each station gets a quarter of the loop. The train brakes
  // in from the left (0.00-0.34 of the quarter), doors slide
  // open (0.36-0.44), it dwells while passengers board
  // (0.44-0.62), doors close (0.62-0.70) and it accelerates
  // away to the right (0.70-1.00). The next station's sign is
  // already up as the next train arrives, so the loop runs
  // Lakeside, Old Town, Museum, Harbour and back without ever
  // snapping around.

  void _lineB(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF0B3B3F), Color(0xFF06272B), Color(0xFF04191D)],
      const Color(0xFF14B8A6),
      seed: 7,
      glowAt: const Offset(0.5, 0.36),
    );
    final w = size.width;
    final h = size.height;
    const stations = ['Lakeside', 'Old Town', 'Museum', 'Harbour'];
    final stationIndex = (t * 4).floor().clamp(0, 3).toInt();
    final u = (t * 4) % 1.0;

    // Train centre: braking in, dwelling, accelerating out.
    final double trainCx;
    final double speed;
    if (u < 0.34) {
      final f = _easeOut(u / 0.34);
      trainCx = _lerp(-w * 0.58, w * 0.5, f);
      speed = 1 - u / 0.34;
    } else if (u < 0.70) {
      trainCx = w * 0.5;
      speed = 0;
    } else {
      final f = _easeIn((u - 0.70) / 0.30);
      trainCx = _lerp(w * 0.5, w * 1.58, f);
      speed = (u - 0.70) / 0.30;
    }
    final doors = _seg(u, 0.36, 0.44) * (1 - _seg(u, 0.62, 0.70));
    final dwelling = u >= 0.34 && u < 0.70;

    _lineBackdrop(canvas, size, stations[stationIndex], u);
    _lineTrack(canvas, size, dwelling);
    _lineTrain(
      canvas,
      size,
      centerX: trainCx,
      speed: speed,
      doors: doors,
      station: stations[stationIndex],
    );
    _linePlatform(canvas, size, doors, u);
    _header(canvas, size, 'Line B', const Color(0xFF5EEAD4));

    // Live value: the station, its status, and the line of
    // stops with the current one lit.
    final status = u < 0.34
        ? 'Arriving'
        : u < 0.44
            ? 'Doors opening'
            : u < 0.62
                ? 'Now boarding'
                : u < 0.70
                    ? 'Doors closing'
                    : 'Departing';
    _text(
      canvas,
      stations[stationIndex],
      Offset(w * 0.5, h * 0.905),
      size: w * 0.068,
      weight: FontWeight.w700,
      align: TextAlign.center,
    );
    _text(
      canvas,
      status.toUpperCase(),
      Offset(w * 0.5, h * 0.945),
      size: w * 0.028,
      color: const Color(0xFF5EEAD4).withValues(alpha: 0.9),
      align: TextAlign.center,
      letterSpacing: 2.0,
    );
    final dotY = h * 0.978;
    final dotGap = w * 0.16;
    final dotStart = w * 0.5 - dotGap * 1.5;
    _line(
      canvas,
      Offset(dotStart, dotY),
      Offset(dotStart + dotGap * 3, dotY),
      const Color(0xFF2DD4BF),
      2.2,
      alpha: 0.35,
    );
    _line(
      canvas,
      Offset(dotStart, dotY),
      Offset(dotStart + dotGap * stationIndex, dotY),
      const Color(0xFF2DD4BF),
      2.2,
      alpha: 0.9,
    );
    for (var i = 0; i < 4; i++) {
      final c = Offset(dotStart + dotGap * i, dotY);
      if (i == stationIndex) {
        _glow(canvas, c, w * 0.035, const Color(0xFF2DD4BF), 0.7);
      }
      canvas.drawCircle(
        c,
        i == stationIndex
            ? w * (0.013 + 0.002 * _pulseWindow(u, 0.34, 0.46))
            : w * 0.009,
        Paint()
          ..color = i <= stationIndex
              ? const Color(0xFF5EEAD4)
              : Colors.white.withValues(alpha: 0.35),
      );
    }
  }

  /// Station architecture: canopy roof with hanging lamps,
  /// tiled back wall, pillars, a poster, a station clock and
  /// the hanging station sign that flips to each new stop.
  void _lineBackdrop(Canvas canvas, Size size, String station, double u) {
    final w = size.width;
    final h = size.height;
    // Tiled back wall.
    final wall = Rect.fromLTWH(0, h * 0.20, w, h * 0.46);
    canvas.drawRect(
      wall,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF0E3A40), Color(0xFF08262B)],
        ).createShader(wall),
    );
    for (var i = 0; i < 12; i++) {
      final x = w * i / 12;
      _line(canvas, Offset(x, h * 0.20), Offset(x, h * 0.66),
          Colors.white, 1.0, alpha: 0.05);
    }
    for (var i = 0; i < 6; i++) {
      final y = h * (0.20 + i * 0.092);
      _line(canvas, Offset(0, y), Offset(w, y), Colors.white, 1.0,
          alpha: 0.05);
    }
    // A teal tile band running the length of the wall.
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.30, w, h * 0.035),
      Paint()..color = const Color(0xFF0F766E).withValues(alpha: 0.55),
    );
    // Poster on the left, clock on the right.
    final poster = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.035, h * 0.375, w * 0.115, h * 0.20),
      Radius.circular(w * 0.01),
    );
    canvas.drawRRect(poster, Paint()..color = const Color(0xFFE7E5E4));
    canvas.drawRect(
      Rect.fromLTWH(w * 0.045, h * 0.39, w * 0.095, h * 0.085),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [Color(0xFF14B8A6), Color(0xFF0F766E)],
        ).createShader(poster.outerRect),
    );
    canvas.drawCircle(
      Offset(w * 0.092, h * 0.432),
      w * 0.026,
      Paint()..color = const Color(0xFFFDE68A),
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          w * 0.05,
          h * (0.495 + i * 0.026),
          w * (0.085 - i * 0.018),
          h * 0.011,
        ),
        Paint()..color = const Color(0xFF44403C).withValues(alpha: 0.75),
      );
    }
    // Station clock showing 7:42.
    final clockC = Offset(w * 0.905, h * 0.295);
    final clockR = w * 0.052;
    _glow(canvas, clockC, clockR * 1.7, const Color(0xFFFDE68A), 0.25);
    canvas.drawCircle(
      clockC,
      clockR,
      Paint()..color = const Color(0xFFF8FAFC),
    );
    canvas.drawCircle(
      clockC,
      clockR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.010
        ..color = const Color(0xFF134E4A),
    );
    for (var i = 0; i < 12; i++) {
      final a = i / 12 * math.pi * 2;
      _line(
        canvas,
        clockC + Offset(math.sin(a), -math.cos(a)) * clockR * 0.82,
        clockC + Offset(math.sin(a), -math.cos(a)) * clockR * 0.94,
        const Color(0xFF134E4A),
        i % 3 == 0 ? 2.4 : 1.2,
      );
    }
    final hourA = (7.7 / 12) * math.pi * 2;
    final minA = (42 / 60) * math.pi * 2;
    _line(
      canvas,
      clockC,
      clockC + Offset(math.sin(hourA), -math.cos(hourA)) * clockR * 0.52,
      const Color(0xFF111827),
      3.4,
    );
    _line(
      canvas,
      clockC,
      clockC + Offset(math.sin(minA), -math.cos(minA)) * clockR * 0.78,
      const Color(0xFF111827),
      2.2,
    );
    canvas.drawCircle(
      clockC,
      w * 0.008,
      Paint()..color = const Color(0xFFDC2626),
    );
    // Canopy roof: sloped slab, ribs and a fascia edge.
    final roof = Path()
      ..moveTo(0, h * 0.155)
      ..lineTo(w, h * 0.155)
      ..lineTo(w, h * 0.215)
      ..lineTo(0, h * 0.215)
      ..close();
    canvas.drawPath(
      roof,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF164E52), Color(0xFF0A2E33)],
        ).createShader(roof.getBounds()),
    );
    for (var i = 0; i < 10; i++) {
      final x = w * (i + 0.5) / 10;
      _line(canvas, Offset(x, h * 0.158), Offset(x, h * 0.212),
          Colors.white, 2.0, alpha: 0.07);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.212, w, 3),
      Paint()..color = const Color(0xFF2DD4BF).withValues(alpha: 0.5),
    );
    // Hanging lamps under the canopy.
    for (var i = 0; i < 2; i++) {
      final lx = w * (0.16 + i * 0.68);
      _line(canvas, Offset(lx, h * 0.215), Offset(lx, h * 0.252),
          const Color(0xFF374151), 2.2);
      _glow(canvas, Offset(lx, h * 0.272), w * 0.085,
          const Color(0xFFFDE68A), 0.4);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(lx, h * 0.262),
          width: w * 0.055,
          height: h * 0.020,
        ),
        Paint()..color = const Color(0xFF1F2937),
      );
      canvas.drawCircle(
        Offset(lx, h * 0.272),
        w * 0.011,
        Paint()..color = const Color(0xFFFFF7D6),
      );
      // Light cone pooling down toward the platform.
      final cone = Path()
        ..moveTo(lx - w * 0.012, h * 0.272)
        ..lineTo(lx + w * 0.012, h * 0.272)
        ..lineTo(lx + w * 0.11, h * 0.66)
        ..lineTo(lx - w * 0.11, h * 0.66)
        ..close();
      canvas.drawPath(
        cone,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFDE68A).withValues(alpha: 0.10),
              const Color(0xFFFDE68A).withValues(alpha: 0),
            ],
          ).createShader(cone.getBounds()),
      );
    }
    // Hanging station sign: a pill board on two rods. It fades
    // and drops in as each new station's quarter begins.
    final signIn = _seg(u, 0.0, 0.07);
    final signY = h * 0.262 - (1 - signIn) * h * 0.02;
    for (final dx in [-0.16, 0.16]) {
      _line(
        canvas,
        Offset(w * (0.5 + dx), h * 0.215),
        Offset(w * (0.5 + dx), signY - h * 0.030),
        const Color(0xFF6B7F82),
        2.4,
      );
    }
    final sign = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, signY),
        width: w * 0.48,
        height: h * 0.062,
      ),
      Radius.circular(h * 0.031),
    );
    _softShadow(canvas, Offset(w * 0.5, signY + h * 0.035), w * 0.5,
        h * 0.03, 0.35);
    canvas.drawRRect(
      sign,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF0F766E), Color(0xFF115E59)],
        ).createShader(sign.outerRect),
    );
    canvas.drawRRect(
      sign.deflate(2.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.5),
    );
    // Line roundel on the sign.
    canvas.drawCircle(
      Offset(w * 0.325, signY),
      h * 0.021,
      Paint()..color = Colors.white,
    );
    _text(
      canvas,
      'B',
      Offset(w * 0.325, signY),
      size: h * 0.030,
      color: const Color(0xFF0F766E),
      weight: FontWeight.w800,
      align: TextAlign.center,
      opacity: signIn,
    );
    _text(
      canvas,
      station,
      Offset(w * 0.55, signY),
      size: w * 0.052,
      weight: FontWeight.w700,
      align: TextAlign.center,
      opacity: signIn,
    );
  }

  /// Ballast bed with gravel speckle, wooden sleepers, twin
  /// steel rails catching the light, and a lineside signal.
  void _lineTrack(Canvas canvas, Size size, bool dwelling) {
    final w = size.width;
    final h = size.height;
    final bedTop = h * 0.655;
    final bedBottom = h * 0.755;
    final bed = Rect.fromLTWH(0, bedTop, w, bedBottom - bedTop);
    canvas.drawRect(
      bed,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF12333A), Color(0xFF071E23)],
        ).createShader(bed),
    );
    // Gravel speckle.
    for (var i = 0; i < 90; i++) {
      final gx = _rand(i, 401) * w;
      final gy = bedTop + _rand(i, 402) * (bedBottom - bedTop);
      canvas.drawCircle(
        Offset(gx, gy),
        1.0 + _rand(i, 403) * 1.3,
        Paint()
          ..color = Colors.white
              .withValues(alpha: 0.05 + _rand(i, 404) * 0.12),
      );
    }
    // Sleepers in perspective: wider spacing toward the front.
    for (var i = 0; i < 14; i++) {
      final x = w * (i + 0.5) / 14;
      final sleeper = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, h * 0.715),
          width: w * 0.038,
          height: h * 0.075,
        ),
        Radius.circular(3),
      );
      canvas.drawRRect(
        sleeper,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [Color(0xFF4A3420), Color(0xFF241708)],
          ).createShader(sleeper.outerRect),
      );
    }
    // Twin rails: far rail higher and thinner, near rail with a
    // bright polished top edge.
    for (final rail in [(0.688, 2.2), (0.738, 3.4)]) {
      final y = h * rail.$1;
      _line(canvas, Offset(0, y), Offset(w, y),
          const Color(0xFF9FB6B8), rail.$2, alpha: 0.8);
      _line(canvas, Offset(0, y - rail.$2 * 0.45),
          Offset(w, y - rail.$2 * 0.45), Colors.white, 1.0, alpha: 0.65);
    }
    // Lineside signal at the platform end: green while the
    // train dwells, red while the road is occupied.
    final sx = w * 0.028;
    _line(canvas, Offset(sx, h * 0.735), Offset(sx, h * 0.575),
        const Color(0xFF6B7F82), 3.2);
    final head = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(sx, h * 0.545),
        width: w * 0.034,
        height: h * 0.075,
      ),
      Radius.circular(w * 0.01),
    );
    canvas.drawRRect(head, Paint()..color = const Color(0xFF0A1F22));
    canvas.drawRRect(
      head,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.25),
    );
    final lampColor =
        dwelling ? const Color(0xFF34D399) : const Color(0xFFF87171);
    _glow(canvas, Offset(sx, h * 0.545), w * 0.045, lampColor, 0.6);
    canvas.drawCircle(
      Offset(sx, h * 0.545),
      w * 0.010,
      Paint()..color = lampColor,
    );
    canvas.drawCircle(
      Offset(sx, h * 0.545) + Offset(-w * 0.003, -h * 0.004),
      w * 0.0035,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  /// The train in side view: brushed stainless body, lit
  /// windows with passengers, three sliding door sets that open
  /// at the dwell, roof gear and pantograph under the wire,
  /// bogies with turning wheels, and a headlight beam thrown
  /// ahead of the cab.
  void _lineTrain(
    Canvas canvas,
    Size size, {
    required double centerX,
    required double speed,
    required double doors,
    required String station,
  }) {
    final w = size.width;
    final h = size.height;
    final trainW = w * 0.94;
    final trainH = h * 0.315;
    final left = centerX - trainW / 2;
    final right = centerX + trainW / 2;
    final top = h * 0.345;
    final bottom = top + trainH;
    // Suspension: vibration at speed, a damped settle as it
    // brakes to a stop, a small gather (squat) before it
    // pulls away, and a body lean through both events.
    final u = (t * 4) % 1.0;
    final stopSettle = _settle(u, 0.34, 0.18);
    final departGather = _pulseWindow(u, 0.635, 0.70);
    final bob = math.sin(t * math.pi * 2 * 22) * 1.1 * speed +
        stopSettle * h * 0.006 +
        departGather * h * 0.004;
    final lean = 0.005 * _pulseWindow(u, 0.26, 0.36) -
        0.005 * _pulseWindow(u, 0.68, 0.78) +
        stopSettle * 0.004;
    // Headlight beam from the cab, ahead of the train.
    final lamp = Offset(right - w * 0.018, top + trainH * 0.72);
    final beam = Path()
      ..moveTo(lamp.dx, lamp.dy - trainH * 0.045)
      ..lineTo(w * 1.02, lamp.dy - trainH * 0.30)
      ..lineTo(w * 1.02, lamp.dy + trainH * 0.42)
      ..lineTo(lamp.dx, lamp.dy + trainH * 0.045)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            const Color(0xFFFDE68A).withValues(alpha: 0.34),
            const Color(0xFFFDE68A).withValues(alpha: 0),
          ],
        ).createShader(beam.getBounds()),
    );
    // Speed streaks trailing the body while it moves.
    if (speed > 0.08) {
      for (var i = 0; i < 9; i++) {
        final sy = top + trainH * (0.12 + _rand(i, 411) * 0.8);
        final len = w * (0.05 + _rand(i, 412) * 0.13) * speed;
        final sx = left - _rand(i, 413) * w * 0.10;
        _line(canvas, Offset(sx - len, sy), Offset(sx, sy),
            const Color(0xFF99F6E4), 2.0, alpha: 0.28 * speed);
      }
    }
    _softShadow(
      canvas,
      Offset(centerX, h * 0.725),
      trainW * (1.02 - bob / h * 1.2),
      h * 0.05,
      0.5 + bob / h * 2.0,
    );
    canvas.save();
    canvas.translate(0, bob);
    canvas.translate(centerX, bottom);
    canvas.rotate(lean);
    canvas.translate(-centerX, -bottom);
    // Catenary wire and pantograph.
    _line(canvas, Offset(0, h * 0.305), Offset(w, h * 0.305),
        const Color(0xFF9FB6B8), 1.6, alpha: 0.55);
    final pantoX = centerX - trainW * 0.18;
    final panto = Paint()
      ..color = const Color(0xFFB9CBCB).withValues(alpha: 0.9)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(pantoX - w * 0.045, top - h * 0.008),
        Offset(pantoX, h * 0.313), panto);
    canvas.drawLine(Offset(pantoX + w * 0.045, top - h * 0.008),
        Offset(pantoX, h * 0.313), panto);
    canvas.drawLine(Offset(pantoX - w * 0.055, h * 0.309),
        Offset(pantoX + w * 0.055, h * 0.309), panto);
    // Roof: curved profile with air-conditioning pods.
    final roof = Path()
      ..moveTo(left + trainW * 0.02, top + trainH * 0.06)
      ..quadraticBezierTo(
        centerX,
        top - trainH * 0.055,
        right - trainW * 0.02,
        top + trainH * 0.06,
      )
      ..lineTo(right - trainW * 0.02, top + trainH * 0.10)
      ..lineTo(left + trainW * 0.02, top + trainH * 0.10)
      ..close();
    canvas.drawPath(
      roof,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF8FA8A8), Color(0xFF4E6B6B)],
        ).createShader(roof.getBounds()),
    );
    for (final fx in [0.30, 0.62]) {
      final pod = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(left + trainW * fx, top + trainH * 0.035),
          width: trainW * 0.20,
          height: trainH * 0.075,
        ),
        Radius.circular(trainH * 0.03),
      );
      canvas.drawRRect(
        pod,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [Color(0xFFB9CBCB), Color(0xFF6E8A8A)],
          ).createShader(pod.outerRect),
      );
      for (var i = 0; i < 5; i++) {
        final gx = pod.left + pod.width * (0.14 + i * 0.18);
        _line(canvas, Offset(gx, pod.top + 3), Offset(gx, pod.bottom - 3),
            const Color(0xFF33565A), 1.6, alpha: 0.6);
      }
    }
    // Body shell: stainless steel with a cylindrical sheen and
    // a teal waist stripe.
    final bodyRect = Rect.fromLTRB(left, top + trainH * 0.07, right, bottom);
    final body = RRect.fromRectAndCorners(
      bodyRect,
      topLeft: Radius.circular(trainH * 0.10),
      topRight: Radius.circular(trainH * 0.16),
      bottomLeft: Radius.circular(trainH * 0.06),
      bottomRight: Radius.circular(trainH * 0.10),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            Color(0xFFF4FBFA),
            Color(0xFFD7E8E6),
            Color(0xFFA8C4C2),
            Color(0xFF6E8A8A),
          ],
          stops: const [0, 0.38, 0.78, 1],
        ).createShader(bodyRect),
    );
    canvas.save();
    canvas.clipRRect(body);
    // Brushed steel lines.
    for (var i = 0; i < 12; i++) {
      final y = bodyRect.top + bodyRect.height * (0.06 + i * 0.08);
      _line(canvas, Offset(left, y), Offset(right, y),
          i.isEven ? Colors.white : const Color(0xFF5E8484), 1.0,
          alpha: 0.10);
    }
    // Teal waist stripe with a darker pinstripe.
    canvas.drawRect(
      Rect.fromLTWH(left, top + trainH * 0.66, trainW, trainH * 0.13),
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
    canvas.drawRect(
      Rect.fromLTWH(left, top + trainH * 0.79, trainW, trainH * 0.025),
      Paint()..color = const Color(0xFF134E4A),
    );
    // Skirt shadow along the bottom.
    final skirt = Rect.fromLTRB(left, bottom - trainH * 0.16, right, bottom);
    canvas.drawRect(
      skirt,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: 0.38),
          ],
        ).createShader(skirt),
    );
    canvas.restore();

    // Windows between the doors, warmly lit, passengers inside.
    const doorCenters = [0.20, 0.50, 0.80];
    const windowCenters = [0.065, 0.35, 0.65, 0.925];
    for (var i = 0; i < windowCenters.length; i++) {
      final wx = left + trainW * windowCenters[i];
      final winW = trainW * (i == 3 ? 0.085 : 0.13);
      final win = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(wx, top + trainH * 0.38),
          width: winW,
          height: trainH * 0.34,
        ),
        Radius.circular(trainH * 0.07),
      );
      canvas.drawRRect(
        win,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: const [
              Color(0xFFFDE9C8),
              Color(0xFFF6C87E),
              Color(0xFFB97E35),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(win.outerRect),
      );
      canvas.save();
      canvas.clipRRect(win);
      // Passenger silhouettes: heads and shoulders, one reading.
      final heads = i == 1 ? 2 : 1;
      for (var p = 0; p < heads; p++) {
        final hx = wx + (p - (heads - 1) / 2) * winW * 0.42 +
            math.sin(t * math.pi * 2 + i * 2.0 + p) * 1.2;
        final hy = top + trainH * 0.44;
        canvas.drawCircle(
          Offset(hx, hy),
          trainH * 0.075,
          Paint()..color = const Color(0xFF3A2A18).withValues(alpha: 0.85),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(hx, hy + trainH * 0.13),
            width: trainH * 0.24,
            height: trainH * 0.16,
          ),
          Paint()..color = const Color(0xFF3A2A18).withValues(alpha: 0.85),
        );
      }
      // Glass reflection streak.
      canvas.drawPath(
        Path()
          ..moveTo(win.left + winW * 0.12, win.bottom)
          ..lineTo(win.left + winW * 0.38, win.top)
          ..lineTo(win.left + winW * 0.52, win.top)
          ..lineTo(win.left + winW * 0.26, win.bottom)
          ..close(),
        Paint()..color = Colors.white.withValues(alpha: 0.28),
      );
      canvas.restore();
      canvas.drawRRect(
        win,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = const Color(0xFF33565A).withValues(alpha: 0.7),
      );
    }

    // Three sliding door sets. The doorway glows and spills
    // light onto the platform as the panels part.
    for (var d = 0; d < doorCenters.length; d++) {
      final dx = left + trainW * doorCenters[d];
      final doorW = trainW * 0.135;
      final doorTop = top + trainH * 0.16;
      final doorBottom = bottom - trainH * 0.035;
      final doorway = Rect.fromLTRB(
        dx - doorW / 2,
        doorTop,
        dx + doorW / 2,
        doorBottom,
      );
      if (doors > 0.01) {
        canvas.drawRect(
          doorway,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: const [Color(0xFFFFF3D6), Color(0xFFF2B25C)],
            ).createShader(doorway),
        );
        // Interior: grab pole and a standing passenger.
        _line(
          canvas,
          Offset(dx + doorW * 0.30, doorTop + 4),
          Offset(dx + doorW * 0.30, doorBottom - 4),
          const Color(0xFF8A6D4B),
          2.6,
          alpha: 0.8,
        );
        final sway = math.sin(t * math.pi * 2 * 1.2 + d * 1.7) * 1.4;
        canvas.drawCircle(
          Offset(dx - doorW * 0.12 + sway, doorTop + trainH * 0.20),
          trainH * 0.070,
          Paint()..color = const Color(0xFF3A2A18).withValues(alpha: 0.9),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(
                dx - doorW * 0.12 + sway,
                doorTop + trainH * 0.48,
              ),
              width: trainH * 0.20,
              height: trainH * 0.44,
            ),
            Radius.circular(trainH * 0.08),
          ),
          Paint()..color = const Color(0xFF3A2A18).withValues(alpha: 0.9),
        );
        // Light spill down to the platform edge.
        final spill = Path()
          ..moveTo(dx - doorW * 0.5 * doors, doorBottom)
          ..lineTo(dx + doorW * 0.5 * doors, doorBottom)
          ..lineTo(dx + doorW * 0.95, h * 0.765)
          ..lineTo(dx - doorW * 0.95, h * 0.765)
          ..close();
        canvas.drawPath(
          spill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFFFCD34D).withValues(alpha: 0.30 * doors),
                const Color(0xFFFCD34D).withValues(alpha: 0),
              ],
            ).createShader(spill.getBounds()),
        );
      }
      // The two panels slide apart into the body sides.
      for (final side in [-1.0, 1.0]) {
        final panelW = doorW / 2;
        final panelLeft = side < 0
            ? dx - doorW / 2 - doors * panelW * 0.92
            : dx + doors * panelW * 0.92;
        final panel = RRect.fromRectAndRadius(
          Rect.fromLTRB(panelLeft, doorTop, panelLeft + panelW, doorBottom),
          Radius.circular(trainH * 0.03),
        );
        canvas.drawRRect(
          panel,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: const [
                Color(0xFFEAF4F2),
                Color(0xFFBCD4D2),
                Color(0xFF7E9E9E),
              ],
              stops: const [0, 0.55, 1],
            ).createShader(panel.outerRect),
        );
        // Door window.
        final dwin = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            panelLeft + panelW * 0.18,
            doorTop + trainH * 0.07,
            panelW * 0.64,
            trainH * 0.30,
          ),
          Radius.circular(trainH * 0.05),
        );
        canvas.drawRRect(
          dwin,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: const [Color(0xFFFDE9C8), Color(0xFFC98F45)],
            ).createShader(dwin.outerRect),
        );
        // Rubber seal on the meeting edge and a teal flash.
        final sealX = side < 0 ? panelLeft + panelW - 2 : panelLeft + 2;
        _line(canvas, Offset(sealX, doorTop), Offset(sealX, doorBottom),
            const Color(0xFF1F2937), 3.0, alpha: 0.75);
        canvas.drawRect(
          Rect.fromLTWH(
            panelLeft,
            top + trainH * 0.66,
            panelW,
            trainH * 0.13,
          ),
          Paint()..color = const Color(0xFF14B8A6).withValues(alpha: 0.9),
        );
        canvas.drawRRect(
          panel,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = const Color(0xFF33565A).withValues(alpha: 0.65),
        );
      }
      // Door warning light above each set.
      final warnOn = doors > 0.02 && doors < 0.98;
      final warn = Offset(dx, doorTop - trainH * 0.045);
      if (warnOn) {
        _glow(canvas, warn, w * 0.03, const Color(0xFFFBBF24), 0.8);
      }
      canvas.drawCircle(
        warn,
        w * 0.0075,
        Paint()
          ..color = warnOn
              ? const Color(0xFFFBBF24)
              : const Color(0xFF33565A).withValues(alpha: 0.6),
      );
    }

    // Cab front: destination blind, headlight, tail marker.
    final blind = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(right - trainW * 0.075, top + trainH * 0.135),
        width: trainW * 0.13,
        height: trainH * 0.10,
      ),
      Radius.circular(trainH * 0.03),
    );
    canvas.drawRRect(blind, Paint()..color = const Color(0xFF10181A));
    _text(
      canvas,
      station,
      blind.center,
      size: trainH * 0.072,
      color: const Color(0xFFFBBF24),
      weight: FontWeight.w700,
      align: TextAlign.center,
    );
    _glow(canvas, lamp, w * 0.075, const Color(0xFFFDE68A), 0.85);
    canvas.drawCircle(
      lamp,
      w * 0.016,
      Paint()..color = const Color(0xFFFFF7D6),
    );
    canvas.drawCircle(
      lamp,
      w * 0.016,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xFFB45309).withValues(alpha: 0.8),
    );
    final tail = Offset(left + w * 0.016, top + trainH * 0.72);
    _glow(canvas, tail, w * 0.04, const Color(0xFFF87171), 0.7);
    canvas.drawCircle(
      tail,
      w * 0.010,
      Paint()..color = const Color(0xFFF87171),
    );
    // Fleet number and line roundel on the body side.
    _text(
      canvas,
      '2042',
      Offset(left + trainW * 0.065, top + trainH * 0.86),
      size: trainH * 0.075,
      color: const Color(0xFF33565A).withValues(alpha: 0.85),
      weight: FontWeight.w700,
      align: TextAlign.center,
    );
    canvas.drawCircle(
      Offset(left + trainW * 0.35, top + trainH * 0.725),
      trainH * 0.052,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
    _text(
      canvas,
      'B',
      Offset(left + trainW * 0.35, top + trainH * 0.725),
      size: trainH * 0.075,
      color: const Color(0xFF0F766E),
      weight: FontWeight.w800,
      align: TextAlign.center,
    );

    // Bogies with turning wheels under the body.
    for (final fx in [0.16, 0.84]) {
      final bx = left + trainW * fx;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(bx, bottom + trainH * 0.045),
            width: trainW * 0.20,
            height: trainH * 0.11,
          ),
          Radius.circular(trainH * 0.04),
        ),
        Paint()..color = const Color(0xFF12262A),
      );
      for (final wx in [-0.055, 0.055]) {
        final wheelC = Offset(bx + trainW * wx, h * 0.712);
        final wheelR = trainH * 0.085;
        canvas.drawCircle(
          wheelC,
          wheelR,
          Paint()..color = const Color(0xFF1F2937),
        );
        canvas.drawCircle(
          wheelC,
          wheelR,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = const Color(0xFF9FB6B8),
        );
        // Spokes rotate with distance travelled.
        final spin = centerX / wheelR;
        for (var s = 0; s < 3; s++) {
          final a = spin + s * math.pi / 3;
          _line(
            canvas,
            wheelC + Offset(math.cos(a), math.sin(a)) * wheelR * 0.85,
            wheelC - Offset(math.cos(a), math.sin(a)) * wheelR * 0.85,
            const Color(0xFF6B7F82),
            2.2,
          );
        }
        canvas.drawCircle(
          wheelC,
          wheelR * 0.28,
          Paint()..color = const Color(0xFF9FB6B8),
        );
      }
    }
    canvas.restore();
  }

  /// Platform foreground: slab edge with tactile paving, a
  /// bench, a waiting passenger with a bag, and a second
  /// passenger who walks to the doors while they are open.
  void _linePlatform(Canvas canvas, Size size, double doors, double u) {
    final w = size.width;
    final h = size.height;
    final edgeY = h * 0.752;
    // Platform surface in perspective, then its front face.
    final surface = Path()
      ..moveTo(0, edgeY)
      ..lineTo(w, edgeY)
      ..lineTo(w, h * 0.845)
      ..lineTo(0, h * 0.845)
      ..close();
    canvas.drawPath(
      surface,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF2A4A4E), Color(0xFF16333A)],
        ).createShader(surface.getBounds()),
    );
    // Paving joints.
    for (var i = 0; i <= 8; i++) {
      final x = w * i / 8;
      _line(canvas, Offset(x, edgeY), Offset(w * 0.5 + (x - w * 0.5) * 1.15,
          h * 0.845), Colors.black, 1.4, alpha: 0.35);
    }
    // White safety line and yellow tactile strip.
    canvas.drawRect(
      Rect.fromLTWH(0, edgeY + h * 0.008, w, h * 0.010),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, edgeY + h * 0.030, w, h * 0.030),
      Paint()..color = const Color(0xFFB45309).withValues(alpha: 0.85),
    );
    for (var i = 0; i < 26; i++) {
      final x = w * (i + 0.5) / 26;
      for (var r = 0; r < 2; r++) {
        canvas.drawCircle(
          Offset(x, edgeY + h * (0.038 + r * 0.015)),
          w * 0.006,
          Paint()..color = const Color(0xFFFCD34D).withValues(alpha: 0.9),
        );
      }
    }
    // Platform front face below the surface.
    final front = Rect.fromLTWH(0, h * 0.845, w, h * 0.155);
    canvas.drawRect(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF0C2A30), Color(0xFF05161A)],
        ).createShader(front),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.845, w, 3),
      Paint()..color = const Color(0xFF5EEAD4).withValues(alpha: 0.35),
    );
    // Bench on the left of the platform.
    final benchY = h * 0.815;
    _softShadow(canvas, Offset(w * 0.14, benchY + h * 0.02), w * 0.24,
        h * 0.03, 0.45);
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(w * 0.045, benchY - h * (0.055 - i * 0.020), w * 0.19,
            h * 0.013),
        Paint()..color = const Color(0xFF6B4423),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(w * 0.045, benchY, w * 0.19, h * 0.014),
      Paint()..color = const Color(0xFF7A4A21),
    );
    for (final lx in [0.065, 0.205]) {
      canvas.drawRect(
        Rect.fromLTWH(w * lx, benchY + h * 0.014, w * 0.014, h * 0.032),
        Paint()..color = const Color(0xFF1F2937),
      );
    }
    // Waiting passenger with a bag, right side, watching the
    // train; a phone glow in their hand.
    _linePassenger(
      canvas,
      size,
      feet: Offset(w * 0.875, h * 0.838),
      height: h * 0.235,
      coat: const Color(0xFF7C2D12),
      bag: true,
      stepPhase: 0,
    );
    // Boarding passenger walks from the bench toward the middle
    // doors while they stand open, then is gone (aboard).
    // Spring arrival at the doors with a slight overshoot,
    // an anticipatory crouch before stepping off, and a
    // walking bob that follows the stride.
    final walk = _spring01(_seg(u, 0.40, 0.60));
    if (u > 0.36 && u < 0.64) {
      final px = _lerp(w * 0.30, w * 0.485, walk);
      final py = _lerp(h * 0.838, h * 0.782, walk) +
          _pulseWindow(u, 0.36, 0.42) * h * 0.006 -
          (math.sin(walk * math.pi * 10)).abs() * h * 0.004;
      final fade = 1 - _seg(u, 0.58, 0.64);
      canvas.saveLayer(
        Rect.fromLTWH(px - w * 0.14, py - h * 0.27, w * 0.28, h * 0.29),
        Paint()..color = Colors.white.withValues(alpha: fade),
      );
      _linePassenger(
        canvas,
        size,
        feet: Offset(px, py),
        height: h * _lerp(0.235, 0.20, walk),
        coat: const Color(0xFF1E3A5F),
        bag: false,
        stepPhase: walk * math.pi * 10,
      );
      canvas.restore();
    }
  }

  /// A simple but clothed passenger silhouette: head, coat with
  /// a collar, legs mid-stride when [stepPhase] moves, and an
  /// optional bag in hand.
  void _linePassenger(
    Canvas canvas,
    Size size, {
    required Offset feet,
    required double height,
    required Color coat,
    required bool bag,
    required double stepPhase,
  }) {
    final w = size.width;
    _softShadow(canvas, feet + Offset(0, 3), height * 0.42, height * 0.07,
        0.5);
    final hipY = feet.dy - height * 0.46;
    final shoulderY = feet.dy - height * 0.82;
    final stride = math.sin(stepPhase) * height * 0.10;
    // Legs.
    _stroke(
      canvas,
      Path()
        ..moveTo(feet.dx, hipY)
        ..lineTo(feet.dx + stride, feet.dy - height * 0.20)
        ..lineTo(feet.dx + stride * 1.25, feet.dy),
      const Color(0xFF1F2937),
      height * 0.085,
    );
    _stroke(
      canvas,
      Path()
        ..moveTo(feet.dx, hipY)
        ..lineTo(feet.dx - stride, feet.dy - height * 0.20)
        ..lineTo(feet.dx - stride * 1.25, feet.dy),
      const Color(0xFF111827),
      height * 0.085,
    );
    // Coat: tapered body with a lit edge.
    final coatPath = Path()
      ..moveTo(feet.dx - height * 0.155, shoulderY)
      ..quadraticBezierTo(
        feet.dx,
        shoulderY - height * 0.045,
        feet.dx + height * 0.155,
        shoulderY,
      )
      ..lineTo(feet.dx + height * 0.19, hipY + height * 0.06)
      ..quadraticBezierTo(
        feet.dx,
        hipY + height * 0.10,
        feet.dx - height * 0.19,
        hipY + height * 0.06,
      )
      ..close();
    canvas.drawPath(
      coatPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color.lerp(coat, Colors.black, 0.45)!,
            coat,
            Color.lerp(coat, Colors.white, 0.22)!,
          ],
          stops: const [0, 0.55, 1],
        ).createShader(coatPath.getBounds()),
    );
    // Arm swinging opposite the stride, hand at the end.
    final handX = feet.dx + height * 0.20 - stride * 0.55;
    final handY = hipY + height * 0.02;
    _stroke(
      canvas,
      Path()
        ..moveTo(feet.dx + height * 0.13, shoulderY + height * 0.03)
        ..quadraticBezierTo(
          feet.dx + height * 0.22,
          (shoulderY + handY) / 2,
          handX,
          handY,
        ),
      Color.lerp(coat, Colors.black, 0.25)!,
      height * 0.075,
    );
    canvas.drawCircle(
      Offset(handX, handY),
      height * 0.038,
      Paint()..color = const Color(0xFFC68863),
    );
    if (bag) {
      final bagRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          handX - height * 0.015,
          handY + height * 0.02,
          height * 0.24,
          height * 0.30,
        ),
        Radius.circular(height * 0.04),
      );
      _stroke(
        canvas,
        Path()
          ..moveTo(handX, handY)
          ..lineTo(handX + height * 0.10, handY + height * 0.05),
        const Color(0xFF374151),
        2.4,
      );
      canvas.drawRRect(
        bagRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [Color(0xFF0F766E), Color(0xFF115E59)],
          ).createShader(bagRect.outerRect),
      );
      canvas.drawRect(
        Rect.fromLTWH(
          bagRect.left,
          bagRect.top + height * 0.05,
          bagRect.width,
          height * 0.035,
        ),
        Paint()..color = const Color(0xFF5EEAD4).withValues(alpha: 0.8),
      );
    }
    // Head with hair and a scarf collar.
    final headC = Offset(feet.dx, feet.dy - height * 0.925);
    canvas.drawCircle(
      headC,
      height * 0.085,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          colors: const [Color(0xFFE0A878), Color(0xFFB97A4E)],
        ).createShader(
          Rect.fromCircle(center: headC, radius: height * 0.085),
        ),
    );
    canvas.drawArc(
      Rect.fromCircle(center: headC, radius: height * 0.087),
      math.pi * 0.95,
      math.pi * 1.15,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = height * 0.055
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF241708),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(feet.dx, shoulderY - height * 0.015),
        width: height * 0.26,
        height: height * 0.085,
      ),
      Paint()..color = const Color(0xFFF6C87E),
    );
    // Phone glow for the waiting passenger.
    if (bag) {
      final phone = Offset(feet.dx - height * 0.17, hipY - height * 0.10);
      _glow(canvas, phone, w * 0.035, const Color(0xFFBAE6FD), 0.55);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: phone,
            width: height * 0.075,
            height: height * 0.13,
          ),
          Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFE0F2FE),
      );
    }
  }

  // ---- Calm: a volumetric breathing orb --------------------------------
  //
  // Breath cycle with rest built in: inhale (0.00-0.38), hold
  // full (0.38-0.52), exhale (0.52-0.90), hold empty
  // (0.90-1.00). The orb swells and settles like a volume of
  // air; particles are drawn in on the inhale and released on
  // the exhale, and a ring is emitted each time the breath
  // turns.

  void _calm(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF3B1D7A), Color(0xFF241047), Color(0xFF150830)],
      const Color(0xFF8B5CF6),
      seed: 11,
      dustAlpha: 0.45,
      glowAt: const Offset(0.5, 0.52),
    );
    final w = size.width;
    final h = size.height;
    _calmNebula(canvas, size);

    final double breath;
    final String label;
    final double phaseProgress;
    final int countTotal;
    if (t < 0.38) {
      breath = _seg(t, 0, 0.38);
      label = 'Inhale';
      phaseProgress = t / 0.38;
      countTotal = 4;
    } else if (t < 0.52) {
      breath = 1;
      label = 'Hold';
      phaseProgress = (t - 0.38) / 0.14;
      countTotal = 2;
    } else if (t < 0.90) {
      breath = 1 - _seg(t, 0.52, 0.90);
      label = 'Exhale';
      phaseProgress = (t - 0.52) / 0.38;
      countTotal = 4;
    } else {
      breath = 0;
      label = 'Hold';
      phaseProgress = (t - 0.90) / 0.10;
      countTotal = 1;
    }
    // Secondary motion: the orb gathers (contracts a
    // fraction) in anticipation of the inhale, settles with
    // a damped overshoot at full and at empty, and its centre
    // lags the volume change like a held breath shifting.
    final gather = _pulseWindow(t, 0.90, 1.0);
    final fullSettle = _settle(t, 0.38, 0.14);
    final emptySettle = _settle(t, 0.90, 0.10);
    final breathEff = _clamp01(
      breath - gather * 0.035 + fullSettle * 0.018 + emptySettle * 0.012,
    );
    final settle = math.sin(t * math.pi * 2) * 0.010;
    final center = Offset(
      w * 0.5,
      h * 0.515 + gather * h * 0.006 - fullSettle * h * 0.004,
    );
    final base = math.min(w, h) * 0.175;
    final orbR = base * (0.82 + breathEff * 0.44 + settle);

    _softShadow(
      canvas,
      Offset(center.dx, center.dy + base * 2.15),
      orbR * 2.6,
      base * 0.40,
      0.28 + breathEff * 0.14,
    );
    // Aura rings that breathe with the orb.
    for (var i = 3; i >= 1; i--) {
      final r = base * (1.08 + i * 0.48 * (0.42 + breathEff * 0.80));
      final ringColor = Color.lerp(
        const Color(0xFF7C3AED),
        const Color(0xFF38BDF8),
        i / 3,
      )!;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = ringColor.withValues(alpha: 0.05 + breathEff * 0.05),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = ringColor.withValues(alpha: 0.16 + breathEff * 0.20),
      );
    }
    // Rings emitted as the breath turns: one leaves at the
    // start of the inhale, one at the start of the exhale,
    // each expanding and dissolving on its own clock.
    for (final emitAt in [0.0, 0.52]) {
      final age = (t - emitAt) % 1.0;
      if (age > 0.42) continue;
      final f = age / 0.42;
      final r = orbR * (1.04 + _easeOut(f) * 1.55);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 * (1 - f) + 0.6
          ..color = const Color(0xFFC4B5FD)
              .withValues(alpha: (1 - f) * 0.42),
      );
      // Delayed echo ring trailing the main wavefront.
      canvas.drawCircle(
        center,
        r * 0.90,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color =
              const Color(0xFFC4B5FD).withValues(alpha: (1 - f) * 0.18),
      );
      canvas.drawCircle(
        center,
        r * 0.965,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFF7DD3FC)
              .withValues(alpha: (1 - f) * 0.30),
      );
    }
    _calmParticles(canvas, size, center, base, breathEff);
    _calmOrb(canvas, size, center, orbR, breathEff);

    // Phase label inside the orb, crossfading sequentially at
    // each turn so two words are never readable together.
    final labelFade = _clamp01(phaseProgress / 0.10) *
        _clamp01((1 - phaseProgress) / 0.10);
    _text(
      canvas,
      label,
      center + Offset(0, -h * 0.018),
      size: w * 0.056,
      color: const Color(0xFF2E1065),
      weight: FontWeight.w700,
      align: TextAlign.center,
      letterSpacing: 0.6,
      opacity: 0.25 + 0.75 * labelFade,
    );
    // Breath count under the label, rolling per digit.
    final count = 1 + (phaseProgress * countTotal).floor();
    final countClamped = count.clamp(1, countTotal).toInt();
    final prevCount = countClamped > 1 ? countClamped - 1 : countClamped;
    final countPhase = _clamp01(
      (phaseProgress * countTotal - (countClamped - 1)) / 0.30,
    );
    _rolling(
      canvas,
      center: center + Offset(0, h * 0.038),
      prev: '$prevCount',
      current: '$countClamped',
      phase: countClamped == prevCount ? 1 : countPhase,
      fontSize: w * 0.052,
      color: const Color(0xFF4C1D95),
    );
    _header(canvas, size, 'Calm', const Color(0xFFC4B5FD));

    // Live value along the bottom: phase dots and the pattern.
    final phaseIndex = t < 0.38 ? 0 : (t < 0.52 ? 1 : (t < 0.90 ? 2 : 1));
    for (var i = 0; i < 3; i++) {
      final dx = (i - 1) * w * 0.055;
      final lit = i == phaseIndex;
      if (lit) {
        _glow(canvas, Offset(center.dx + dx, h * 0.885), w * 0.035,
            const Color(0xFFA78BFA), 0.7);
      }
      canvas.drawCircle(
        Offset(center.dx + dx, h * 0.885),
        lit ? w * 0.013 : w * 0.009,
        Paint()
          ..color = Colors.white.withValues(alpha: lit ? 0.95 : 0.35),
      );
    }
    _text(
      canvas,
      'BREATHE 4 · 2 · 4',
      Offset(w * 0.5, h * 0.945),
      size: w * 0.032,
      color: Colors.white.withValues(alpha: 0.52),
      align: TextAlign.center,
      letterSpacing: 2.2,
    );
  }

  /// Nebula clouds behind the orb: overlapping radial gradients
  /// drifting slowly, no blur filter needed.
  void _calmNebula(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const blobs = <(double, double, double, int)>[
      (0.20, 0.28, 0.34, 0xFF6D28D9),
      (0.84, 0.34, 0.30, 0xFF2563EB),
      (0.70, 0.80, 0.36, 0xFF7C3AED),
      (0.16, 0.82, 0.27, 0xFF0EA5E9),
      (0.52, 0.16, 0.24, 0xFF9333EA),
    ];
    for (var i = 0; i < blobs.length; i++) {
      final drift = math.sin(t * math.pi * 2 + i * 1.8) * w * 0.014;
      final c = Offset(w * blobs[i].$1 + drift, h * blobs[i].$2);
      final r = w * blobs[i].$3;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Color(blobs[i].$4).withValues(alpha: 0.30),
              Color(blobs[i].$4).withValues(alpha: 0.10),
              Color(blobs[i].$4).withValues(alpha: 0),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
    // A field of small stars, twinkling out of phase.
    for (var i = 0; i < 42; i++) {
      final x = _rand(i, 501) * w;
      final y = _rand(i, 502) * h;
      final twinkle =
          0.35 + 0.65 * _clamp01(math.sin(t * math.pi * 4 + i * 2.9));
      canvas.drawCircle(
        Offset(x, y),
        i % 9 == 0 ? 1.8 : 1.0,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55 * twinkle),
      );
    }
  }

  /// Particles on slow orbits that are drawn toward the orb as
  /// it inhales and released outward as it exhales, each with
  /// a short fading trail.
  void _calmParticles(
    Canvas canvas,
    Size size,
    Offset center,
    double base,
    double breath,
  ) {
    final w = size.width;
    for (var i = 0; i < 24; i++) {
      final speed = 0.04 + _rand(i, 511) * 0.07;
      final angle = _rand(i, 512) * math.pi * 2 + t * math.pi * 2 * speed;
      final orbit = base *
          (1.45 + _rand(i, 513) * 1.25) *
          (1.10 - breath * 0.30);
      final pos = center +
          Offset(math.cos(angle), math.sin(angle) * 0.94) * orbit;
      final twinkle =
          0.45 + 0.55 * _clamp01(math.sin(t * math.pi * 4 + i * 2.7));
      for (var g = 1; g <= 2; g++) {
        final ga = angle - g * (0.040 + breath * 0.035);
        final gp = center +
            Offset(math.cos(ga), math.sin(ga) * 0.94) * orbit;
        canvas.drawCircle(
          gp,
          w * 0.0048 * (1 - g * 0.3),
          Paint()
            ..color = const Color(0xFFDDD6FE)
                .withValues(alpha: 0.20 * twinkle / g),
        );
      }
      canvas.drawCircle(
        pos,
        w * (0.004 + _rand(i, 514) * 0.005),
        Paint()
          ..color = const Color(0xFFEDE9FE)
              .withValues(alpha: 0.35 + 0.55 * twinkle),
      );
    }
  }

  /// The volumetric orb itself: an offset radial gradient for
  /// the lit sphere, a swirling inner nebula and suspended
  /// stars clipped to the disc, terminator shading on the dark
  /// side, a fresnel rim that brightens at the edge, rim light
  /// along the lower limb and a specular highlight.
  void _calmOrb(
    Canvas canvas,
    Size size,
    Offset center,
    double orbR,
    double breath,
  ) {
    final w = size.width;
    _glow(canvas, center, orbR * 2.0, const Color(0xFFA78BFA),
        0.36 + breath * 0.32);
    // Sphere body: light falls from the upper left.
    canvas.drawCircle(
      center,
      orbR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.42, -0.48),
          radius: 1.28,
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFE9E4FF),
            Color(0xFFC4B5FD),
            Color(0xFF8B5CF6),
            Color(0xFF5B21B6),
          ],
          stops: const [0, 0.32, 0.60, 0.85, 1],
        ).createShader(Rect.fromCircle(center: center, radius: orbR)),
    );
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: orbR)),
    );
    // Inner nebula: thick soft arcs in two hues, counter-
    // rotating slowly. Layered strokes at low alpha give the
    // soft edge a blur would, at a fraction of the cost.
    for (var i = 0; i < 3; i++) {
      final rr = orbR * (0.36 + i * 0.25);
      final start = t * math.pi * 2 * (0.30 - i * 0.07) + i * 2.4;
      final hue =
          i.isEven ? const Color(0xFF7C3AED) : const Color(0xFF38BDF8);
      for (var pass = 0; pass < 3; pass++) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: rr),
          start,
          math.pi * 1.25,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = orbR * (0.20 - pass * 0.055)
            ..strokeCap = StrokeCap.round
            ..color = hue.withValues(alpha: 0.07 + pass * 0.05),
        );
      }
    }
    // A bright inner core, offset toward the light.
    final core = center + Offset(-orbR * 0.18, -orbR * 0.22);
    canvas.drawCircle(
      core,
      orbR * 0.52,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.55 + breath * 0.25),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: core, radius: orbR * 0.52)),
    );
    // Stars suspended inside the orb, drifting with the swirl.
    for (var i = 0; i < 18; i++) {
      final a = _rand(i, 521) * math.pi * 2 + t * math.pi * 0.35;
      final rr = orbR * (0.22 + _rand(i, 522) * 0.66);
      final p = center + Offset(math.cos(a), math.sin(a)) * rr;
      final twinkle =
          0.4 + 0.6 * _clamp01(math.sin(t * math.pi * 6 + i * 3.1));
      canvas.drawCircle(
        p,
        w * 0.0035,
        Paint()..color = Colors.white.withValues(alpha: 0.6 * twinkle),
      );
    }
    // Terminator: the unlit side falls into violet shadow,
    // soft-edged by a radial gradient.
    final dark = center + Offset(orbR * 0.62, orbR * 0.68);
    canvas.drawCircle(
      dark,
      orbR * 1.05,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF2E1065).withValues(alpha: 0.42),
            const Color(0xFF2E1065).withValues(alpha: 0.16),
            const Color(0xFF2E1065).withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: dark, radius: orbR * 1.05)),
    );
    // Fresnel edge: the limb brightens where the surface turns
    // away, strongest as the orb fills with breath.
    canvas.drawCircle(
      center,
      orbR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0),
            const Color(0xFFDDD6FE)
                .withValues(alpha: 0.18 + breath * 0.22),
          ],
          stops: const [0, 0.82, 1],
        ).createShader(Rect.fromCircle(center: center, radius: orbR)),
    );
    canvas.restore();
    // Specular highlight: a soft rotated ellipse of gradients.
    canvas.save();
    canvas.translate(center.dx - orbR * 0.38, center.dy - orbR * 0.46);
    canvas.rotate(-0.6);
    final spec = Rect.fromCenter(
      center: Offset.zero,
      width: orbR * 0.66,
      height: orbR * 0.36,
    );
    canvas.drawOval(
      spec,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.80),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(spec),
    );
    canvas.restore();
    // Rim light along the lower limb, bounced from below.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: orbR * 0.985),
      math.pi * 0.12,
      math.pi * 0.76,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFDDD6FE)
            .withValues(alpha: 0.35 + breath * 0.40),
    );
    // A hairline edge so the sphere reads against the glow.
    canvas.drawCircle(
      center,
      orbR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  // ---- Fern: a real potted plant ---------------------------------------
  //
  // Watering droplets fall and splash while the moisture climbs
  // and the fronds unfurl leaflet by leaflet (0.04-0.48). The
  // plant rests in full leaf with dew, buds and a butterfly
  // (0.48-0.72), then the soil slowly dries, the fronds settle
  // and droop a little (0.72-0.96), and it rests.

  void _fern(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF12351F), Color(0xFF0B2415), Color(0xFF06170D)],
      const Color(0xFF4ADE80),
      seed: 13,
      glowAt: const Offset(0.66, 0.34),
    );
    final w = size.width;
    final h = size.height;

    double growAt(double time) {
      return _riseHoldFall(time, 0.04, 0.48, 0.72, 0.96);
    }

    final grow = growAt(t);
    final moisture = 28 + grow * 54;
    // Visual growth settles with a damped overshoot at full
    // size and gathers a fraction before watering starts;
    // the moisture readout itself stays on the true value.
    final growEff = _clamp01(
      grow +
          _settle(t, 0.48, 0.22) * 0.018 -
          _pulseWindow(t, 0.0, 0.05) * 0.010,
    );

    _fernWindow(canvas, size);
    // Back fronds first, then the pot, then the front fronds,
    // so the plant has real depth.
    _fernFronds(canvas, size, growEff, back: true);
    _fernPot(canvas, size, grow);
    _fernFronds(canvas, size, growEff, back: false);
    _fernBuds(canvas, size, growEff);
    _fernWater(canvas, size);
    _fernButterfly(canvas, size, growEff);
    _header(canvas, size, 'Fern', const Color(0xFF86EFAC));

    // Moisture readout rolling per digit, with a thin bar.
    final step = _step(0.018);
    String pct(double time) {
      return (28 + growAt(time) * 54).round().toString().padLeft(2, ' ');
    }

    final prevPct = pct(step.stepStart - 0.018);
    final currPct = pct(step.stepStart);
    _rolling(
      canvas,
      center: Offset(w * 0.5, h * 0.875),
      prev: prevPct,
      current: currPct,
      phase: step.phase,
      fontSize: w * 0.115,
      color: Colors.white,
      suffix: '%',
      suffixColor: const Color(0xFF86EFAC),
      direction: currPct.compareTo(prevPct) >= 0 ? 1 : -1,
    );
    final barRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.925),
        width: w * 0.34,
        height: h * 0.012,
      ),
      Radius.circular(h * 0.006),
    );
    canvas.drawRRect(
      barRect,
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
    final fillW = barRect.width * (moisture / 100);
    canvas.save();
    canvas.clipRRect(barRect);
    canvas.drawRect(
      Rect.fromLTWH(barRect.left, barRect.top, fillW, barRect.height),
      Paint()
        ..shader = LinearGradient(
          colors: const [Color(0xFF22C55E), Color(0xFF86EFAC)],
        ).createShader(barRect.outerRect),
    );
    canvas.restore();
    _text(
      canvas,
      'SOIL MOISTURE',
      Offset(w * 0.5, h * 0.962),
      size: w * 0.032,
      color: Colors.white.withValues(alpha: 0.52),
      align: TextAlign.center,
      letterSpacing: 2.4,
    );
  }

  /// A window behind the plant: frame, panes of soft daylight,
  /// distant leaf silhouettes outside, and light shafts falling
  /// across the scene onto the sill.
  void _fernWindow(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final win = Rect.fromLTWH(w * 0.56, h * 0.13, w * 0.40, h * 0.52);
    // Daylight through the panes.
    canvas.drawRect(
      win,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [
            Color(0xFFD9F2D0),
            Color(0xFF9CCB86),
            Color(0xFF5E8F52),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(win),
    );
    // Soft sun disc and distant foliage blobs outside.
    _glow(canvas, Offset(w * 0.82, h * 0.24), w * 0.16,
        const Color(0xFFFFF7D6), 0.8);
    for (var i = 0; i < 9; i++) {
      final bx = win.left + _rand(i, 601) * win.width;
      final by = win.top + win.height * (0.45 + _rand(i, 602) * 0.55);
      final br = w * (0.05 + _rand(i, 603) * 0.07);
      canvas.drawCircle(
        Offset(bx, by),
        br,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF2F5D33).withValues(alpha: 0.55),
              const Color(0xFF2F5D33).withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: Offset(bx, by), radius: br)),
      );
    }
    // Frame and glazing bars.
    final frame = Paint()..color = const Color(0xFF2A1D12);
    canvas.drawRect(
      Rect.fromLTWH(win.left - w * 0.018, win.top - h * 0.014,
          win.width + w * 0.036, h * 0.016),
      frame,
    );
    canvas.drawRect(
      Rect.fromLTWH(win.left - w * 0.018, win.bottom, win.width + w * 0.036,
          h * 0.016),
      frame,
    );
    canvas.drawRect(
      Rect.fromLTWH(win.left - w * 0.018, win.top, w * 0.018, win.height),
      frame,
    );
    canvas.drawRect(
      Rect.fromLTWH(win.right, win.top, w * 0.018, win.height),
      frame,
    );
    canvas.drawRect(
      Rect.fromLTWH(win.center.dx - w * 0.007, win.top, w * 0.014,
          win.height),
      frame,
    );
    canvas.drawRect(
      Rect.fromLTWH(win.left, win.center.dy - h * 0.007, win.width, h * 0.014),
      frame,
    );
    // Glass sheen diagonal.
    canvas.save();
    canvas.clipRect(win);
    canvas.drawPath(
      Path()
        ..moveTo(win.left + win.width * 0.15, win.bottom)
        ..lineTo(win.left + win.width * 0.55, win.top)
        ..lineTo(win.left + win.width * 0.72, win.top)
        ..lineTo(win.left + win.width * 0.32, win.bottom)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.14),
    );
    canvas.restore();
    // Light shafts from the window across the plant.
    for (var i = 0; i < 3; i++) {
      final topX = w * (0.60 + i * 0.13);
      final shaft = Path()
        ..moveTo(topX, h * 0.15)
        ..lineTo(topX + w * 0.07, h * 0.15)
        ..lineTo(topX - w * 0.30, h * 0.80)
        ..lineTo(topX - w * 0.40, h * 0.80)
        ..close();
      canvas.drawPath(
        shaft,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              const Color(0xFFFDE68A).withValues(alpha: 0.13),
              const Color(0xFFFDE68A).withValues(alpha: 0),
            ],
          ).createShader(shaft.getBounds()),
      );
    }
    // Windowsill the pot stands on.
    final sill = Rect.fromLTWH(0, h * 0.775, w, h * 0.055);
    canvas.drawRect(
      sill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF5C4630), Color(0xFF33241A)],
        ).createShader(sill),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.775, w, 3),
      Paint()..color = const Color(0xFFC8A878).withValues(alpha: 0.8),
    );
    for (var i = 0; i < 14; i++) {
      final y = h * 0.785 + _rand(i, 611) * h * 0.035;
      final x = _rand(i, 612) * w * 0.8;
      _line(canvas, Offset(x, y), Offset(x + w * 0.14, y),
          const Color(0xFF8A6D4B), 1.1, alpha: 0.3);
    }
    // Wall below the sill falls into shadow.
    final below = Rect.fromLTWH(0, h * 0.83, w, h * 0.17);
    canvas.drawRect(
      below,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF0E2A18), Color(0xFF06170D)],
        ).createShader(below),
    );
  }

  /// One layer of fronds. Each frond is an arching stem with
  /// pairs of individual veined leaflets; growth unfurls the
  /// stem and each leaflet springs open with its own stagger,
  /// the tip still curled in a fiddlehead while it grows.
  /// Back fronds are darker and simpler for depth.
  void _fernFronds(
    Canvas canvas,
    Size size,
    double grow, {
    required bool back,
  }) {
    final w = size.width;
    final h = size.height;
    final crown = Offset(w * 0.5, h * 0.685);
    // Frond definitions: direction, length, arch height.
    const fronds = <(double, double, double)>[
      (-0.95, 0.46, 0.30),
      (-0.62, 0.55, 0.42),
      (-0.28, 0.60, 0.50),
      (0.05, 0.62, 0.54),
      (0.38, 0.58, 0.48),
      (0.70, 0.52, 0.40),
      (1.00, 0.44, 0.28),
      (-0.45, 0.50, 0.36),
      (0.55, 0.48, 0.34),
    ];
    final indices = back ? const [0, 2, 4, 6] : const [1, 3, 5, 7, 8];
    for (final fi in indices) {
      final def = fronds[fi];
      // Each frond unfurls on its own stagger.
      final local = _clamp01((grow - fi * 0.045) / 0.62);
      // Spring unfurl: each frond overshoots its arch by a
      // few percent, then settles back onto it.
      final unfurl = _spring01(local);
      if (unfurl <= 0.01) continue;
      // Droop as the plant dries: the arch sags a little.
      final droop = (1 - grow) * h * 0.035;
      final dirX = def.$1;
      final length = w * def.$2 * (0.35 + unfurl * 0.65);
      final arch = h * def.$3 * (0.30 + unfurl * 0.70);
      // Depth parallax: front fronds travel further than the
      // back layer, and the control point lags the tip.
      final sway = math.sin(t * math.pi * 2 * 0.7 + fi * 1.6) *
          w *
          (back ? 0.0033 : 0.0069);
      final tip = Offset(
        crown.dx + dirX * length + sway,
        crown.dy - arch + droop + math.abs(dirX) * h * 0.16,
      );
      final ctrl = Offset(
        crown.dx + dirX * length * 0.42 + sway * (back ? 0.25 : 0.45),
        crown.dy - arch * 1.12 + droop * 0.5,
      );
      // Point on the quadratic stem at parameter s.
      Offset stemAt(double s) {
        final a = (1 - s) * (1 - s);
        final b = 2 * (1 - s) * s;
        final c = s * s;
        return Offset(
          a * crown.dx + b * ctrl.dx + c * tip.dx,
          a * crown.dy + b * ctrl.dy + c * tip.dy,
        );
      }

      Offset tangentAt(double s) {
        final p1 = stemAt(math.max(0.0, s - 0.02));
        final p2 = stemAt(math.min(1.0, s + 0.02));
        return p2 - p1;
      }

      final stemColor =
          back ? const Color(0xFF1E4D2A) : const Color(0xFF2F6B3A);
      // Stem, tapering by drawing it in segments.
      for (var sIdx = 0; sIdx < 12; sIdx++) {
        final s0 = sIdx / 12;
        final s1 = (sIdx + 1) / 12;
        _line(
          canvas,
          stemAt(s0),
          stemAt(s1),
          stemColor,
          w * (0.010 - s0 * 0.006) * (back ? 0.85 : 1.0),
        );
      }
      // Leaflet pairs along the stem.
      final pairs = back ? 11 : 14;
      for (var p = 0; p < pairs; p++) {
        final s = 0.10 + (p / pairs) * 0.88;
        // Leaflets near the tip open last.
        final leafGrow = _clamp01((unfurl - s * 0.72) / 0.28);
        if (leafGrow <= 0.02) continue;
        // Spring overshoot as each leaflet opens.
        final spring = leafGrow < 1
            ? 1 + math.sin(leafGrow * math.pi) * 0.18 * (1 - leafGrow)
            : 1.0;
        final base = stemAt(s);
        final tangent = tangentAt(s);
        final stemAngle = math.atan2(tangent.dy, tangent.dx);
        // Leaflets are longest mid-frond, shorter at both ends.
        final sizeProfile = math.sin(math.pi * (0.12 + s * 0.80));
        final leafLen = w *
            (back ? 0.085 : 0.105) *
            sizeProfile *
            leafGrow *
            spring;
        if (leafLen < 2) continue;
        for (final side in [-1.0, 1.0]) {
          // Leaflets angle forward toward the tip, opening
          // wider as they mature.
          final spread = _lerp(0.35, 0.95, leafGrow);
          final angle = stemAngle + side * spread;
          _fernLeaflet(
            canvas,
            size,
            base: base,
            angle: angle,
            length: leafLen,
            back: back,
            seed: fi * 31 + p * 2 + (side > 0 ? 1 : 0),
            dew: grow,
          );
        }
      }
      // Fiddlehead curl at the tip while the frond still grows.
      if (unfurl < 0.92) {
        final curlR = w * 0.030 * (1 - unfurl * 0.55);
        final tangent = tangentAt(1);
        final tipAngle = math.atan2(tangent.dy, tangent.dx);
        for (var seg = 0; seg < 10; seg++) {
          final a0 = tipAngle + seg / 10 * math.pi * 1.7;
          final a1 = tipAngle + (seg + 1) / 10 * math.pi * 1.7;
          final r0 = curlR * (1 - seg / 14);
          final r1 = curlR * (1 - (seg + 1) / 14);
          _line(
            canvas,
            tip + Offset(math.cos(a0), math.sin(a0)) * r0,
            tip + Offset(math.cos(a1), math.sin(a1)) * r1,
            stemColor,
            w * 0.006,
          );
        }
        canvas.drawCircle(
          tip + Offset(math.cos(tipAngle), math.sin(tipAngle)) * curlR,
          w * 0.008,
          Paint()..color = const Color(0xFF86EFAC),
        );
      }
    }
  }

  /// One fern leaflet: a lanceolate blade with a gradient from
  /// base to tip, a pale midrib, fine side veins on the front
  /// layer, a serrated feel from alternating edge notches, and
  /// dew droplets when the plant is well watered.
  void _fernLeaflet(
    Canvas canvas,
    Size size, {
    required Offset base,
    required double angle,
    required double length,
    required bool back,
    required int seed,
    required double dew,
  }) {
    final w = size.width;
    final dir = Offset(math.cos(angle), math.sin(angle));
    final normal = Offset(-dir.dy, dir.dx);
    // The blade droops gently under its own weight.
    final tip = base + dir * length + Offset(0, length * 0.16);
    final width = length * 0.30;
    final mid = base + dir * (length * 0.5) + Offset(0, length * 0.05);
    final blade = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(
        (mid + normal * width).dx,
        (mid + normal * width).dy,
        tip.dx,
        tip.dy,
      )
      ..quadraticBezierTo(
        (mid - normal * width * 0.82).dx,
        (mid - normal * width * 0.82).dy,
        base.dx,
        base.dy,
      )
      ..close();
    final tint = _rand(seed, 621);
    final light = back
        ? Color.lerp(const Color(0xFF2F6B3A), const Color(0xFF3E7D47), tint)!
        : Color.lerp(const Color(0xFF4CAF50), const Color(0xFF7ED957), tint)!;
    final dark = back ? const Color(0xFF14351E) : const Color(0xFF1E5B2A);
    canvas.drawPath(
      blade,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, dark],
        ).createShader(blade.getBounds()),
    );
    // Midrib.
    _stroke(
      canvas,
      Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, tip.dx, tip.dy),
      back ? const Color(0xFF3E7D47) : const Color(0xFFB7E4A8),
      w * 0.0035,
      alpha: 0.85,
    );
    if (!back) {
      // Side veins angling toward the tip.
      for (var v = 1; v <= 4; v++) {
        final f = v / 5;
        final veinBase = base + dir * (length * f) +
            Offset(0, length * 0.16 * f * f);
        final veinLen = width * (1 - f * 0.55);
        for (final side in [-1.0, 1.0]) {
          final veinTip = veinBase +
              normal * (side * veinLen) +
              dir * (length * 0.10);
          _line(canvas, veinBase, veinTip, const Color(0xFFB7E4A8), 0.9,
              alpha: 0.45);
        }
      }
      // Dew droplets beading on the blade at high moisture.
      if (dew > 0.55 && seed % 3 == 0) {
        final dropAt = base + dir * (length * 0.55) +
            normal * (width * 0.25) +
            Offset(0, length * 0.05);
        final r = w * 0.006 * _clamp01((dew - 0.55) / 0.45);
        if (r > 0.8) {
          canvas.drawCircle(
            dropAt,
            r,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-0.4, -0.4),
                colors: [
                  Colors.white.withValues(alpha: 0.95),
                  const Color(0xFFBAE6FD).withValues(alpha: 0.55),
                ],
              ).createShader(
                Rect.fromCircle(center: dropAt, radius: r),
              ),
          );
        }
      }
    }
  }

  /// Terracotta pot and saucer: speckled fired clay with a rim
  /// band, a hairline crack, a damp tide-mark that climbs as
  /// the soil wets, and granular soil with pebbles and perlite
  /// that darkens with moisture.
  void _fernPot(Canvas canvas, Size size, double grow) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final rimY = h * 0.668;
    final baseY = h * 0.788;
    final rimW = w * 0.40;
    final baseW = w * 0.295;
    _softShadow(canvas, Offset(cx, baseY + h * 0.022), rimW * 1.25,
        h * 0.04, 0.55);
    // Saucer.
    final saucer = Path()
      ..moveTo(cx - rimW * 0.56, baseY + h * 0.004)
      ..quadraticBezierTo(
        cx,
        baseY + h * 0.045,
        cx + rimW * 0.56,
        baseY + h * 0.004,
      )
      ..lineTo(cx + rimW * 0.50, baseY - h * 0.010)
      ..quadraticBezierTo(
        cx,
        baseY + h * 0.022,
        cx - rimW * 0.50,
        baseY - h * 0.010,
      )
      ..close();
    canvas.drawPath(
      saucer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF8A4A2B),
            Color(0xFFC4703F),
            Color(0xFF7A3E22),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(saucer.getBounds()),
    );
    // Water pooled in the saucer when well watered.
    if (grow > 0.4) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, baseY + h * 0.010),
          width: rimW * 0.92,
          height: h * 0.020,
        ),
        Paint()
          ..color = const Color(0xFF7DD3FC)
              .withValues(alpha: 0.35 * _clamp01((grow - 0.4) / 0.6)),
      );
    }
    // Pot body.
    final body = Path()
      ..moveTo(cx - rimW / 2, rimY)
      ..lineTo(cx - baseW / 2, baseY - h * 0.012)
      ..quadraticBezierTo(
        cx - baseW / 2,
        baseY,
        cx - baseW / 2 + w * 0.02,
        baseY,
      )
      ..lineTo(cx + baseW / 2 - w * 0.02, baseY)
      ..quadraticBezierTo(
        cx + baseW / 2,
        baseY,
        cx + baseW / 2,
        baseY - h * 0.012,
      )
      ..lineTo(cx + rimW / 2, rimY)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF7A3E22),
            Color(0xFFB45F35),
            Color(0xFFD98A56),
            Color(0xFFA0522D),
            Color(0xFF5E2F18),
          ],
          stops: const [0, 0.28, 0.48, 0.78, 1],
        ).createShader(body.getBounds()),
    );
    canvas.save();
    canvas.clipPath(body);
    // Fired-clay speckle and horizontal throwing rings.
    for (var i = 0; i < 70; i++) {
      final x = cx + (_rand(i, 631) - 0.5) * rimW * 0.94;
      final y = rimY + _rand(i, 632) * (baseY - rimY);
      canvas.drawCircle(
        Offset(x, y),
        0.8 + _rand(i, 633) * 1.4,
        Paint()
          ..color = (i.isEven
                  ? const Color(0xFFF2C49B)
                  : const Color(0xFF5E2F18))
              .withValues(alpha: 0.16 + _rand(i, 634) * 0.2),
      );
    }
    for (var i = 0; i < 5; i++) {
      final y = rimY + (baseY - rimY) * (0.22 + i * 0.17);
      _line(canvas, Offset(cx - rimW / 2, y), Offset(cx + rimW / 2, y),
          const Color(0xFF5E2F18), 1.2, alpha: 0.22);
    }
    // Hairline crack wandering down one side.
    _stroke(
      canvas,
      Path()
        ..moveTo(cx + rimW * 0.30, rimY + h * 0.02)
        ..lineTo(cx + rimW * 0.27, rimY + h * 0.055)
        ..lineTo(cx + rimW * 0.32, rimY + h * 0.085)
        ..lineTo(cx + rimW * 0.29, rimY + h * 0.115),
      const Color(0xFF3E2010),
      1.4,
      alpha: 0.6,
    );
    // Damp band climbing from the base as moisture rises.
    final dampH = (baseY - rimY) * (0.15 + grow * 0.55);
    final damp = Rect.fromLTRB(
      cx - rimW / 2,
      baseY - dampH,
      cx + rimW / 2,
      baseY,
    );
    canvas.drawRect(
      damp,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF3E2010).withValues(alpha: 0),
            const Color(0xFF3E2010).withValues(alpha: 0.28 + grow * 0.3),
          ],
        ).createShader(damp),
    );
    // Window-light highlight down the lit side.
    canvas.drawRect(
      Rect.fromLTWH(cx + rimW * 0.16, rimY, rimW * 0.10, baseY - rimY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.20),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(body.getBounds()),
    );
    canvas.restore();
    // Rim band.
    final band = RRect.fromRectAndRadius(
      Rect.fromLTRB(cx - rimW * 0.53, rimY - h * 0.030, cx + rimW * 0.53,
          rimY + h * 0.016),
      Radius.circular(w * 0.016),
    );
    canvas.drawRRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF8A4A2B),
            Color(0xFFD98A56),
            Color(0xFFB45F35),
            Color(0xFF5E2F18),
          ],
          stops: const [0, 0.42, 0.72, 1],
        ).createShader(band.outerRect),
    );
    canvas.drawRect(
      Rect.fromLTWH(band.left, band.top, band.width, 2.5),
      Paint()..color = const Color(0xFFF2C49B).withValues(alpha: 0.8),
    );
    // Soil surface: darkens and glistens as it wets.
    final soilRect = Rect.fromCenter(
      center: Offset(cx, rimY - h * 0.028),
      width: rimW * 0.96,
      height: h * 0.042,
    );
    final drySoil = const Color(0xFF6B4A2E);
    final wetSoil = const Color(0xFF2E1D10);
    canvas.drawOval(
      soilRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.2, -0.3),
          colors: [
            Color.lerp(drySoil, wetSoil, grow * 0.7)!,
            Color.lerp(drySoil, wetSoil, grow)!,
          ],
        ).createShader(soilRect),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(soilRect));
    // Granules, pebbles and white perlite bits.
    for (var i = 0; i < 80; i++) {
      final x = cx + (_rand(i, 641) - 0.5) * soilRect.width * 0.94;
      final y = soilRect.center.dy +
          (_rand(i, 642) - 0.5) * soilRect.height * 0.85;
      final kind = _rand(i, 643);
      final color = kind > 0.86
          ? const Color(0xFFF5F0E6)
          : kind > 0.7
              ? const Color(0xFF9A8B7A)
              : Color.lerp(
                  const Color(0xFF8A6238),
                  const Color(0xFF1D1208),
                  _rand(i, 644),
                )!;
      canvas.drawCircle(
        Offset(x, y),
        0.9 + _rand(i, 645) * 1.9,
        Paint()..color = color.withValues(alpha: 0.9),
      );
    }
    // Wet sheen patches.
    if (grow > 0.3) {
      for (var i = 0; i < 4; i++) {
        final x = cx + (_rand(i, 646) - 0.5) * soilRect.width * 0.6;
        final y = soilRect.center.dy + (_rand(i, 647) - 0.5) * h * 0.02;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, y),
            width: w * 0.07,
            height: h * 0.012,
          ),
          Paint()
            ..color = const Color(0xFFBAE6FD)
                .withValues(alpha: 0.20 * grow),
        );
      }
    }
    canvas.restore();
    // Two tiny sprouts at the crown when the plant thrives.
    if (grow > 0.5) {
      for (final dx in [-0.09, 0.11]) {
        final base = Offset(cx + w * dx, rimY - h * 0.032);
        final sproutH = h * 0.045 * _clamp01((grow - 0.5) / 0.5);
        _stroke(
          canvas,
          Path()
            ..moveTo(base.dx, base.dy)
            ..quadraticBezierTo(
              base.dx + w * 0.008,
              base.dy - sproutH * 0.6,
              base.dx,
              base.dy - sproutH,
            ),
          const Color(0xFF4CAF50),
          2.2,
        );
        for (final side in [-1.0, 1.0]) {
          _fernLeaflet(
            canvas,
            size,
            base: base + Offset(0, -sproutH),
            angle: -math.pi / 2 + side * 0.85,
            length: w * 0.035 * _clamp01((grow - 0.5) / 0.5),
            back: false,
            seed: dx > 0 ? 77 : 78,
            dew: 0,
          );
        }
      }
    }
  }

  /// Small flower buds nestled in the crown at full growth:
  /// layered petals around a golden centre.
  void _fernBuds(Canvas canvas, Size size, double grow) {
    final w = size.width;
    final h = size.height;
    final bloom = _clamp01((grow - 0.62) / 0.38);
    if (bloom <= 0.02) return;
    const spots = <(double, double)>[(0.415, 0.585), (0.585, 0.565)];
    for (var b = 0; b < spots.length; b++) {
      final c = Offset(w * spots[b].$1, h * spots[b].$2);
      final r = w * 0.030 * bloom;
      _glow(canvas, c, r * 2.4, const Color(0xFFF9A8D4), 0.35 * bloom);
      for (var layer = 0; layer < 2; layer++) {
        final petals = layer == 0 ? 6 : 5;
        final petalR = r * (layer == 0 ? 1.0 : 0.62);
        for (var p = 0; p < petals; p++) {
          final a = p / petals * math.pi * 2 +
              layer * 0.5 +
              math.sin(t * math.pi * 2 + b) * 0.04;
          final pc = c + Offset(math.cos(a), math.sin(a)) * petalR * 0.72;
          canvas.save();
          canvas.translate(pc.dx, pc.dy);
          canvas.rotate(a);
          final petal = Rect.fromCenter(
            center: Offset.zero,
            width: petalR * 1.15,
            height: petalR * 0.72,
          );
          canvas.drawOval(
            petal,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-0.4, 0),
                colors: layer == 0
                    ? const [Color(0xFFFBCFE8), Color(0xFFF472B6)]
                    : const [Color(0xFFFDF2F8), Color(0xFFF9A8D4)],
              ).createShader(petal),
          );
          canvas.restore();
        }
      }
      canvas.drawCircle(
        c,
        r * 0.34,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: const [Color(0xFFFDE68A), Color(0xFFD97706)],
          ).createShader(Rect.fromCircle(center: c, radius: r * 0.34)),
      );
      for (var i = 0; i < 6; i++) {
        final a = i / 6 * math.pi * 2;
        canvas.drawCircle(
          c + Offset(math.cos(a), math.sin(a)) * r * 0.20,
          r * 0.07,
          Paint()..color = const Color(0xFF92400E),
        );
      }
    }
  }

  /// Watering: a rose head cropped at the top-left sprinkles
  /// droplets that accelerate as they fall, splash crowns on
  /// the soil and leaves, and ripples where they land. Active
  /// while the moisture is climbing.
  void _fernWater(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final watering = _seg(t, 0.02, 0.07) * (1 - _seg(t, 0.40, 0.48));
    if (watering <= 0.02) return;
    // The rose dips in anticipation as watering starts and
    // lifts with a small settle as it ends.
    final rose = Offset(
      w * 0.235,
      h * 0.175 +
          _pulseWindow(t, 0.0, 0.07) * h * 0.012 -
          _settle(t, 0.48, 0.14) * h * 0.008,
    );
    _stroke(
      canvas,
      Path()
        ..moveTo(-w * 0.02, h * 0.075)
        ..quadraticBezierTo(w * 0.10, h * 0.10, rose.dx - w * 0.035,
            rose.dy - h * 0.02),
      const Color(0xFF2F6B3A),
      w * 0.030,
    );
    _stroke(
      canvas,
      Path()
        ..moveTo(-w * 0.02, h * 0.068)
        ..quadraticBezierTo(w * 0.10, h * 0.093, rose.dx - w * 0.035,
            rose.dy - h * 0.027),
      const Color(0xFF7ED957),
      w * 0.010,
      alpha: 0.7,
    );
    canvas.save();
    canvas.translate(rose.dx, rose.dy);
    canvas.rotate(0.5 + watering * 0.06 + _settle(t, 0.48, 0.14) * 0.03);
    final roseRect = Rect.fromCenter(
      center: Offset.zero,
      width: w * 0.085,
      height: h * 0.038,
    );
    canvas.drawOval(
      roseRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF4CAF50), Color(0xFF1E5B2A)],
        ).createShader(roseRect),
    );
    for (var i = 0; i < 7; i++) {
      canvas.drawCircle(
        Offset((i - 3) * w * 0.011, h * 0.006),
        1.6,
        Paint()..color = const Color(0xFF0B2415),
      );
    }
    canvas.restore();
    // Droplets: spawn under the rose, spread as they fall and
    // accelerate with gravity (distance grows with phase^2).
    final soilY = h * 0.645;
    for (var i = 0; i < 26; i++) {
      final phase = (t * 2.2 + _rand(i, 651)) % 1.0;
      final spread = w * (0.12 + _rand(i, 652) * 0.30);
      final x = rose.dx + spread * phase +
          math.sin(phase * 4 + i) * w * 0.004;
      final y = rose.dy + (soilY - rose.dy) * phase * phase;
      final len = h * (0.012 + phase * 0.030);
      _line(
        canvas,
        Offset(x, y - len),
        Offset(x + spread * 0.02, y),
        const Color(0xFFBAE6FD),
        w * 0.0045,
        alpha: 0.75 * watering * math.sin(phase * math.pi),
      );
      canvas.drawCircle(
        Offset(x, y),
        w * 0.0042,
        Paint()
          ..color = const Color(0xFFE0F2FE)
              .withValues(alpha: 0.9 * watering),
      );
    }
    // Splash crowns and ripples on the soil.
    for (var i = 0; i < 9; i++) {
      final phase = (t * 2.2 + _rand(i, 653)) % 1.0;
      final x = w * 0.5 + (_rand(i, 654) - 0.5) * w * 0.30;
      final y = soilY + (_rand(i, 655) - 0.5) * h * 0.018;
      if (phase < 0.35) {
        final f = phase / 0.35;
        for (var d = 0; d < 5; d++) {
          final a = math.pi * (0.15 + d * 0.175);
          final dx = math.cos(a) * w * 0.020 * f;
          final dy = -math.sin(a) * h * 0.022 * math.sin(f * math.pi);
          canvas.drawCircle(
            Offset(x + dx, y + dy),
            w * 0.0032,
            Paint()
              ..color = const Color(0xFFBAE6FD)
                  .withValues(alpha: (1 - f) * 0.9 * watering),
          );
        }
      }
      final rippleR = w * (0.012 + phase * 0.045);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y),
          width: rippleR * 2,
          height: rippleR * 0.36,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFFBAE6FD)
              .withValues(alpha: (1 - phase) * 0.5 * watering),
      );
    }
  }

  /// A detailed butterfly that flutters in at full growth,
  /// settles near a bud with slow wing beats, then leaves as
  /// the plant dries. Wings carry a gradient, dark border,
  /// white spots and veins; the body is fuzzy with clubbed
  /// antennae.
  void _fernButterfly(Canvas canvas, Size size, double grow) {
    final w = size.width;
    final h = size.height;
    final arrive = _seg(t, 0.46, 0.58);
    final leave = _seg(t, 0.70, 0.82);
    final presence = arrive * (1 - leave);
    if (presence <= 0.01) return;
    // Flight path: swoops in from the top-right, hovers by the
    // right bud, then climbs away.
    final hover = Offset(
      w * 0.645 + math.sin(t * math.pi * 2 * 2.2) * w * 0.012,
      h * 0.475 +
          math.sin(t * math.pi * 2 * 3.1) * h * 0.012 +
          _settle(t, 0.58, 0.16) * h * 0.010,
    );
    final from = Offset(w * 1.08, h * 0.16);
    final to = Offset(w * 1.10, h * 0.10);
    final pos = leave > 0
        ? Offset(
            _lerp(hover.dx, to.dx, _easeIn(leave)),
            _lerp(hover.dy, to.dy, _easeIn(leave)) -
                math.sin(leave * math.pi) * h * 0.05,
          )
        : Offset(
            _lerp(from.dx, hover.dx, _easeOut(arrive)),
            _lerp(from.dy, hover.dy, _easeOut(arrive)) +
                math.sin(arrive * math.pi * 2.2) * h * 0.035,
          );
    final flying = (arrive < 1 || leave > 0) ? 1.0 : 0.35;
    final flap = math.cos(t * math.pi * 2 * (4 + flying * 9));
    final wingOpen = 0.25 + 0.75 * flap.abs();
    final tilt = math.sin(t * math.pi * 2 * 1.7) * 0.16;
    // Soft shadow on the leaves below.
    _softShadow(
      canvas,
      pos + Offset(w * 0.02, h * 0.085),
      w * 0.11 * presence,
      h * 0.022,
      0.30 * presence,
    );
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(tilt);
    canvas.scale(presence < 1 ? 0.7 + presence * 0.3 : 1.0);
    final wingL = w * 0.085;
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(side * wingOpen, 1);
      // Forewing: broad rounded triangle sweeping up.
      final fore = Path()
        ..moveTo(0, -h * 0.008)
        ..cubicTo(
          wingL * 0.55,
          -h * 0.075,
          wingL * 1.05,
          -h * 0.070,
          wingL * 1.02,
          -h * 0.028,
        )
        ..cubicTo(
          wingL * 0.98,
          h * 0.008,
          wingL * 0.45,
          h * 0.012,
          0,
          h * 0.006,
        )
        ..close();
      canvas.drawPath(
        fore,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.7, 0.4),
            colors: const [
              Color(0xFFFDE68A),
              Color(0xFFF59E0B),
              Color(0xFFB45309),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(fore.getBounds()),
      );
      // Hindwing: rounder, with a small tail.
      final hind = Path()
        ..moveTo(0, h * 0.004)
        ..cubicTo(
          wingL * 0.70,
          h * 0.002,
          wingL * 0.88,
          h * 0.038,
          wingL * 0.66,
          h * 0.068,
        )
        ..quadraticBezierTo(wingL * 0.78, h * 0.092, wingL * 0.60, h * 0.082)
        ..cubicTo(
          wingL * 0.30,
          h * 0.078,
          wingL * 0.08,
          h * 0.040,
          0,
          h * 0.016,
        )
        ..close();
      canvas.drawPath(
        hind,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.7, -0.3),
            colors: const [
              Color(0xFFFBBF24),
              Color(0xFFD97706),
              Color(0xFF92400E),
            ],
            stops: const [0, 0.6, 1],
          ).createShader(hind.getBounds()),
      );
      // Dark borders with white spots.
      _stroke(canvas, fore, const Color(0xFF1F2937), w * 0.009);
      _stroke(canvas, hind, const Color(0xFF1F2937), w * 0.008);
      const spots = <(double, double)>[
        (0.92, -0.052),
        (0.99, -0.030),
        (0.94, -0.008),
        (0.72, 0.058),
        (0.52, 0.072),
      ];
      for (final spot in spots) {
        canvas.drawCircle(
          Offset(wingL * spot.$1, h * spot.$2),
          w * 0.0075,
          Paint()..color = Colors.white.withValues(alpha: 0.95),
        );
      }
      // Wing veins fanning from the body.
      for (var v = 0; v < 4; v++) {
        final a = -0.9 + v * 0.42;
        _line(
          canvas,
          Offset(0, 0),
          Offset(math.cos(a) * wingL * 0.92, math.sin(a) * h * 0.062),
          const Color(0xFF92400E),
          1.1,
          alpha: 0.55,
        );
      }
      // A dark eye-spot on the forewing.
      canvas.drawCircle(
        Offset(wingL * 0.62, -h * 0.038),
        w * 0.013,
        Paint()..color = const Color(0xFF1F2937),
      );
      canvas.drawCircle(
        Offset(wingL * 0.62, -h * 0.038),
        w * 0.006,
        Paint()..color = const Color(0xFF38BDF8),
      );
      canvas.restore();
    }
    // Fuzzy body: segmented abdomen, thorax, head, antennae.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, h * 0.026),
        width: w * 0.026,
        height: h * 0.075,
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF111827),
            Color(0xFF4B3621),
            Color(0xFF111827),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(
          Rect.fromCenter(
            center: Offset(0, h * 0.026),
            width: w * 0.026,
            height: h * 0.075,
          ),
        ),
    );
    for (var i = 0; i < 4; i++) {
      _line(
        canvas,
        Offset(-w * 0.011, h * (0.012 + i * 0.014)),
        Offset(w * 0.011, h * (0.012 + i * 0.014)),
        const Color(0xFFF6C87E),
        1.3,
        alpha: 0.6,
      );
    }
    canvas.drawCircle(
      Offset(0, -h * 0.016),
      w * 0.014,
      Paint()..color = const Color(0xFF241708),
    );
    for (final side in [-1.0, 1.0]) {
      final swayA = math.sin(t * math.pi * 2 * 3 + side) * 0.08;
      final tipA = Offset(
        side * w * 0.038,
        -h * 0.062 + swayA * h * 0.02,
      );
      _stroke(
        canvas,
        Path()
          ..moveTo(side * w * 0.006, -h * 0.024)
          ..quadraticBezierTo(
            side * w * 0.026,
            -h * 0.052,
            tipA.dx,
            tipA.dy,
          ),
        const Color(0xFF241708),
        1.8,
      );
      canvas.drawCircle(
        tipA,
        w * 0.006,
        Paint()..color = const Color(0xFFF59E0B),
      );
    }
    canvas.restore();
  }

  // ---- Tempo: a wooden metronome at 120 BPM ----------------------------
  //
  // The loop is eight seconds and the needle completes eight
  // full swings in it, so it reaches an extreme — a beat —
  // every half second: a true 120 BPM. Each beat fires a pulse
  // that decays, lights the next beat dot, and rolls the beat
  // counter.

  /// Needle angle at loop position [time]: a true pendulum
  /// cosine, extremes exactly on the beats.
  double _tempoAngle(double time) {
    return 0.52 * math.cos(time * math.pi * 2 * 8);
  }

  void _tempo(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF2E1A3E), Color(0xFF1D1030), Color(0xFF120822)],
      const Color(0xFFA78BFA),
      seed: 17,
      glowAt: const Offset(0.5, 0.40),
    );
    final w = size.width;
    final h = size.height;
    final beatFloat = t * 16;
    final beatIndex = beatFloat.floor() % 4;
    final beatPhase = beatFloat % 1.0;
    final pulse = math.exp(-beatPhase * 5.5);

    _tempoStage(canvas, size);
    _tempoBody(canvas, size, pulse);
    _header(canvas, size, 'Tempo', const Color(0xFFC4B5FD));

    // Live value: the tempo, the beat dots and the beat count.
    _rolling(
      canvas,
      center: Offset(w * 0.5, h * 0.862),
      prev: '120',
      current: '120',
      phase: 1,
      fontSize: w * 0.105,
      color: Colors.white,
      suffix: 'BPM',
      suffixColor: const Color(0xFFC4B5FD),
    );
    for (var i = 0; i < 4; i++) {
      final c = Offset(w * 0.5 + (i - 1.5) * w * 0.075, h * 0.928);
      final lit = i == beatIndex;
      if (lit) {
        _glow(canvas, c, w * (0.030 + pulse * 0.025),
            const Color(0xFFA78BFA), 0.55 + pulse * 0.4);
      }
      canvas.drawCircle(
        c,
        w * (lit ? 0.0135 + pulse * 0.004 : 0.0095),
        Paint()
          ..color = lit
              ? const Color(0xFFEDE9FE)
              : Colors.white.withValues(
                  // The next beat dot warms up in anticipation.
                  alpha: i == (beatIndex + 1) % 4 && beatPhase > 0.82
                      ? 0.32 + (beatPhase - 0.82) * 2.2
                      : 0.32,
                ),
      );
    }
    // Beat counter rolling 1-2-3-4 with each beat.
    final prevBeat = beatIndex == 0 ? 4 : beatIndex;
    _rolling(
      canvas,
      center: Offset(w * 0.5, h * 0.970),
      prev: 'BEAT $prevBeat',
      current: 'BEAT ${beatIndex + 1}',
      phase: _clamp01(beatPhase / 0.30),
      fontSize: w * 0.030,
      color: Colors.white.withValues(alpha: 0.55),
      direction: 1,
    );
  }

  /// The desk the metronome stands on: polished wood surface,
  /// sheet music with staff lines and notes, and a pencil.
  void _tempoStage(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final deskY = h * 0.775;
    final desk = Rect.fromLTWH(0, deskY, w, h - deskY);
    canvas.drawRect(
      desk,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF4A2E18), Color(0xFF241305)],
        ).createShader(desk),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, deskY, w, 3),
      Paint()..color = const Color(0xFFB07B3F).withValues(alpha: 0.75),
    );
    for (var i = 0; i < 18; i++) {
      final y = deskY + _rand(i, 701) * (h - deskY);
      final x = _rand(i, 702) * w * 0.75;
      _line(canvas, Offset(x, y), Offset(x + w * 0.16, y),
          const Color(0xFF8A5A2B), 1.1,
          alpha: 0.14 + _rand(i, 703) * 0.16);
    }
    // Warm pool of light under the metronome.
    final pool = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.80),
      width: w * 0.95,
      height: h * 0.16,
    );
    canvas.drawOval(
      pool,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFA78BFA).withValues(alpha: 0.16),
            const Color(0xFFA78BFA).withValues(alpha: 0),
          ],
        ).createShader(pool),
    );
    // Sheet music leaning at the left of the desk.
    canvas.save();
    canvas.translate(w * 0.145, h * 0.685);
    canvas.rotate(-0.10);
    final sheet = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w * 0.20, height: h * 0.24),
      Radius.circular(w * 0.01),
    );
    _softShadow(canvas, Offset(w * 0.01, h * 0.125), w * 0.20, h * 0.03, 0.5);
    canvas.drawRRect(
      sheet,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [Color(0xFFF7F0DC), Color(0xFFE4D6B8)],
        ).createShader(sheet.outerRect),
    );
    // Staff lines and notes.
    for (var staff = 0; staff < 3; staff++) {
      final topY = -h * 0.085 + staff * h * 0.075;
      for (var line = 0; line < 5; line++) {
        _line(
          canvas,
          Offset(-w * 0.082, topY + line * h * 0.009),
          Offset(w * 0.082, topY + line * h * 0.009),
          const Color(0xFF44403C),
          0.9,
          alpha: 0.75,
        );
      }
      for (var note = 0; note < 6; note++) {
        final nx = -w * 0.068 + note * w * 0.027;
        final ny = topY + _rand(staff * 6 + note, 711) * h * 0.036;
        canvas.save();
        canvas.translate(nx, ny);
        canvas.rotate(-0.35);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: w * 0.016,
            height: h * 0.011,
          ),
          Paint()..color = const Color(0xFF1C1917),
        );
        canvas.restore();
        _line(canvas, Offset(nx + w * 0.007, ny),
            Offset(nx + w * 0.007, ny - h * 0.034),
            const Color(0xFF1C1917), 1.4);
      }
    }
    canvas.restore();
    // Pencil resting on the right of the desk.
    canvas.save();
    canvas.translate(w * 0.845, h * 0.815);
    canvas.rotate(0.42);
    _softShadow(canvas, Offset(0, h * 0.014), w * 0.20, h * 0.02, 0.45);
    canvas.drawRect(
      Rect.fromLTWH(-w * 0.085, -h * 0.008, w * 0.15, h * 0.016),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFFF6C87E), Color(0xFFD97706)],
        ).createShader(
          Rect.fromLTWH(-w * 0.085, -h * 0.008, w * 0.15, h * 0.016),
        ),
    );
    final tip = Path()
      ..moveTo(w * 0.065, -h * 0.008)
      ..lineTo(w * 0.098, 0)
      ..lineTo(w * 0.065, h * 0.008)
      ..close();
    canvas.drawPath(tip, Paint()..color = const Color(0xFFF2DFB2));
    canvas.drawCircle(
      Offset(w * 0.092, 0),
      w * 0.004,
      Paint()..color = const Color(0xFF1C1917),
    );
    canvas.drawRect(
      Rect.fromLTWH(-w * 0.098, -h * 0.008, w * 0.016, h * 0.016),
      Paint()..color = const Color(0xFFF9A8D4),
    );
    canvas.restore();
  }

  /// The metronome: a polished wooden pyramid with bevelled
  /// sides and grain, an engraved brass scale plate, the needle
  /// with its sliding brass bob and motion ghosts, a winding
  /// key, and a beat pulse ring at each extreme.
  void _tempoBody(Canvas canvas, Size size, double pulse) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final baseY = h * 0.782;
    final topY = h * 0.205;
    final baseHalf = w * 0.235;
    final topHalf = w * 0.085;
    // Contact shadow trailing the needle's last position and
    // tightening on each beat.
    final shadowCx =
        cx + math.sin(_tempoAngle(_lagged(t, 0.012))) * w * 0.018;
    _softShadow(
      canvas,
      Offset(shadowCx, baseY + h * 0.018),
      baseHalf * (2.5 - pulse * 0.12),
      h * 0.045,
      0.55 + pulse * 0.08,
    );
    // Beat pulse ring expanding from the pivot housing.
    final pivot = Offset(cx, h * 0.715);
    canvas.drawCircle(
      pivot,
      w * (0.05 + (1 - pulse) * 0.16),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xFFC4B5FD).withValues(alpha: pulse * 0.4),
    );
    // Fainter echo ring trailing the beat pulse.
    canvas.drawCircle(
      pivot,
      w * (0.05 + (1 - pulse) * 0.23),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFC4B5FD).withValues(alpha: pulse * 0.18),
    );
    // Side faces of the pyramid (darker, in shade).
    for (final side in [-1.0, 1.0]) {
      final face = Path()
        ..moveTo(cx + side * topHalf, topY)
        ..lineTo(cx + side * (topHalf + w * 0.045), topY + h * 0.028)
        ..lineTo(cx + side * (baseHalf + w * 0.045), baseY - h * 0.01)
        ..lineTo(cx + side * baseHalf, baseY)
        ..close();
      canvas.drawPath(
        face,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: side < 0
                ? const [Color(0xFF3E2410), Color(0xFF241305)]
                : const [Color(0xFF5C3617), Color(0xFF33200E)],
          ).createShader(face.getBounds()),
      );
    }
    // Front face with polished wood gradient.
    final front = Path()
      ..moveTo(cx - topHalf, topY)
      ..lineTo(cx + topHalf, topY)
      ..lineTo(cx + baseHalf, baseY)
      ..lineTo(cx - baseHalf, baseY)
      ..close();
    canvas.drawPath(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF4A2A10),
            Color(0xFF8A5426),
            Color(0xFFB07B3F),
            Color(0xFF7A4A21),
            Color(0xFF3E2410),
          ],
          stops: const [0, 0.30, 0.50, 0.74, 1],
        ).createShader(front.getBounds()),
    );
    canvas.save();
    canvas.clipPath(front);
    // Wood grain running up the pyramid, converging with it.
    for (var i = 0; i < 22; i++) {
      final f = (i / 21 - 0.5) * 2;
      final wobble = (_rand(i, 721) - 0.5) * w * 0.02;
      _stroke(
        canvas,
        Path()
          ..moveTo(cx + f * baseHalf * 0.96, baseY)
          ..quadraticBezierTo(
            cx + f * baseHalf * 0.62 + wobble,
            (topY + baseY) / 2,
            cx + f * topHalf * 0.9,
            topY,
          ),
        i.isEven ? const Color(0xFF5C3617) : const Color(0xFFC89B62),
        1.2,
        alpha: 0.20 + _rand(i, 722) * 0.18,
      );
    }
    // A knot in the grain.
    final knot = Offset(cx - baseHalf * 0.52, h * 0.62);
    for (var r = 3; r >= 1; r--) {
      canvas.drawOval(
        Rect.fromCenter(
          center: knot,
          width: w * 0.016 * r,
          height: h * 0.020 * r,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFF3E2410).withValues(alpha: 0.4),
      );
    }
    // Polished sheen down the lit side.
    canvas.drawRect(
      Rect.fromLTWH(cx + baseHalf * 0.18, topY, baseHalf * 0.34, baseY - topY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.14),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(front.getBounds()),
    );
    canvas.restore();
    // Edge highlights where the faces meet.
    _line(canvas, Offset(cx - topHalf, topY), Offset(cx - baseHalf, baseY),
        const Color(0xFFF2C49B), 1.8, alpha: 0.5);
    _line(canvas, Offset(cx + topHalf, topY), Offset(cx + baseHalf, baseY),
        const Color(0xFFF2C49B), 1.8, alpha: 0.65);
    // Top cap and base plinth with felt feet.
    final cap = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, topY - h * 0.006),
        width: topHalf * 2 + w * 0.05,
        height: h * 0.026,
      ),
      Radius.circular(w * 0.012),
    );
    canvas.drawRRect(
      cap,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF3E2410),
            Color(0xFF8A5426),
            Color(0xFF2E1A08),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(cap.outerRect),
    );
    final plinth = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, baseY + h * 0.014),
        width: baseHalf * 2 + w * 0.075,
        height: h * 0.034,
      ),
      Radius.circular(w * 0.014),
    );
    canvas.drawRRect(
      plinth,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF6B4423), Color(0xFF33200E)],
        ).createShader(plinth.outerRect),
    );
    canvas.drawRect(
      Rect.fromLTWH(plinth.left, plinth.top, plinth.width, 2.5),
      Paint()..color = const Color(0xFFF2C49B).withValues(alpha: 0.7),
    );
    // Winding key on the right side, turning very slowly.
    final keyC = Offset(cx + baseHalf + w * 0.052, h * 0.665);
    _line(canvas, Offset(cx + baseHalf * 0.92, h * 0.665), keyC,
        const Color(0xFF9CA3AF), w * 0.012);
    canvas.save();
    canvas.translate(keyC.dx, keyC.dy);
    canvas.rotate(t * math.pi * 2 * 0.5);
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, side * h * 0.026),
          width: w * 0.034,
          height: h * 0.040,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.009
          ..color = const Color(0xFFC8A878),
      );
    }
    canvas.restore();
    canvas.drawCircle(
      keyC,
      w * 0.011,
      Paint()..color = const Color(0xFF8A6D4B),
    );

    _tempoScale(canvas, size, pivot);
    _tempoNeedle(canvas, size, pivot, pulse);
  }

  /// The engraved brass scale plate: a tapered inset with tempo
  /// markings from 40 to 208, tick lengths by importance, and
  /// the needle slot down its centre.
  void _tempoScale(Canvas canvas, Size size, Offset pivot) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final plateTop = h * 0.255;
    final plateBottom = h * 0.735;
    final plate = Path()
      ..moveTo(cx - w * 0.052, plateTop)
      ..lineTo(cx + w * 0.052, plateTop)
      ..lineTo(cx + w * 0.105, plateBottom)
      ..lineTo(cx - w * 0.105, plateBottom)
      ..close();
    canvas.drawPath(
      plate,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF8A6D2F),
            Color(0xFFF2D98C),
            Color(0xFFD9B45C),
            Color(0xFF8A6D2F),
          ],
          stops: const [0, 0.38, 0.68, 1],
        ).createShader(plate.getBounds()),
    );
    canvas.drawPath(
      plate,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF5C4514).withValues(alpha: 0.8),
    );
    // Engraved tempo marks: slow at the top, fast at the bottom,
    // spaced like a real metronome scale (denser when fast).
    const marks = [40, 60, 80, 100, 120, 144, 168, 192, 208];
    for (var i = 0; i < marks.length; i++) {
      final f = math.log(marks[i] / 40) / math.log(208 / 40);
      final y = _lerp(plateTop + h * 0.035, plateBottom - h * 0.045, f);
      final halfW = _lerp(w * 0.058, w * 0.108, f);
      final isTempo = marks[i] == 120;
      _line(
        canvas,
        Offset(cx - halfW * 0.82, y),
        Offset(cx - halfW * 0.30, y),
        const Color(0xFF5C4514),
        isTempo ? 2.6 : 1.6,
        alpha: isTempo ? 1.0 : 0.75,
      );
      _line(
        canvas,
        Offset(cx + halfW * 0.30, y),
        Offset(cx + halfW * 0.82, y),
        const Color(0xFF5C4514),
        isTempo ? 2.6 : 1.6,
        alpha: isTempo ? 1.0 : 0.75,
      );
      _text(
        canvas,
        '${marks[i]}',
        Offset(cx - halfW * 0.88, y),
        size: w * 0.024,
        color: isTempo
            ? const Color(0xFFFCD34D)
            : const Color(0xFFF2D98C),
        weight: isTempo ? FontWeight.w800 : FontWeight.w600,
        align: TextAlign.right,
      );
      _text(
        canvas,
        '${marks[i]}',
        Offset(cx + halfW * 0.88, y),
        size: w * 0.024,
        color: isTempo
            ? const Color(0xFFFCD34D)
            : const Color(0xFFF2D98C),
        weight: isTempo ? FontWeight.w800 : FontWeight.w600,
      );
      if (isTempo) {
        // The chosen tempo is ringed on the plate.
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, y),
            width: w * 0.055,
            height: h * 0.030,
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = const Color(0xFF7C2D12).withValues(alpha: 0.9),
        );
      }
    }
    // Fine ticks between the numbered marks.
    for (var i = 0; i < 28; i++) {
      final f = i / 27;
      final y = _lerp(plateTop + h * 0.035, plateBottom - h * 0.045, f);
      final halfW = _lerp(w * 0.058, w * 0.108, f);
      _line(canvas, Offset(cx - halfW * 0.55, y),
          Offset(cx - halfW * 0.32, y), const Color(0xFF5C4514), 1.0,
          alpha: 0.5);
      _line(canvas, Offset(cx + halfW * 0.32, y),
          Offset(cx + halfW * 0.55, y), const Color(0xFF5C4514), 1.0,
          alpha: 0.5);
    }
    // Needle slot down the centre.
    _line(canvas, Offset(cx, plateTop + h * 0.02),
        Offset(cx, pivot.dy), const Color(0xFF3E2E0E), w * 0.014,
        alpha: 0.85);
    _line(canvas, Offset(cx - w * 0.004, plateTop + h * 0.02),
        Offset(cx - w * 0.004, pivot.dy), const Color(0xFFFFF3C4), 1.2,
        alpha: 0.5);
    // Screws at the plate corners.
    for (final screw in [
      Offset(cx - w * 0.042, plateTop + h * 0.018),
      Offset(cx + w * 0.042, plateTop + h * 0.018),
      Offset(cx - w * 0.092, plateBottom - h * 0.018),
      Offset(cx + w * 0.092, plateBottom - h * 0.018),
    ]) {
      canvas.drawCircle(
        screw,
        w * 0.009,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: const [Color(0xFFF2D98C), Color(0xFF8A6D2F)],
          ).createShader(Rect.fromCircle(center: screw, radius: w * 0.009)),
      );
      _line(canvas, screw + Offset(-w * 0.006, 0),
          screw + Offset(w * 0.006, 0), const Color(0xFF5C4514), 1.4);
    }
  }

  /// The needle: motion ghosts behind it, a polished rod, the
  /// sliding brass bob set at the 120 mark with its screw, a
  /// counterweight below the pivot, and the pivot housing.
  void _tempoNeedle(
    Canvas canvas,
    Size size,
    Offset pivot,
    double pulse,
  ) {
    final w = size.width;
    final h = size.height;
    final length = h * 0.475;
    // Motion ghosts: the needle a few milliseconds ago, fading.
    for (var g = 3; g >= 1; g--) {
      final ghostAngle = _tempoAngle(t - g * 0.0045);
      final ghostTip = pivot +
          Offset(math.sin(ghostAngle), -math.cos(ghostAngle)) * length;
      _line(canvas, pivot, ghostTip, const Color(0xFFEDE9FE), w * 0.007,
          alpha: 0.10 + (3 - g) * 0.07);
    }
    final angle = _tempoAngle(t);
    final dir = Offset(math.sin(angle), -math.cos(angle));
    // Rod flex: the tip trails the swing velocity by a
    // fraction, bending perpendicular to the rod.
    final flex = math.sin(t * math.pi * 16) * w * 0.004;
    final tip = pivot +
        dir * length +
        Offset(math.cos(angle), math.sin(angle)) * flex;
    final tail = pivot - dir * h * 0.045;
    // Needle shadow cast on the plate, offset by the light.
    _line(canvas, pivot + Offset(w * 0.012, h * 0.008),
        tip + Offset(w * 0.012, h * 0.008), Colors.black, w * 0.009,
        alpha: 0.30);
    // Polished rod with a bright edge.
    _line(canvas, tail, tip, const Color(0xFF374151), w * 0.011);
    _line(canvas, tail, tip, const Color(0xFFF3F4F6), w * 0.005);
    // Sliding brass bob, set where 120 sits on the scale. It
    // lags the rod by a few milliseconds (follow-through),
    // so it is never perfectly rigid with the swing.
    final bobAngle = _tempoAngle(_lagged(t, 0.006));
    final bobDir = Offset(math.sin(bobAngle), -math.cos(bobAngle));
    final bobAt = pivot + bobDir * (length * 0.62);
    canvas.save();
    canvas.translate(bobAt.dx, bobAt.dy);
    canvas.rotate(angle);
    final bob = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w * 0.075, height: h * 0.052),
      Radius.circular(w * 0.014),
    );
    _softShadow(canvas, Offset(w * 0.008, h * 0.012), w * 0.085, h * 0.04,
        0.4);
    canvas.drawRRect(
      bob,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF8A6D2F),
            Color(0xFFF2D98C),
            Color(0xFFD9B45C),
            Color(0xFF6B5218),
          ],
          stops: const [0, 0.38, 0.70, 1],
        ).createShader(bob.outerRect),
    );
    canvas.drawRRect(
      bob,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF5C4514),
    );
    // Grip grooves and the setting screw.
    for (var i = -1; i <= 1; i++) {
      _line(canvas, Offset(i * w * 0.018, -h * 0.020),
          Offset(i * w * 0.018, h * 0.020), const Color(0xFF8A6D2F), 1.6,
          alpha: 0.7);
    }
    canvas.drawCircle(
      Offset(0, -h * 0.038),
      w * 0.011,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: const [Color(0xFFF2D98C), Color(0xFF8A6D2F)],
        ).createShader(
          Rect.fromCircle(center: Offset(0, -h * 0.038), radius: w * 0.011),
        ),
    );
    canvas.restore();
    // Glowing tip that flares on each beat.
    _glow(canvas, tip, w * (0.035 + pulse * 0.04),
        const Color(0xFFC4B5FD), 0.45 + pulse * 0.5);
    canvas.drawCircle(
      tip,
      w * 0.010,
      Paint()..color = const Color(0xFFEDE9FE),
    );
    // Counterweight below the pivot.
    canvas.drawCircle(
      tail,
      w * 0.016,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: const [Color(0xFFF2D98C), Color(0xFF8A6D2F)],
        ).createShader(Rect.fromCircle(center: tail, radius: w * 0.016)),
    );
    // Pivot housing.
    canvas.drawCircle(
      pivot,
      w * 0.030,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: const [Color(0xFF6B4423), Color(0xFF241305)],
        ).createShader(Rect.fromCircle(center: pivot, radius: w * 0.03)),
    );
    canvas.drawCircle(
      pivot,
      w * 0.016,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: const [Color(0xFFF2D98C), Color(0xFF8A6D2F)],
        ).createShader(Rect.fromCircle(center: pivot, radius: w * 0.016)),
    );
    canvas.drawCircle(
      pivot,
      w * 0.006,
      Paint()..color = const Color(0xFF374151),
    );
  }

  // ---- Tide: moonlit water and a sailboat ------------------------------
  //
  // The tide rises from 0.6 m to 2.4 m (0.05-0.45), holds at
  // high water (0.45-0.66), falls back (0.66-0.95) and rests.
  // The sea surface, the boat's heave and the gauge board all
  // follow the same level; waves travel and foam at their
  // crests throughout, and the lighthouse beam sweeps.

  /// Height of one wave layer at [x]: two summed sines travelling
  /// at different speeds, so crests never repeat mechanically.
  double _tideWaveY(
    double x,
    double baseY,
    int layer,
    Size size, [
    double? at,
  ]) {
    final w = size.width;
    final h = size.height;
    final time = at ?? t;
    final amp = h * (0.008 + layer * 0.004);
    final speed = 2.2 + layer * 0.7;
    return baseY +
        math.sin(x / w * math.pi * 2 * (1.4 + layer * 0.5) +
                time * math.pi * 2 * speed * 0.28 +
                layer * 1.7) *
            amp +
        math.sin(x / w * math.pi * 2 * (3.1 + layer) -
                time * math.pi * 2 * speed * 0.17 +
                layer * 3.1) *
            amp *
            0.45;
  }

  void _tide(Canvas canvas, Size size) {
    _bg(
      canvas,
      size,
      const [Color(0xFF0B2A4A), Color(0xFF071E38), Color(0xFF041426)],
      const Color(0xFF38BDF8),
      seed: 19,
      dustAlpha: 0.4,
      glowAt: const Offset(0.30, 0.30),
    );
    final w = size.width;
    final h = size.height;

    double levelAt(double time) {
      return _riseHoldFall(time, 0.05, 0.45, 0.66, 0.95);
    }

    final level = levelAt(t);
    // The surface gathers a fraction before the rise and
    // settles with a damped overshoot at high water; the
    // metre readout stays on the true level.
    final seaY = _lerp(h * 0.585, h * 0.525, level) -
        _pulseWindow(t, 0.0, 0.05) * h * 0.003 +
        _settle(t, 0.45, 0.18) * h * 0.004;
    final rising = t > 0.05 && t < 0.45;

    _tideSky(canvas, size);
    _tideLighthouse(canvas, size, seaY);
    // Far wave layers behind the boat.
    _tideWaveLayer(canvas, size, seaY, 0);
    _tideWaveLayer(canvas, size, seaY + h * 0.045, 1);
    _tideMoonReflection(canvas, size, seaY);
    _tideBoat(canvas, size, seaY);
    // Near wave layers in front of the hull.
    _tideWaveLayer(canvas, size, seaY + h * 0.115, 2);
    _tideWaveLayer(canvas, size, seaY + h * 0.185, 3);
    _tideSparkle(canvas, size, seaY);
    _header(canvas, size, 'Tide', const Color(0xFF7DD3FC));

    // Live value: metres rolling per digit, direction label.
    final step = _step(0.018);
    String reading(double time) {
      final tenths = ((0.6 + levelAt(time) * 1.8) * 10).round();
      return '${tenths ~/ 10}.${tenths % 10}';
    }

    final prevReading = reading(step.stepStart - 0.018);
    final currReading = reading(step.stepStart);
    _rolling(
      canvas,
      center: Offset(w * 0.5, h * 0.862),
      prev: prevReading,
      current: currReading,
      phase: step.phase,
      fontSize: w * 0.115,
      color: Colors.white,
      suffix: 'm',
      suffixColor: const Color(0xFF7DD3FC),
      direction: currReading.compareTo(prevReading) >= 0 ? 1 : -1,
    );
    final label = (t >= 0.45 && t < 0.66)
        ? 'High water'
        : rising
            ? 'Rising'
            : 'Falling';
    final bob = math.sin(t * math.pi * 2 * 2) * h * 0.004;
    final arrowY = h * 0.930 + bob;
    final arrowDir = label == 'Rising'
        ? -1.0
        : label == 'Falling'
            ? 1.0
            : 0.0;
    if (arrowDir != 0) {
      final ax = w * 0.5 - w * 0.115;
      _stroke(
        canvas,
        Path()
          ..moveTo(ax - w * 0.014, arrowY - arrowDir * h * 0.010)
          ..lineTo(ax, arrowY + arrowDir * h * 0.012)
          ..lineTo(ax + w * 0.014, arrowY - arrowDir * h * 0.010),
        const Color(0xFF7DD3FC),
        3.0,
      );
    }
    _text(
      canvas,
      label.toUpperCase(),
      Offset(w * 0.5, h * 0.932),
      size: w * 0.032,
      color: const Color(0xFF7DD3FC).withValues(alpha: 0.92),
      align: TextAlign.center,
      letterSpacing: 2.4,
    );
  }

  /// Night sky: stars, a cratered moon with a halo, drifting
  /// cloud wisps and distant birds.
  void _tideSky(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < 46; i++) {
      final x = _rand(i, 801) * w;
      final y = _rand(i, 802) * h * 0.46;
      final twinkle =
          0.35 + 0.65 * _clamp01(math.sin(t * math.pi * 4 + i * 2.6));
      canvas.drawCircle(
        Offset(x, y),
        i % 11 == 0 ? 1.9 : 1.0,
        Paint()..color = Colors.white.withValues(alpha: 0.6 * twinkle),
      );
    }
    // The moon: lit disc, maria, craters with rim light, halo.
    final moon = Offset(w * 0.205, h * 0.245);
    final moonR = w * 0.082;
    _glow(canvas, moon, moonR * 2.6, const Color(0xFFFDE68A), 0.42);
    canvas.drawCircle(
      moon,
      moonR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.38, -0.42),
          radius: 1.25,
          colors: const [
            Color(0xFFFFFBEB),
            Color(0xFFF5E6C4),
            Color(0xFFD9C69A),
            Color(0xFFA68F6C),
          ],
          stops: const [0, 0.45, 0.82, 1],
        ).createShader(Rect.fromCircle(center: moon, radius: moonR)),
    );
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: moon, radius: moonR)),
    );
    // Maria: broad soft dark plains.
    const maria = <(double, double, double)>[
      (-0.25, -0.30, 0.42),
      (0.30, -0.12, 0.34),
      (-0.05, 0.32, 0.38),
      (0.42, 0.38, 0.24),
    ];
    for (final mare in maria) {
      final c = moon + Offset(moonR * mare.$1, moonR * mare.$2);
      final r = moonR * mare.$3;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFB8A888).withValues(alpha: 0.55),
              const Color(0xFFB8A888).withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
    // Craters: shadowed bowl, bright rim on the lit side.
    const craters = <(double, double, double)>[
      (-0.42, 0.08, 0.16),
      (0.12, -0.48, 0.12),
      (0.48, 0.10, 0.19),
      (-0.18, 0.52, 0.11),
      (0.30, 0.58, 0.09),
      (-0.58, -0.38, 0.10),
      (0.62, -0.42, 0.08),
    ];
    for (final crater in craters) {
      final c = moon + Offset(moonR * crater.$1, moonR * crater.$2);
      final r = moonR * crater.$3;
      canvas.drawCircle(
        c,
        r,
        Paint()..color = const Color(0xFFC4B08A).withValues(alpha: 0.85),
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        math.pi * 0.85,
        math.pi * 1.05,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = Colors.white.withValues(alpha: 0.75),
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.96),
        math.pi * -0.15,
        math.pi * 1.0,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFF8A7A5F).withValues(alpha: 0.7),
      );
    }
    // Terminator softening on the lower right limb.
    final dark = moon + Offset(moonR * 0.66, moonR * 0.72);
    canvas.drawCircle(
      dark,
      moonR * 1.05,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF5C4A2E).withValues(alpha: 0.34),
            const Color(0xFF5C4A2E).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: dark, radius: moonR * 1.05)),
    );
    canvas.restore();
    canvas.drawCircle(
      moon,
      moonR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.4),
    );
    // Cloud wisps drifting across the moon and sky.
    for (var i = 0; i < 3; i++) {
      final cx = w * ((0.18 + i * 0.34 + t * 0.030) % 1.25 - 0.12);
      final cy = h * (0.20 + i * 0.085);
      for (var puff = 0; puff < 4; puff++) {
        final px = cx + (puff - 1.5) * w * 0.055;
        final pr = w * (0.045 + _rand(i * 4 + puff, 811) * 0.03);
        canvas.drawCircle(
          Offset(px, cy + _rand(puff, 812) * h * 0.012),
          pr,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFB8D4EA).withValues(alpha: 0.16),
                const Color(0xFFB8D4EA).withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(
                center: Offset(px, cy),
                radius: pr,
              ),
            ),
        );
      }
    }
    // Distant birds, wings beating slowly.
    for (var i = 0; i < 3; i++) {
      final bx = w * (0.58 + i * 0.09) + math.sin(t * math.pi * 2 + i) * 4;
      final by = h * (0.24 + i * 0.035) +
          math.sin(t * math.pi * 2 * 2 + i * 1.4) * 3;
      final flap = math.sin(t * math.pi * 2 * 3 + i * 1.9) * h * 0.010;
      _stroke(
        canvas,
        Path()
          ..moveTo(bx - w * 0.026, by - flap)
          ..quadraticBezierTo(bx - w * 0.010, by + h * 0.008, bx, by)
          ..quadraticBezierTo(bx + w * 0.010, by + h * 0.008,
              bx + w * 0.026, by - flap),
        const Color(0xFF0B2A4A),
        2.4,
        alpha: 0.85,
      );
    }
  }

  /// Lighthouse on rocks at the right: striped tapered tower,
  /// gallery and lamp room, a beam sweeping across the water,
  /// foam at the rocks and a tide gauge board.
  void _tideLighthouse(Canvas canvas, Size size, double seaY) {
    final w = size.width;
    final h = size.height;
    final baseX = w * 0.865;
    final rockY = seaY + h * 0.10;
    // Sweeping beam first, behind the tower.
    final lamp = Offset(baseX, h * 0.255);
    final sweep = math.sin(t * math.pi * 2 * 0.5) * 0.32;
    final beamAngle = math.pi + sweep;
    final beamLen = w * 0.95;
    final beamEnd = lamp +
        Offset(math.cos(beamAngle), math.sin(beamAngle) * 0.38) * beamLen;
    final beam = Path()
      ..moveTo(lamp.dx, lamp.dy - h * 0.016)
      ..lineTo(beamEnd.dx, beamEnd.dy - h * 0.085)
      ..lineTo(beamEnd.dx, beamEnd.dy + h * 0.085)
      ..lineTo(lamp.dx, lamp.dy + h * 0.016)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [
            const Color(0xFFFDE68A).withValues(alpha: 0.34),
            const Color(0xFFFDE68A).withValues(alpha: 0.10),
            const Color(0xFFFDE68A).withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(beam.getBounds()),
    );
    // A fainter counter-beam to the right.
    final counter = Path()
      ..moveTo(lamp.dx, lamp.dy - h * 0.012)
      ..lineTo(w * 1.02, lamp.dy - h * 0.05 - sweep * h * 0.05)
      ..lineTo(w * 1.02, lamp.dy + h * 0.05 - sweep * h * 0.05)
      ..lineTo(lamp.dx, lamp.dy + h * 0.012)
      ..close();
    canvas.drawPath(
      counter,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            const Color(0xFFFDE68A).withValues(alpha: 0.20),
            const Color(0xFFFDE68A).withValues(alpha: 0),
          ],
        ).createShader(counter.getBounds()),
    );
    // Rocks: faceted dark shapes with wet highlights.
    final rocks = Path()
      ..moveTo(baseX - w * 0.115, rockY + h * 0.05)
      ..lineTo(baseX - w * 0.085, rockY - h * 0.035)
      ..lineTo(baseX - w * 0.030, rockY - h * 0.055)
      ..lineTo(baseX + w * 0.045, rockY - h * 0.040)
      ..lineTo(baseX + w * 0.105, rockY + h * 0.015)
      ..lineTo(baseX + w * 0.125, rockY + h * 0.06)
      ..close();
    canvas.drawPath(
      rocks,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [
            Color(0xFF3D4A57),
            Color(0xFF1E293B),
            Color(0xFF0B1526),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rocks.getBounds()),
    );
    _stroke(
      canvas,
      Path()
        ..moveTo(baseX - w * 0.085, rockY - h * 0.035)
        ..lineTo(baseX - w * 0.030, rockY - h * 0.055)
        ..lineTo(baseX + w * 0.045, rockY - h * 0.040),
      const Color(0xFF94A3B8),
      2.0,
      alpha: 0.6,
    );
    for (var i = 0; i < 7; i++) {
      final fx = baseX - w * 0.09 + _rand(i, 821) * w * 0.19;
      final fy = rockY - h * 0.02 + _rand(i, 822) * h * 0.06;
      _line(canvas, Offset(fx, fy),
          Offset(fx + w * 0.03, fy + h * 0.018), const Color(0xFF64748B),
          1.4, alpha: 0.5);
    }
    // Foam lapping the rocks, pulsing with the swell.
    for (var i = 0; i < 10; i++) {
      final fx = baseX - w * 0.12 + i * w * 0.026;
      final fy = rockY + h * 0.045 +
          math.sin(t * math.pi * 2 * 2 + i * 1.3) * h * 0.006;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(fx, fy),
          width: w * 0.045,
          height: h * 0.013,
        ),
        Paint()
          ..color = Colors.white
              .withValues(alpha: 0.28 + 0.2 * math.sin(t * math.pi * 4 + i)),
      );
    }
    // Tower: tapered, red and white bands, shaded cylinder.
    final towerTop = h * 0.295;
    final towerBottom = rockY - h * 0.035;
    final topHalf = w * 0.034;
    final botHalf = w * 0.052;
    final tower = Path()
      ..moveTo(baseX - topHalf, towerTop)
      ..lineTo(baseX + topHalf, towerTop)
      ..lineTo(baseX + botHalf, towerBottom)
      ..lineTo(baseX - botHalf, towerBottom)
      ..close();
    canvas.save();
    canvas.clipPath(tower);
    const bands = 5;
    for (var b = 0; b < bands; b++) {
      final y0 = _lerp(towerTop, towerBottom, b / bands);
      final y1 = _lerp(towerTop, towerBottom, (b + 1) / bands);
      canvas.drawRect(
        Rect.fromLTRB(baseX - botHalf, y0, baseX + botHalf, y1),
        Paint()
          ..color =
              b.isEven ? const Color(0xFFF1F5F9) : const Color(0xFFDC2626),
      );
    }
    // Cylindrical shading over the bands.
    canvas.drawRect(
      Rect.fromLTRB(baseX - botHalf, towerTop, baseX + botHalf, towerBottom),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.black.withValues(alpha: 0.42),
            Colors.white.withValues(alpha: 0.22),
            Colors.black.withValues(alpha: 0.05),
            Colors.black.withValues(alpha: 0.48),
          ],
          stops: const [0, 0.34, 0.62, 1],
        ).createShader(
          Rect.fromLTRB(baseX - botHalf, towerTop, baseX + botHalf,
              towerBottom),
        ),
    );
    // Small windows up the tower, one lit.
    for (var i = 0; i < 3; i++) {
      final wy = _lerp(towerTop, towerBottom, 0.24 + i * 0.30);
      final win = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(baseX, wy),
          width: w * 0.020,
          height: h * 0.028,
        ),
        Radius.circular(w * 0.008),
      );
      canvas.drawRRect(
        win,
        Paint()
          ..color = i == 1
              ? const Color(0xFFFCD34D)
              : const Color(0xFF1E293B),
      );
      canvas.drawRRect(
        win,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFF334155),
      );
    }
    canvas.restore();
    // Door at the base.
    final door = RRect.fromRectAndCorners(
      Rect.fromCenter(
        center: Offset(baseX, towerBottom - h * 0.030),
        width: w * 0.032,
        height: h * 0.062,
      ),
      topLeft: Radius.circular(w * 0.016),
      topRight: Radius.circular(w * 0.016),
    );
    canvas.drawRRect(door, Paint()..color = const Color(0xFF1E293B));
    // Gallery deck with railing posts.
    canvas.drawRect(
      Rect.fromLTWH(baseX - w * 0.052, towerTop - h * 0.014, w * 0.104,
          h * 0.014),
      Paint()..color = const Color(0xFF334155),
    );
    for (var i = 0; i < 7; i++) {
      final x = baseX - w * 0.048 + i * w * 0.016;
      _line(canvas, Offset(x, towerTop - h * 0.014),
          Offset(x, towerTop - h * 0.038), const Color(0xFF94A3B8), 1.6);
    }
    _line(canvas, Offset(baseX - w * 0.052, towerTop - h * 0.038),
        Offset(baseX + w * 0.052, towerTop - h * 0.038),
        const Color(0xFF94A3B8), 1.8);
    // Lamp room: glass panes, bright lamp, domed roof.
    final lampRoom = Rect.fromLTWH(
      baseX - w * 0.034,
      h * 0.232,
      w * 0.068,
      h * 0.052,
    );
    _glow(canvas, lamp, w * 0.11, const Color(0xFFFDE68A), 0.85);
    canvas.drawRect(
      lampRoom,
      Paint()
        ..shader = RadialGradient(
          colors: const [Color(0xFFFFF7D6), Color(0xFFF59E0B)],
        ).createShader(lampRoom),
    );
    for (var i = 0; i <= 3; i++) {
      final x = lampRoom.left + lampRoom.width * i / 3;
      _line(canvas, Offset(x, lampRoom.top), Offset(x, lampRoom.bottom),
          const Color(0xFF1E293B), 2.2);
    }
    canvas.drawRect(
      Rect.fromLTWH(lampRoom.left - w * 0.006, lampRoom.top - h * 0.008,
          lampRoom.width + w * 0.012, h * 0.010),
      Paint()..color = const Color(0xFF1E293B),
    );
    final dome = Path()
      ..moveTo(baseX - w * 0.042, h * 0.226)
      ..quadraticBezierTo(baseX, h * 0.172, baseX + w * 0.042, h * 0.226)
      ..close();
    canvas.drawPath(
      dome,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFF7F1D1D),
            Color(0xFFDC2626),
            Color(0xFF450A0A),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(dome.getBounds()),
    );
    _line(canvas, Offset(baseX, h * 0.190), Offset(baseX, h * 0.162),
        const Color(0xFF94A3B8), 2.2);
    canvas.drawCircle(
      Offset(baseX, h * 0.158),
      w * 0.007,
      Paint()..color = const Color(0xFFFCD34D),
    );
    // Tide gauge board on the rocks: marked post, waterline
    // follows the sea.
    final gaugeX = baseX - w * 0.105;
    final gaugeTop = seaY - h * 0.085;
    final gaugeBottom = seaY + h * 0.115;
    canvas.drawRect(
      Rect.fromLTRB(gaugeX - w * 0.016, gaugeTop, gaugeX + w * 0.016,
          gaugeBottom),
      Paint()..color = const Color(0xFFF1F5F9),
    );
    for (var i = 0; i < 8; i++) {
      final y = _lerp(gaugeTop + h * 0.012, gaugeBottom - h * 0.012, i / 7);
      final submerged = y > seaY + h * 0.02;
      canvas.drawRect(
        Rect.fromLTRB(gaugeX - w * 0.016, y, gaugeX + w * 0.016,
            y + h * 0.012),
        Paint()
          ..color = (i.isEven
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF1E293B))
              .withValues(alpha: submerged ? 0.45 : 0.95),
      );
    }
    canvas.drawRect(
      Rect.fromLTRB(gaugeX - w * 0.016, gaugeTop, gaugeX + w * 0.016,
          gaugeBottom),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF334155),
    );
  }

  /// One depth of sea: a filled wave body with a gradient, a
  /// foam crest line and whitecap flecks where the wave peaks.
  void _tideWaveLayer(Canvas canvas, Size size, double baseY, int layer) {
    final w = size.width;
    final h = size.height;
    final path = Path()..moveTo(-4, size.height);
    for (var x = -4.0; x <= w + 4; x += w / 36) {
      path.lineTo(x, _tideWaveY(x, baseY, layer, size));
    }
    path
      ..lineTo(w + 4, size.height)
      ..close();
    const layerColors = <(int, int)>[
      (0xFF155E8A, 0xFF0B3D5C),
      (0xFF11729E, 0xFF0A4A6E),
      (0xFF0E84B5, 0xFF075985),
      (0xFF0A6E9E, 0xFF04354F),
    ];
    final colors = layerColors[layer];
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(colors.$1).withValues(alpha: 0.92),
            Color(colors.$2),
          ],
        ).createShader(
          Rect.fromLTWH(0, baseY - h * 0.03, w, h * 0.30),
        ),
    );
    // Foam crest: a broken bright line riding the surface,
    // thicker and brighter on the near layers.
    final foam = Path();
    var started = false;
    for (var x = 0.0; x <= w; x += w / 48) {
      final y = _tideWaveY(x, baseY, layer, size);
      final crest = math.sin(x / w * math.pi * 2 * (1.4 + layer * 0.5) +
          t * math.pi * 2 * (2.2 + layer * 0.7) * 0.28 +
          layer * 1.7);
      if (crest > 0.25) {
        if (!started) {
          foam.moveTo(x, y);
          started = true;
        } else {
          foam.lineTo(x, y);
        }
      } else {
        started = false;
      }
    }
    _stroke(
      canvas,
      foam,
      Colors.white,
      1.4 + layer * 0.7,
      alpha: 0.30 + layer * 0.13,
    );
    // Whitecap flecks scattered just below the crest.
    for (var i = 0; i < 16; i++) {
      final x = (_rand(i, 831 + layer) + t * 0.012 * (layer + 1)) % 1.0 * w;
      final y = _tideWaveY(x, baseY, layer, size) +
          h * (0.012 + _rand(i, 841 + layer) * 0.03);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y),
          width: w * (0.018 + _rand(i, 851 + layer) * 0.03),
          height: h * 0.006,
        ),
        Paint()
          ..color = Colors.white
              .withValues(alpha: 0.10 + layer * 0.05),
      );
    }
  }

  /// The moon's reflection: a shimmering column of broken
  /// dashes under the moon, widening toward the viewer.
  void _tideMoonReflection(Canvas canvas, Size size, double seaY) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.205;
    for (var i = 0; i < 26; i++) {
      final f = i / 25;
      final y = seaY + h * 0.015 + f * h * 0.24;
      final spread = w * (0.02 + f * 0.10);
      final shimmer = math.sin(t * math.pi * 2 * 3 + i * 1.7) * spread * 0.35;
      final dashW = w * (0.016 + f * 0.045) *
          (0.6 + 0.4 * math.sin(t * math.pi * 2 * 2.2 + i * 2.3).abs());
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx + shimmer, y),
            width: dashW,
            height: h * 0.006,
          ),
          Radius.circular(h * 0.003),
        ),
        Paint()
          ..color = const Color(0xFFFDE68A)
              .withValues(alpha: (0.5 - f * 0.32) * 0.8),
      );
    }
  }

  /// Sparkle where the lighthouse beam and moonlight catch the
  /// near water.
  void _tideSparkle(Canvas canvas, Size size, double seaY) {
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < 30; i++) {
      final x = _rand(i, 861) * w;
      final y = seaY + h * 0.05 + _rand(i, 862) * h * 0.24;
      final twinkle =
          _clamp01(math.sin(t * math.pi * 2 * 3.4 + i * 2.8));
      if (twinkle < 0.55) continue;
      final r = w * 0.006 * twinkle;
      _line(canvas, Offset(x - r, y), Offset(x + r, y), Colors.white, 1.4,
          alpha: 0.5 * twinkle);
      _line(canvas, Offset(x, y - r * 0.7), Offset(x, y + r * 0.7),
          Colors.white, 1.2, alpha: 0.4 * twinkle);
    }
  }

  /// The sailboat: planked hull with a painted waterline,
  /// billowing seamed sails, full rigging, a fluttering flag,
  /// a stern lantern, bow spray, wake foam and a wavering
  /// reflection. It pitches and heaves on the same swell that
  /// shapes the waves.
  void _tideBoat(Canvas canvas, Size size, double seaY) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.40;
    // Heave and pitch sampled from the wave the boat sits
    // on, lagged behind it: a hull has inertia, so it answers
    // the swell a fraction late and keeps rolling briefly
    // after the crest has passed.
    final waveHere =
        _tideWaveY(cx, seaY + h * 0.075, 1, size, _lagged(t, 0.018));
    final waveAhead = _tideWaveY(
      cx + w * 0.14,
      seaY + h * 0.075,
      1,
      size,
      _lagged(t, 0.030),
    );
    final waveAstern = _tideWaveY(
      cx - w * 0.14,
      seaY + h * 0.075,
      1,
      size,
      _lagged(t, 0.030),
    );
    final hullY = waveHere + h * 0.018;
    final pitch = math.atan2(waveAhead - waveAstern, w * 0.28) * 0.85 +
        math.sin(t * math.pi * 2 * 1.3 - 0.7) * 0.008;
    final hullW = w * 0.34;
    final hullH = h * 0.085;

    // Reflection: a faint wavering silhouette of hull and
    // sails in the water below the boat.
    final wobble =
        math.sin(_lagged(t, 0.025) * math.pi * 2 * 2.4) * w * 0.006;
    final reflY = hullY + hullH * 0.62;
    final reflHull = Path()
      ..moveTo(cx - hullW * 0.46 + wobble, reflY)
      ..quadraticBezierTo(
        cx + wobble,
        reflY + hullH * 0.55,
        cx + hullW * 0.48 + wobble,
        reflY - hullH * 0.06,
      )
      ..quadraticBezierTo(
        cx,
        reflY + hullH * 0.18,
        cx - hullW * 0.46 + wobble,
        reflY,
      )
      ..close();
    canvas.drawPath(
      reflHull,
      Paint()..color = const Color(0xFF8A5426).withValues(alpha: 0.20),
    );
    final reflMain = Path()
      ..moveTo(cx + hullW * 0.06 + wobble, reflY)
      ..lineTo(cx - hullW * 0.38 + wobble, reflY + h * 0.055)
      ..quadraticBezierTo(
        cx - hullW * 0.10 + wobble,
        reflY + h * 0.10,
        cx + hullW * 0.06 + wobble,
        reflY + h * 0.13,
      )
      ..close();
    canvas.drawPath(
      reflMain,
      Paint()..color = const Color(0xFFF7F0DC).withValues(alpha: 0.13),
    );
    final reflJib = Path()
      ..moveTo(cx + hullW * 0.07 + wobble, reflY)
      ..lineTo(cx + hullW * 0.52 + wobble, reflY + h * 0.045)
      ..quadraticBezierTo(
        cx + hullW * 0.28 + wobble,
        reflY + h * 0.09,
        cx + hullW * 0.07 + wobble,
        reflY + h * 0.11,
      )
      ..close();
    canvas.drawPath(
      reflJib,
      Paint()..color = const Color(0xFFF7F0DC).withValues(alpha: 0.10),
    );
    // Wake foam trailing astern and bow spray.
    for (var i = 0; i < 12; i++) {
      final f = i / 11;
      final wx = cx - hullW * (0.42 + f * 0.55);
      final wy = hullY + hullH * 0.42 + math.sin(f * 5 + t * 6) * h * 0.006;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(wx, wy),
          width: w * (0.05 - f * 0.028),
          height: h * 0.011,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.38 - f * 0.26),
      );
    }
    final spray = _clamp01((pitch.abs()) * 6);
    if (spray > 0.1) {
      for (var i = 0; i < 8; i++) {
        final phase = (t * 3.2 + _rand(i, 871)) % 1.0;
        final sx = cx + hullW * 0.46 + phase * w * 0.045;
        final sy = hullY + hullH * 0.30 -
            math.sin(phase * math.pi) * h * 0.035 * spray;
        canvas.drawCircle(
          Offset(sx, sy),
          w * 0.004 * (1 - phase * 0.5),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.8 * spray),
        );
      }
    }
    _tideBoatBody(canvas, size, cx, hullY, hullW, hullH, pitch);
  }

  /// Hull, sails and rigging drawn around ([cx], [hullY]),
  /// pitching as one rigid boat.
  void _tideBoatBody(
    Canvas canvas,
    Size size,
    double cx,
    double hullY,
    double hullW,
    double hullH,
    double pitch,
  ) {
    final w = size.width;
    final h = size.height;
    canvas.save();
    canvas.translate(cx, hullY);
    canvas.rotate(pitch);
    canvas.translate(-cx, -hullY);
    final bow = Offset(cx + hullW * 0.50, hullY - hullH * 0.42);
    final stern = Offset(cx - hullW * 0.48, hullY - hullH * 0.30);
    final keel = Offset(cx + hullW * 0.02, hullY + hullH * 0.62);
    // Hull shape: raked bow, curved sheer, rounded bilge.
    final hull = Path()
      ..moveTo(stern.dx, stern.dy)
      ..quadraticBezierTo(
        cx,
        hullY - hullH * 0.52,
        bow.dx,
        bow.dy,
      )
      ..cubicTo(
        cx + hullW * 0.40,
        hullY + hullH * 0.30,
        cx + hullW * 0.22,
        keel.dy,
        keel.dx,
        keel.dy,
      )
      ..cubicTo(
        cx - hullW * 0.30,
        keel.dy,
        cx - hullW * 0.46,
        hullY + hullH * 0.28,
        stern.dx,
        stern.dy,
      )
      ..close();
    canvas.drawPath(
      hull,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            Color(0xFF8A5426),
            Color(0xFF6B3E18),
            Color(0xFF40240C),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(hull.getBounds()),
    );
    canvas.save();
    canvas.clipPath(hull);
    // Hull planks following the sheer.
    for (var i = 0; i < 5; i++) {
      final f = i / 4;
      _stroke(
        canvas,
        Path()
          ..moveTo(stern.dx, stern.dy + hullH * (0.18 + f * 0.75))
          ..quadraticBezierTo(
            cx,
            hullY - hullH * 0.30 + hullH * (0.18 + f * 0.85),
            bow.dx - hullW * 0.04 * f,
            bow.dy + hullH * (0.22 + f * 0.72),
          ),
        const Color(0xFF2E1A08),
        1.6,
        alpha: 0.55,
      );
      _stroke(
        canvas,
        Path()
          ..moveTo(stern.dx, stern.dy + hullH * (0.24 + f * 0.75))
          ..quadraticBezierTo(
            cx,
            hullY - hullH * 0.24 + hullH * (0.18 + f * 0.85),
            bow.dx - hullW * 0.04 * f,
            bow.dy + hullH * (0.28 + f * 0.72),
          ),
        const Color(0xFFC89B62),
        1.1,
        alpha: 0.35,
      );
    }
    // Painted waterline band and boot-top stripe.
    canvas.drawRect(
      Rect.fromLTRB(
        stern.dx,
        hullY + hullH * 0.30,
        bow.dx,
        hullY + hullH * 0.46,
      ),
      Paint()..color = const Color(0xFF0F766E).withValues(alpha: 0.92),
    );
    canvas.drawRect(
      Rect.fromLTRB(
        stern.dx,
        hullY + hullH * 0.24,
        bow.dx,
        hullY + hullH * 0.30,
      ),
      Paint()..color = const Color(0xFFF1F5F9).withValues(alpha: 0.9),
    );
    // Portholes with brass rims.
    for (var i = 0; i < 3; i++) {
      final px = cx - hullW * 0.26 + i * hullW * 0.24;
      final py = hullY - hullH * 0.02;
      canvas.drawCircle(
        Offset(px, py),
        w * 0.013,
        Paint()..color = const Color(0xFFD9B45C),
      );
      canvas.drawCircle(
        Offset(px, py),
        w * 0.009,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: const [Color(0xFFFDE9C8), Color(0xFF92400E)],
          ).createShader(
            Rect.fromCircle(center: Offset(px, py), radius: w * 0.009),
          ),
      );
    }
    canvas.restore();
    // Gunwale cap rail.
    _stroke(
      canvas,
      Path()
        ..moveTo(stern.dx, stern.dy)
        ..quadraticBezierTo(cx, hullY - hullH * 0.52, bow.dx, bow.dy),
      const Color(0xFF3E2410),
      w * 0.012,
    );
    _stroke(
      canvas,
      Path()
        ..moveTo(stern.dx, stern.dy - 2)
        ..quadraticBezierTo(cx, hullY - hullH * 0.52 - 2, bow.dx, bow.dy - 2),
      const Color(0xFFC89B62),
      1.8,
      alpha: 0.8,
    );
    // Deck and cabin trunk.
    final deckY = hullY - hullH * 0.34;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx - hullW * 0.08, deckY - h * 0.012),
          width: hullW * 0.42,
          height: h * 0.030,
        ),
        Radius.circular(w * 0.012),
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFFB07B3F), Color(0xFF6B4423)],
        ).createShader(
          Rect.fromCenter(
            center: Offset(cx - hullW * 0.08, deckY - h * 0.012),
            width: hullW * 0.42,
            height: h * 0.03,
          ),
        ),
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          cx - hullW * 0.24 + i * hullW * 0.13,
          deckY - h * 0.020,
          hullW * 0.075,
          h * 0.016,
        ),
        Paint()..color = const Color(0xFFFCD34D).withValues(alpha: 0.92),
      );
    }
    // Mast, boom and bowsprit.
    final mastX = cx + hullW * 0.06;
    final mastTop = Offset(mastX, hullY - h * 0.335);
    final mastBase = Offset(mastX, deckY);
    final boomEnd = Offset(cx - hullW * 0.40, hullY - h * 0.105);
    _line(canvas, mastBase, mastTop, const Color(0xFF5C3617), w * 0.013);
    _line(canvas, mastBase + Offset(-w * 0.003, 0),
        mastTop + Offset(-w * 0.003, 0), const Color(0xFFB07B3F), 2.0,
        alpha: 0.8);
    _line(canvas, Offset(mastX, hullY - h * 0.095), boomEnd,
        const Color(0xFF5C3617), w * 0.010);
    final spritEnd = Offset(bow.dx + hullW * 0.16, bow.dy - h * 0.028);
    _line(canvas, bow, spritEnd, const Color(0xFF5C3617), w * 0.009);
    // Mainsail: billowing triangle with horizontal seams and a
    // soft shadow toward the leech.
    final belly = math.sin(t * math.pi * 2 * 1.3) * w * 0.006;
    final main = Path()
      ..moveTo(mastTop.dx, mastTop.dy + h * 0.012)
      ..quadraticBezierTo(
        cx - hullW * 0.16 + belly,
        hullY - h * 0.24,
        boomEnd.dx,
        boomEnd.dy,
      )
      ..lineTo(mastX, hullY - h * 0.095)
      ..close();
    canvas.drawPath(
      main,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFFF7F0DC),
            Color(0xFFEDE0C4),
            Color(0xFFC9B48C),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(main.getBounds()),
    );
    canvas.save();
    canvas.clipPath(main);
    for (var i = 1; i <= 5; i++) {
      final f = i / 6;
      final y = _lerp(mastTop.dy, boomEnd.dy, f);
      _stroke(
        canvas,
        Path()
          ..moveTo(mastX, y)
          ..quadraticBezierTo(
            cx - hullW * 0.18 + belly,
            y + h * 0.012,
            boomEnd.dx + hullW * 0.05 * (1 - f),
            y + h * 0.004,
          ),
        const Color(0xFFB8A888),
        1.2,
        alpha: 0.65,
      );
    }
    // Sail insignia: a teal wave roundel.
    canvas.drawCircle(
      Offset(cx - hullW * 0.10, hullY - h * 0.205),
      w * 0.026,
      Paint()..color = const Color(0xFF0F766E).withValues(alpha: 0.88),
    );
    _stroke(
      canvas,
      Path()
        ..moveTo(cx - hullW * 0.10 - w * 0.016, hullY - h * 0.205)
        ..quadraticBezierTo(
          cx - hullW * 0.10 - w * 0.006,
          hullY - h * 0.218,
          cx - hullW * 0.10 + w * 0.004,
          hullY - h * 0.205,
        )
        ..quadraticBezierTo(
          cx - hullW * 0.10 + w * 0.012,
          hullY - h * 0.194,
          cx - hullW * 0.10 + w * 0.018,
          hullY - h * 0.205,
        ),
      Colors.white,
      2.2,
      alpha: 0.9,
    );
    canvas.restore();
    _stroke(canvas, main, const Color(0xFF8A7A5F), 1.6, alpha: 0.7);
    // Jib: smaller triangle forward of the mast.
    final jib = Path()
      ..moveTo(mastTop.dx, mastTop.dy + h * 0.030)
      ..quadraticBezierTo(
        cx + hullW * 0.30 + belly * 0.6,
        hullY - h * 0.17,
        spritEnd.dx - hullW * 0.03,
        spritEnd.dy + h * 0.006,
      )
      ..lineTo(mastX + w * 0.006, deckY - h * 0.004)
      ..close();
    canvas.drawPath(
      jib,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xFFEDE0C4),
            Color(0xFFF7F0DC),
            Color(0xFFD9C69A),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(jib.getBounds()),
    );
    canvas.save();
    canvas.clipPath(jib);
    for (var i = 1; i <= 4; i++) {
      final f = i / 5;
      final y = _lerp(mastTop.dy + h * 0.03, deckY, f);
      _line(canvas, Offset(mastX, y),
          Offset(cx + hullW * 0.42, y + h * 0.01),
          const Color(0xFFB8A888), 1.1, alpha: 0.6);
    }
    canvas.restore();
    _stroke(canvas, jib, const Color(0xFF8A7A5F), 1.6, alpha: 0.7);
    // Rigging: forestay, backstay, shrouds and sheets.
    final rig = const Color(0xFF0B1526);
    _line(canvas, mastTop, spritEnd, rig, 1.5, alpha: 0.85);
    _line(canvas, mastTop, stern + Offset(w * 0.01, -h * 0.01), rig, 1.5,
        alpha: 0.85);
    _line(canvas, mastTop + Offset(0, h * 0.05),
        Offset(cx + hullW * 0.30, deckY), rig, 1.3, alpha: 0.7);
    _line(canvas, mastTop + Offset(0, h * 0.05),
        Offset(cx - hullW * 0.20, deckY), rig, 1.3, alpha: 0.7);
    _line(canvas, boomEnd, stern + Offset(w * 0.02, -h * 0.02), rig, 1.3,
        alpha: 0.75);
    // Masthead flag fluttering in the wind.
    final flutter = math.sin(t * math.pi * 2 * 5) * h * 0.008;
    final flag = Path()
      ..moveTo(mastTop.dx, mastTop.dy)
      ..quadraticBezierTo(
        mastTop.dx + w * 0.035,
        mastTop.dy - h * 0.010 + flutter,
        mastTop.dx + w * 0.068,
        mastTop.dy + h * 0.002 + flutter * 1.6,
      )
      ..quadraticBezierTo(
        mastTop.dx + w * 0.035,
        mastTop.dy + h * 0.014 + flutter,
        mastTop.dx,
        mastTop.dy + h * 0.020,
      )
      ..close();
    canvas.drawPath(
      flag,
      Paint()
        ..shader = LinearGradient(
          colors: const [Color(0xFF14B8A6), Color(0xFF0F766E)],
        ).createShader(flag.getBounds()),
    );
    // Stern lantern with a warm glow.
    final lantern = Offset(stern.dx + w * 0.012, stern.dy - h * 0.035);
    _line(canvas, stern, lantern, const Color(0xFF374151), 2.2);
    _glow(canvas, lantern, w * 0.055, const Color(0xFFFBBF24), 0.75);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: lantern,
          width: w * 0.022,
          height: h * 0.030,
        ),
        Radius.circular(w * 0.006),
      ),
      Paint()..color = const Color(0xFFFCD34D),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: lantern,
          width: w * 0.022,
          height: h * 0.030,
        ),
        Radius.circular(w * 0.006),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF374151),
    );
    // Helmsman silhouette at the stern.
    final helm = Offset(cx - hullW * 0.34, deckY - h * 0.010);
    canvas.drawCircle(
      helm + Offset(0, -h * 0.052),
      w * 0.016,
      Paint()..color = const Color(0xFF14100C),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: helm + Offset(0, -h * 0.018),
          width: w * 0.040,
          height: h * 0.055,
        ),
        Radius.circular(w * 0.014),
      ),
      Paint()..color = const Color(0xFF7C2D12),
    );
    _stroke(
      canvas,
      Path()
        ..moveTo(helm.dx + w * 0.014, helm.dy - h * 0.030)
        ..quadraticBezierTo(
          helm.dx + w * 0.045,
          helm.dy - h * 0.012,
          helm.dx + w * 0.062,
          helm.dy + h * 0.004,
        ),
      const Color(0xFF7C2D12),
      w * 0.011,
    );
    // Cap brim.
    canvas.drawOval(
      Rect.fromCenter(
        center: helm + Offset(w * 0.006, -h * 0.062),
        width: w * 0.042,
        height: h * 0.012,
      ),
      Paint()..color = const Color(0xFF0F766E),
    );
    canvas.restore();
  }
}
