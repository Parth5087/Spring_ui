import 'dart:math' as math;

import 'package:flutter/material.dart';

/// E-commerce micro-animations, drawn entirely with [CustomPainter].
///
/// Premium realistic style: minimalist light-gray `#F4F4F2` ground
/// (painted by the host), black bold type and orange accent `#F97316`,
/// rendered with layered depth shadows, multi-stop gradients, gloss
/// highlights, rim light, richer materials (cardboard, glass, metal,
/// fabric), sparkle / confetti particles and physics timing —
/// damped-spring pops, parabolic arcs and squash-and-stretch landings.
///
/// Canvas is roughly 340 x 168. The bottom ~34 px are reserved for a
/// status pill drawn by the host, so every scene lives in the top
/// ~130 px. No header is drawn here; the host owns it.
///
/// Scenes:
///  0 addToCart        1 saveWishlist     2 secureCheckout
///  3 trackOrder       4 outForDelivery   5 packageDelivered
///  6 discountTag      7 priceDrop        8 clipCoupon
///  9 paymentSuccess  10 easyReturns
class MicroEcommercePainter extends CustomPainter {
  MicroEcommercePainter(this.scene, this.t,
      {this.accent, this.dark = false, this.lite = false});

  final int scene;
  final double t;

  /// Optional scene-accent override (host `color:`); null keeps the
  /// signature commerce orange.
  final Color? accent;

  /// Dark-theme stage: the host dims the pearl stage, so scene glows
  /// and shadows deepen slightly to keep their depth.
  final bool dark;

  /// Lite quality: fewer sparkle/confetti particles and a single
  /// shadow layer instead of three blurred layers. The scene
  /// itself, its timing and its colours are unchanged.
  final bool lite;

  static const Color _orange = Color(0xFFF97316);
  static const Color _orangeDark = Color(0xFFEA580C);
  static const Color _orangeLight = Color(0xFFFFEDD5);

  Color get _accent => accent ?? _orange;
  Color get _accentDark =>
      accent == null ? _orangeDark : Color.lerp(accent, Colors.black, 0.18)!;
  Color get _accentLight =>
      accent == null ? _orangeLight : Color.lerp(accent, Colors.white, 0.84)!;
  static const Color _ink = Color(0xFF111111);
  static const Color _gray = Color(0xFF6B7280);
  static const Color _line = Color(0xFFE5E2DC);
  static const Color _green = Color(0xFF16A34A);
  static const Color _greenLight = Color(0xFFDCFCE7);
  static const Color _blue = Color(0xFF2563EB);

  // ---------------------------------------------------------------- helpers
  double _clamp01(double v) => v.clamp(0.0, 1.0).toDouble();

  /// Progress of [t] inside the window [a]..[b], clamped to 0..1.
  double _seg(double a, double b) => _clamp01((t - a) / (b - a));

  double _lerp(double a, double b, double p) => a + (b - a) * p;

  double _easeOut(double p) => 1 - math.pow(1 - p, 3).toDouble();
  double _easeInOut(double p) =>
      p < 0.5 ? 2 * p * p : 1 - math.pow(-2 * p + 2, 2).toDouble() / 2;
  double _easeOutBack(double p) {
    const double c = 1.70158;
    final double q = p - 1;
    return 1 + (c + 1) * q * q * q + c * q * q;
  }

  /// Damped-spring settle: fast rise, small overshoot, gentle landing.
  double _spring(double p) {
    if (p <= 0) return 0;
    if (p >= 1) return 1;
    return 1 - math.exp(-5.5 * p) * math.cos(p * math.pi * 2.2);
  }

  double _bounce(double p) {
    if (p < 1 / 2.75) return 7.5625 * p * p;
    if (p < 2 / 2.75) {
      final double q = p - 1.5 / 2.75;
      return 7.5625 * q * q + 0.75;
    }
    if (p < 2.5 / 2.75) {
      final double q = p - 2.25 / 2.75;
      return 7.5625 * q * q + 0.9375;
    }
    final double q = p - 2.625 / 2.75;
    return 7.5625 * q * q + 0.984375;
  }

  RRect _rr(Rect r, double radius) =>
      RRect.fromRectAndRadius(r, Radius.circular(radius));

  Paint _fill(Color c) => Paint()
    ..color = c
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  Paint _stroke(Color c, double w, [StrokeCap cap = StrokeCap.round]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = cap
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  void _shadow(Canvas canvas, Rect r, double radius, [double alpha = 0.10]) {
    if (dark) alpha *= 1.35;
    // Three stacked layers: contact, body and ambient occlusion.
    final List<List<double>> layers = lite
        ? <List<double>>[
            <double>[4, 7, 0.85],
          ]
        : <List<double>>[
            <double>[1.5, 3, 0.55],
            <double>[5, 8, 0.80],
            <double>[10, 16, 0.45],
          ];
    for (final List<double> layer in layers) {
      canvas.drawRRect(
        _rr(r.translate(0, layer[0]), radius),
        Paint()
          ..color = const Color(0xFF3A2410)
              .withValues(alpha: alpha * layer[2])
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, layer[1]),
      );
    }
  }

  void _ellipseShadow(Canvas canvas, Offset c, double rx, double ry,
      [double alpha = 0.12]) {
    canvas.drawOval(
      Rect.fromCenter(center: c, width: rx * 2, height: ry * 2),
      Paint()
        ..color = Colors.black.withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
  }


  // ------------------------------------------------------ premium material
  Paint _grad(Rect r, List<Color> colors,
          {Alignment begin = Alignment.topLeft,
          Alignment end = Alignment.bottomRight,
          List<double>? stops}) =>
      Paint()
        ..shader = LinearGradient(begin: begin, end: end, colors: colors, stops: stops)
            .createShader(r)
        ..isAntiAlias = true;

  Paint _radial(Rect r, List<Color> colors,
          {Alignment center = Alignment.center}) =>
      Paint()
        ..shader = RadialGradient(center: center, colors: colors).createShader(r)
        ..isAntiAlias = true;

  /// Soft coloured halo behind a hero object.
  void _ambient(Canvas canvas, Offset c, double r, Color color,
      [double alpha = 0.16]) {
    // On the dimmed dark-theme stage, glows need a little more presence.
    if (dark) alpha *= 1.45;
    final Rect bounds = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
        c,
        r,
        _radial(bounds, <Color>[
          color.withValues(alpha: alpha),
          color.withValues(alpha: alpha * 0.45),
          color.withValues(alpha: 0),
        ]));
  }

  /// Top sheen + diagonal gloss sweep, clipped to a rounded rect.
  void _gloss(Canvas canvas, Rect r, double radius, [double alpha = 0.55]) {
    canvas.save();
    canvas.clipRRect(_rr(r, radius));
    final Rect sheen =
        Rect.fromLTWH(r.left, r.top, r.width, r.height * 0.55);
    canvas.drawRect(
        sheen,
        _grad(
            sheen,
            <Color>[
              Colors.white.withValues(alpha: alpha),
              Colors.white.withValues(alpha: 0),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter));
    final Path sweep = Path()
      ..moveTo(r.left + r.width * 0.12, r.bottom)
      ..lineTo(r.left + r.width * 0.48, r.top)
      ..lineTo(r.left + r.width * 0.66, r.top)
      ..lineTo(r.left + r.width * 0.30, r.bottom)
      ..close();
    canvas.drawPath(
        sweep, _fill(Colors.white.withValues(alpha: alpha * 0.28)));
    canvas.restore();
    // Crisp rim light along the top edge.
    canvas.drawLine(
        Offset(r.left + radius * 0.7, r.top + 0.8),
        Offset(r.right - radius * 0.7, r.top + 0.8),
        _stroke(Colors.white.withValues(alpha: 0.85), 1.2));
  }

  /// Gloss clipped to an arbitrary path (tag, shield, canopy...).
  void _glossPath(Canvas canvas, Path path, Rect bounds,
      [double alpha = 0.45]) {
    canvas.save();
    canvas.clipPath(path);
    final Rect sheen =
        Rect.fromLTWH(bounds.left, bounds.top, bounds.width, bounds.height * 0.6);
    canvas.drawRect(
        sheen,
        _grad(
            sheen,
            <Color>[
              Colors.white.withValues(alpha: alpha),
              Colors.white.withValues(alpha: 0),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter));
    canvas.restore();
  }

  /// Raised premium surface: gradient, layered shadow, gloss, hairline.
  void _premiumCard(Canvas canvas, Rect r, double radius,
      {List<Color> colors = const <Color>[
        Color(0xFFFFFFFF),
        Color(0xFFFBF8F2),
        Color(0xFFF1EAE0),
      ],
      double shadowAlpha = 0.11}) {
    _shadow(canvas, r, radius, shadowAlpha);
    canvas.drawRRect(_rr(r, radius), _grad(r, colors));
    _gloss(canvas, r, radius, 0.38);
    canvas.drawRRect(
        _rr(r, radius), _stroke(const Color(0xFFE3DCCF), 1.2));
    canvas.drawRRect(_rr(r.deflate(1.2), radius - 1),
        _stroke(Colors.white.withValues(alpha: 0.7), 0.8));
  }

  /// Glossy gradient pill / button surface (text drawn by caller).
  void _premiumPill(Canvas canvas, Rect r, double radius, List<Color> colors,
      {double shadowAlpha = 0.16}) {
    _shadow(canvas, r, radius, shadowAlpha);
    canvas.drawRRect(_rr(r, radius), _grad(r, colors));
    _gloss(canvas, r, radius, 0.5);
    canvas.drawRRect(_rr(r, radius),
        _stroke(Colors.white.withValues(alpha: 0.35), 1));
  }

  /// Four-point sparkle star.
  void _sparkle(Canvas canvas, Offset c, double r, Color color, double alpha) {
    if (r <= 0.4 || alpha <= 0) return;
    final Path p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, _fill(color.withValues(alpha: _clamp01(alpha))));
    canvas.drawCircle(
        c, r * 0.18, _fill(Colors.white.withValues(alpha: alpha * 0.9)));
  }

  /// Deterministic twinkling sparkles orbiting [c]; [p] is a 0..1 phase.
  void _sparkles(Canvas canvas, Offset c, double p, Color color,
      {int n = 6, double radius = 44, double seed = 0}) {
    if (p <= 0 || p >= 1) return;
    if (lite) n = (n / 2).ceil();
    for (int i = 0; i < n; i++) {
      final double phase = (p + i / n + seed) % 1.0;
      final double twinkle = math.sin(phase * math.pi);
      final double a = i / n * math.pi * 2 + seed * 3.1;
      final Offset pos = c +
          Offset(math.cos(a) * radius * (0.72 + 0.28 * math.sin(i * 2.3)),
              math.sin(a) * radius * 0.62 - twinkle * 6);
      _sparkle(canvas, pos, 2.2 + twinkle * 4.6,
          i.isEven ? color : const Color(0xFFFBBF24), twinkle * 0.95);
    }
  }

  /// Falling confetti ribbons + dots bursting from [c].
  void _confetti(Canvas canvas, Offset c, double p,
      {int n = 14, double spread = 74}) {
    if (p <= 0 || p >= 1) return;
    if (lite) n = (n / 2).ceil();
    const List<Color> palette = <Color>[
      Color(0xFFF97316),
      Color(0xFFFBBF24),
      Color(0xFF16A34A),
      Color(0xFF2563EB),
      Color(0xFFEF4444),
    ];
    final double e = _easeOut(p);
    for (int i = 0; i < n; i++) {
      final double a = i / n * math.pi * 2 + 0.35;
      final double dist = spread * (0.45 + 0.55 * ((i * 37 % 10) / 10)) * e;
      final Offset pos = c +
          Offset(math.cos(a) * dist,
              math.sin(a) * dist * 0.62 + p * p * 34 - e * 12);
      final Color col =
          palette[i % palette.length].withValues(alpha: (1 - p) * 0.95);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p * 7 + i * 1.7);
      if (i % 3 == 0) {
        canvas.drawCircle(Offset.zero, 2.6, _fill(col));
      } else {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(-4, -1.8, 8, 3.6),
                const Radius.circular(1.8)),
            _fill(col));
      }
      canvas.restore();
    }
  }

  void _text(Canvas canvas, String s, Offset pos, double size, Color color,
      {FontWeight weight = FontWeight.w700,
      TextAlign align = TextAlign.left,
      double spacing = 0}) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontSize: size,
          fontWeight: weight,
          color: color,
          letterSpacing: spacing,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    Offset o = pos;
    if (align == TextAlign.center) o = Offset(pos.dx - tp.width / 2, pos.dy);
    if (align == TextAlign.right) o = Offset(pos.dx - tp.width, pos.dy);
    tp.paint(canvas, o);
  }

  void _check(Canvas canvas, Offset c, double r, double p, Color bg) {
    if (p <= 0) return;
    final double s = _spring(_clamp01(p));
    _ellipseShadow(canvas, c + Offset(0, r * 0.85), r * 0.9, r * 0.28, 0.16);
    _ambient(canvas, c, r * 2.1, bg, 0.20);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(s, s);
    final Rect bounds = Rect.fromCircle(center: Offset.zero, radius: r);
    canvas.drawCircle(
        Offset.zero,
        r,
        _radial(bounds, <Color>[
          Color.lerp(bg, Colors.white, 0.38)!,
          bg,
          Color.lerp(bg, Colors.black, 0.20)!,
        ], center: const Alignment(-0.45, -0.55)));
    canvas.drawCircle(Offset.zero, r, _stroke(Colors.white, 2.5));
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(-r * 0.34, -r * 0.48),
            width: r * 0.85,
            height: r * 0.42),
        _fill(Colors.white.withValues(alpha: 0.38)));
    final Path tick = Path()
      ..moveTo(-r * 0.45, 0)
      ..lineTo(-r * 0.12, r * 0.38)
      ..lineTo(r * 0.52, -r * 0.38);
    canvas.drawPath(tick, _stroke(Colors.white, r * 0.24));
    canvas.restore();
  }

  void _burst(Canvas canvas, Offset c, double p, Color color,
      [int n = 8, double dist = 26]) {
    if (p <= 0 || p >= 1) return;
    if (lite) n = (n / 2).ceil();
    final double e = _easeOut(p);
    for (int i = 0; i < n; i++) {
      final double a = i / n * math.pi * 2 + 0.4;
      final Offset from = c + Offset(math.cos(a), math.sin(a)) * dist * 0.45 * e;
      final Offset to = c + Offset(math.cos(a), math.sin(a)) * dist * e;
      canvas.drawLine(
          from,
          to,
          _stroke(color.withValues(alpha: (1 - p) * 0.9), 2.6));
      canvas.drawCircle(
          to, 2.0 * (1 - p) + 0.6, _fill(color.withValues(alpha: 1 - p)));
      if (i.isEven) {
        _sparkle(canvas, to, 5.5 * (1 - p) + 1.5, color, (1 - p) * 0.95);
      }
    }
  }

  void _heart(Canvas canvas, Offset c, double size, Color fill, Color edge) {
    final Path p = Path()
      ..moveTo(c.dx, c.dy + size * 0.85)
      ..cubicTo(c.dx - size * 1.25, c.dy + size * 0.05, c.dx - size * 0.95,
          c.dy - size * 0.95, c.dx - size * 0.38, c.dy - size * 0.95)
      ..cubicTo(c.dx - size * 0.08, c.dy - size * 0.95, c.dx,
          c.dy - size * 0.55, c.dx, c.dy - size * 0.42)
      ..cubicTo(c.dx, c.dy - size * 0.55, c.dx + size * 0.08,
          c.dy - size * 0.95, c.dx + size * 0.38, c.dy - size * 0.95)
      ..cubicTo(c.dx + size * 0.95, c.dy - size * 0.95, c.dx + size * 1.25,
          c.dy + size * 0.05, c.dx, c.dy + size * 0.85)
      ..close();
    final Rect bounds = Rect.fromCenter(
        center: c, width: size * 2.5, height: size * 1.9);
    canvas.drawPath(
        p,
        _radial(bounds, <Color>[
          Color.lerp(fill, Colors.white, 0.42)!,
          fill,
          Color.lerp(fill, Colors.black, 0.16)!,
        ], center: const Alignment(-0.4, -0.6)));
    canvas.save();
    canvas.clipPath(p);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(c.dx - size * 0.42, c.dy - size * 0.52),
            width: size * 0.85,
            height: size * 0.5),
        _fill(Colors.white.withValues(alpha: 0.42)));
    canvas.restore();
    canvas.drawPath(p, _stroke(edge, 2));
  }

  void _star(Canvas canvas, Offset c, double r, Color color) {
    final Path p = Path();
    for (int i = 0; i < 10; i++) {
      final double rad = i.isEven ? r : r * 0.45;
      final double a = -math.pi / 2 + i * math.pi / 5;
      final Offset pt = c + Offset(math.cos(a) * rad, math.sin(a) * rad);
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    final Rect bounds = Rect.fromCircle(center: c, radius: r);
    canvas.drawPath(
        p,
        _grad(bounds, <Color>[
          Color.lerp(color, Colors.white, 0.45)!,
          color,
          Color.lerp(color, Colors.black, 0.14)!,
        ]));
    canvas.drawCircle(c + Offset(-r * 0.18, -r * 0.30), r * 0.16,
        _fill(Colors.white.withValues(alpha: 0.75)));
  }

  void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint,
      [double dash = 5, double gap = 4]) {
    final double len = (b - a).distance;
    if (len == 0) return;
    final Offset dir = (b - a) / len;
    double d = 0;
    while (d < len) {
      final double e = math.min(d + dash, len);
      canvas.drawLine(a + dir * d, a + dir * e, paint);
      d = e + gap;
    }
  }

  void _box(Canvas canvas, Offset c, double w, double h,
      {double squash = 1, Color body = const Color(0xFFD9A05B)}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(2 - squash > 1.18 ? 1.18 : 2 - squash, squash);
    final Rect r = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    canvas.drawRRect(
        _rr(r, 4),
        _grad(r, <Color>[
          Color.lerp(body, Colors.white, 0.34)!,
          body,
          Color.lerp(body, const Color(0xFF7C4A16), 0.34)!,
        ]));
    canvas.save();
    canvas.clipRRect(_rr(r, 4));
    // Right-face + floor shading and a soft top-left sheen: real cardboard.
    canvas.drawRect(Rect.fromLTWH(w * 0.20, -h / 2, w * 0.30, h),
        _fill(const Color(0xFF7C4A16).withValues(alpha: 0.20)));
    canvas.drawRect(Rect.fromLTWH(-w / 2, h * 0.30, w, h * 0.20),
        _fill(const Color(0xFF7C4A16).withValues(alpha: 0.16)));
    for (int i = 0; i < 4; i++) {
      canvas.drawLine(Offset(-w / 2, -h / 2 + 5 + i * h * 0.24),
          Offset(w / 2, -h / 2 + 5 + i * h * 0.24),
          _stroke(Colors.white.withValues(alpha: 0.10), 1.1));
    }
    canvas.restore();
    canvas.drawRRect(_rr(r, 4), _stroke(const Color(0xFF9A6B32), 1.6));
    canvas.drawLine(Offset(-w / 2 + 4, -h / 2 + 1.2),
        Offset(w / 2 - 4, -h / 2 + 1.2),
        _stroke(Colors.white.withValues(alpha: 0.65), 1.4));
    // top flaps
    canvas.drawLine(Offset(-w / 2, -h / 2 + h * 0.30),
        Offset(w / 2, -h / 2 + h * 0.30), _stroke(const Color(0xFF9A6B32), 1.6));
    canvas.drawLine(Offset(0, -h / 2), Offset(0, -h / 2 + h * 0.30),
        _stroke(const Color(0xFF9A6B32), 1.6));
    // tape strip
    final Rect tape = Rect.fromCenter(
        center: Offset(0, -h / 2 + h * 0.15), width: w * 0.20, height: h * 0.30);
    canvas.drawRect(
        tape,
        _grad(tape, <Color>[
          const Color(0xFFFFF3D6).withValues(alpha: 0.95),
          const Color(0xFFF3D9AE).withValues(alpha: 0.88),
          const Color(0xFFE3B978).withValues(alpha: 0.92),
        ], begin: Alignment.topCenter, end: Alignment.bottomCenter));
    canvas.drawLine(Offset(tape.left + 2, tape.top), Offset(tape.left + 2, tape.bottom),
        _stroke(Colors.white.withValues(alpha: 0.8), 1.6));
    // fragile label + arrow
    final Rect label = Rect.fromLTWH(-w * 0.36, h * 0.02, w * 0.34, h * 0.34);
    _shadow(canvas, label, 2, 0.14);
    canvas.drawRRect(
        _rr(label, 2),
        _grad(label, const <Color>[Colors.white, Color(0xFFF3EDE2)]));
    canvas.drawLine(Offset(label.left + 4, label.top + 6),
        Offset(label.right - 4, label.top + 6), _stroke(_gray, 1.6));
    canvas.drawLine(Offset(label.left + 4, label.top + 11),
        Offset(label.right - 8, label.top + 11), _stroke(_gray, 1.6));
    _text(canvas, '↑', Offset(w * 0.24, -h * 0.02), h * 0.34, _accentDark,
        align: TextAlign.center);
    canvas.restore();
  }

  void _pin(Canvas canvas, Offset c, double r, Color color) {
    final Path p = Path()
      ..moveTo(c.dx, c.dy + r * 1.7)
      ..cubicTo(c.dx - r * 1.05, c.dy + r * 0.55, c.dx - r, c.dy - r * 0.25,
          c.dx - r, c.dy - r * 0.45)
      ..arcToPoint(Offset(c.dx + r, c.dy - r * 0.45),
          radius: Radius.circular(r), clockwise: true)
      ..cubicTo(c.dx + r, c.dy - r * 0.25, c.dx + r * 1.05, c.dy + r * 0.55,
          c.dx, c.dy + r * 1.7)
      ..close();
    final Rect bounds =
        Rect.fromCenter(center: c, width: r * 2.2, height: r * 3.2);
    _ambient(canvas, c, r * 2.0, color, 0.18);
    canvas.drawPath(
        p,
        _radial(bounds, <Color>[
          Color.lerp(color, Colors.white, 0.45)!,
          color,
          Color.lerp(color, Colors.black, 0.22)!,
        ], center: const Alignment(-0.45, -0.6)));
    _glossPath(canvas, p, bounds, 0.5);
    canvas.drawPath(p, _stroke(Colors.white, 2));
    canvas.drawCircle(Offset(c.dx, c.dy - r * 0.45), r * 0.42,
        _radial(Rect.fromCircle(center: Offset(c.dx, c.dy - r * 0.45), radius: r * 0.42),
            const <Color>[Colors.white, Color(0xFFE8E4DC)]));
    canvas.drawCircle(Offset(c.dx, c.dy - r * 0.45), r * 0.20, _fill(color));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    switch (scene) {
      case 0:
        _addToCart(canvas, w, h);
        break;
      case 1:
        _saveWishlist(canvas, w, h);
        break;
      case 2:
        _secureCheckout(canvas, w, h);
        break;
      case 3:
        _trackOrder(canvas, w, h);
        break;
      case 4:
        _outForDelivery(canvas, w, h);
        break;
      case 5:
        _packageDelivered(canvas, w, h);
        break;
      case 6:
        _discountTag(canvas, w, h);
        break;
      case 7:
        _priceDrop(canvas, w, h);
        break;
      case 8:
        _clipCoupon(canvas, w, h);
        break;
      case 9:
        _paymentSuccess(canvas, w, h);
        break;
      case 10:
        _easyReturns(canvas, w, h);
        break;
      default:
        _addToCart(canvas, w, h);
    }
  }

  @override
  bool shouldRepaint(covariant MicroEcommercePainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.scene != scene ||
      oldDelegate.accent != accent ||
      oldDelegate.dark != dark ||
      oldDelegate.lite != lite;

  // ---------------------------------------------------------- 0 addToCart
  void _earbudsCase(Canvas canvas, Offset c, double s) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(s, s);
    // case body with gradient
    final Rect body = Rect.fromCenter(center: const Offset(0, 6), width: 62, height: 52);
    _shadow(canvas, body, 18, 0.10);
    canvas.drawRRect(
        _rr(body, 18),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Colors.white,
              Color(0xFFF4EFE6),
              Color(0xFFDDD5C6),
            ],
          ).createShader(body));
    canvas.drawRRect(_rr(body, 18), _stroke(const Color(0xFFD6D0C4), 1.6));
    _gloss(canvas, body, 18, 0.5);
    // lid seam
    canvas.drawArc(Rect.fromCenter(center: const Offset(0, -2), width: 62, height: 30),
        0.15, math.pi - 0.3, false, _stroke(const Color(0xFFD6D0C4), 1.6));
    // earbuds peeking above lid
    for (final double dx in <double>[-15, 15]) {
      canvas.drawCircle(Offset(dx, -24), 11, _fill(Colors.white));
      canvas.drawCircle(Offset(dx, -24), 11, _stroke(const Color(0xFFD6D0C4), 1.6));
      canvas.drawCircle(Offset(dx, -24), 5.5, _fill(_accentLight));
      canvas.drawCircle(Offset(dx, -24), 2.4, _fill(_accent));
      final RRect stem =
          RRect.fromRectAndRadius(Rect.fromLTWH(dx - 3.5, -16, 7, 14), const Radius.circular(3.5));
      canvas.drawRRect(stem, _fill(Colors.white));
      canvas.drawRRect(stem, _stroke(const Color(0xFFD6D0C4), 1.4));
    }
    // LED + hinge + gloss
    canvas.drawCircle(const Offset(0, 16), 3.2, _fill(_green));
    canvas.drawCircle(const Offset(0, 16), 6, _stroke(_greenLight, 2));
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-12, 27, 24, 5), const Radius.circular(2.5)),
        _fill(const Color(0xFFD6D0C4)));
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-24, -12, 10, 30), const Radius.circular(5)),
        _fill(Colors.white.withValues(alpha: 0.65)));
    canvas.restore();
  }

  void _cart(Canvas canvas, Offset c, double s, double wobble) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(wobble);
    canvas.scale(s, s);
    // basket trapezoid with slats
    final Path basket = Path()
      ..moveTo(-30, -18)
      ..lineTo(32, -18)
      ..lineTo(25, 14)
      ..lineTo(-20, 14)
      ..close();
    canvas.drawPath(
        basket,
        _grad(const Rect.fromLTWH(-32, -20, 66, 36), const <Color>[
          Color(0xFF3F3F46),
          _ink,
          Color(0xFF000000),
        ]));
    canvas.save();
    canvas.clipPath(basket);
    for (int i = 0; i < 5; i++) {
      final double x = -22 + i * 12.0;
      canvas.drawLine(Offset(x, -18), Offset(x - 3, 14),
          _stroke(Colors.white.withValues(alpha: 0.28), 3));
    }
    canvas.drawLine(const Offset(-30, -4), const Offset(30, -4),
        _stroke(Colors.white.withValues(alpha: 0.28), 3));
    canvas.restore();
    canvas.drawPath(basket, _stroke(_ink, 2));
    // rim + handle
    final Rect rim = Rect.fromLTWH(-34, -24, 70, 9);
    _premiumPill(canvas, rim, 4.5,
        <Color>[Color(0xFFFDBA74), _accent, _accentDark],
        shadowAlpha: 0.12);
    canvas.drawLine(const Offset(-34, -20), const Offset(-46, -34), _stroke(_ink, 5));
    canvas.drawCircle(const Offset(-47, -35), 4.5, _fill(_accent));
    // legs + wheels
    canvas.drawLine(const Offset(-16, 14), const Offset(-16, 22), _stroke(_ink, 4));
    canvas.drawLine(const Offset(18, 14), const Offset(18, 22), _stroke(_ink, 4));
    for (final double dx in <double>[-16, 18]) {
      canvas.drawCircle(Offset(dx, 27), 7, _fill(_ink));
      canvas.drawCircle(Offset(dx, 27), 3, _fill(Colors.white));
    }
    canvas.restore();
  }

  void _addToCart(Canvas canvas, double w, double h) {
    final double cx = w / 2;
    // product card (left)
    _ambient(canvas, Offset(cx - 78, 62), 96, _accent, 0.13);
    _ambient(canvas, Offset(cx + 108, 66), 78, _accent, 0.10);
    final double cardIn = _spring(_seg(0, 0.26));
    final Rect card = Rect.fromLTWH(cx - 150, 14, 138, 104);
    canvas.save();
    canvas.translate(card.center.dx, card.center.dy);
    canvas.scale(0.85 + 0.15 * cardIn, 0.85 + 0.15 * cardIn);
    canvas.translate(-card.center.dx, -card.center.dy);
    _premiumCard(canvas, card, 16);
    final Rect tile = Rect.fromLTWH(card.left + 10, card.top + 10, 62, 62);
    canvas.drawRRect(
        _rr(tile, 12),
        _grad(tile, <Color>[
          Color(0xFFFFF7ED),
          _accentLight,
          Color(0xFFFED7AA),
        ]));
    _gloss(canvas, tile, 12, 0.45);
    // mini case stays until it flies
    final double fly = _seg(0.34, 0.68);
    if (fly <= 0) _earbudsCase(canvas, Offset(card.left + 41, card.top + 44), 0.72);
    _text(canvas, 'Studio Buds', Offset(card.left + 82, card.top + 16), 14, _ink,
        weight: FontWeight.w800);
    _text(canvas, 'Wireless • ANC', Offset(card.left + 82, card.top + 34), 9.5, _gray,
        weight: FontWeight.w600);
    for (int i = 0; i < 5; i++) {
      _star(canvas, Offset(card.left + 87 + i * 11, card.top + 54), 4.6,
          i < 4 ? _accent : _line);
    }
    _text(canvas, '\$79', Offset(card.left + 82, card.top + 64), 16, _ink,
        weight: FontWeight.w900);
    // add button presses
    final double press = _seg(0.24, 0.34);
    final double btnScale = 1 - 0.12 * math.sin(press * math.pi);
    canvas.save();
    final Offset btnC = Offset(card.left + 69, card.top + 90);
    canvas.translate(btnC.dx, btnC.dy);
    canvas.scale(btnScale, btnScale);
    final Rect btn = Rect.fromCenter(center: Offset.zero, width: 112, height: 24);
    _premiumPill(
        canvas,
        btn,
        12,
        fly > 0
            ? const <Color>[Color(0xFF22C55E), _green, Color(0xFF15803D)]
            : <Color>[Color(0xFFFB923C), _accent, _accentDark]);
    _text(canvas, fly > 0 ? 'Added  ✓' : 'Add to Cart', const Offset(0, -7), 11,
        Colors.white,
        weight: FontWeight.w800, align: TextAlign.center);
    canvas.restore();
    canvas.restore();

    // cart (right) with landing wobble
    final Offset cartC = Offset(cx + 108, 72);
    final double land = _seg(0.68, 0.86);
    final double wobble =
        land > 0 ? math.sin(land * math.pi * 3) * 0.07 * (1 - land) : 0;
    _ellipseShadow(canvas, Offset(cartC.dx, 112), 44, 7);
    _cart(canvas, cartC, 1.05, wobble);

    // flying case along an arc, shrinking + spinning slightly
    if (fly > 0 && fly < 1) {
      final double e = _easeInOut(fly);
      final Offset from = Offset(card.left + 41, card.top + 44);
      final Offset to = Offset(cartC.dx, cartC.dy - 22);
      final Offset pos = Offset(
        _lerp(from.dx, to.dx, e),
        _lerp(from.dy, to.dy, e) - math.sin(e * math.pi) * 52,
      );
      // dotted trail
      for (int i = 1; i <= 5; i++) {
        final double q = _clamp01(e - i * 0.07);
        final Offset tp = Offset(_lerp(from.dx, to.dx, q),
            _lerp(from.dy, to.dy, q) - math.sin(q * math.pi) * 52);
        canvas.drawCircle(tp, 3.2 - i * 0.4,
            _fill(_accent.withValues(alpha: 0.45 - i * 0.07)));
      }
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(math.sin(e * math.pi) * 0.35);
      canvas.translate(-pos.dx, -pos.dy);
      _earbudsCase(canvas, pos, _lerp(0.72, 0.30, e));
      canvas.restore();
    }

    // badge "1" pops, then check
    final double badge = _seg(0.68, 0.82);
    if (badge > 0) {
      final double s = _easeOutBack(badge);
      final Offset bc = Offset(cartC.dx + 38, cartC.dy - 34);
      canvas.save();
      canvas.translate(bc.dx, bc.dy);
      canvas.scale(s, s);
      _ambient(canvas, Offset.zero, 26, _accent, 0.30);
      canvas.drawCircle(
          Offset.zero,
          13,
          _radial(Rect.fromCircle(center: Offset.zero, radius: 13),
              <Color>[Color(0xFFFDBA74), _accent, _accentDark],
              center: const Alignment(-0.45, -0.55)));
      canvas.drawCircle(Offset.zero, 13, _stroke(Colors.white, 2.5));
      canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(-4, -6), width: 11, height: 6),
          _fill(Colors.white.withValues(alpha: 0.45)));
      _text(canvas, '1', const Offset(0, -8), 15, Colors.white,
          weight: FontWeight.w900, align: TextAlign.center);
      canvas.restore();
      _burst(canvas, bc, _seg(0.70, 0.95), _accent, 7, 30);
    }
    _sparkles(canvas, Offset(cartC.dx, 52), _seg(0.70, 0.98), _accent,
        n: 6, radius: 52, seed: 0.2);
    _confetti(canvas, Offset(cartC.dx, 46), _seg(0.72, 1), n: 12, spread: 58);
    _check(canvas, Offset(cartC.dx - 42, 34), 13, _seg(0.82, 0.96), _green);
  }

  // ------------------------------------------------------- 1 saveWishlist
  void _shirt(Canvas canvas, Offset c, double s) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(s, s);
    const Color fabric = Color(0xFFF1E8D8);
    const Color shade = Color(0xFFDFD2B8);
    // sleeves
    for (final double dir in <double>[-1, 1]) {
      final Path sleeve = Path()
        ..moveTo(dir * 20, -30)
        ..lineTo(dir * 42, -12)
        ..lineTo(dir * 34, 8)
        ..lineTo(dir * 20, -2)
        ..close();
      canvas.drawPath(sleeve, _fill(shade));
      canvas.drawPath(sleeve, _stroke(const Color(0xFFC9B995), 1.6));
      canvas.drawLine(Offset(dir * 40, -9), Offset(dir * 33, 7),
          _stroke(const Color(0xFFC9B995), 2.4));
    }
    // body
    final Path body = Path()
      ..moveTo(-21, -34)
      ..lineTo(21, -34)
      ..lineTo(23, 38)
      ..quadraticBezierTo(0, 43, -23, 38)
      ..close();
    canvas.drawPath(
        body,
        _grad(const Rect.fromLTWH(-24, -36, 48, 80), <Color>[
          Color.lerp(fabric, Colors.white, 0.55)!,
          fabric,
          shade,
        ]));
    canvas.drawPath(body, _stroke(const Color(0xFFC9B995), 1.6));
    // linen weave lines
    canvas.save();
    canvas.clipPath(body);
    for (int i = 0; i < 7; i++) {
      final double y = -24 + i * 10.0;
      canvas.drawLine(Offset(-23, y), Offset(23, y),
          _stroke(Colors.white.withValues(alpha: 0.55), 1.4));
    }
    canvas.drawRect(const Rect.fromLTWH(6, -34, 17, 77),
        _fill(shade.withValues(alpha: 0.45)));
    canvas.restore();
    // collar + placket + buttons
    final Path collar = Path()
      ..moveTo(-13, -36)
      ..lineTo(0, -20)
      ..lineTo(13, -36)
      ..lineTo(7, -40)
      ..lineTo(-7, -40)
      ..close();
    canvas.drawPath(collar, _fill(Colors.white));
    canvas.drawPath(collar, _stroke(const Color(0xFFC9B995), 1.6));
    canvas.drawLine(const Offset(0, -20), const Offset(0, 39),
        _stroke(const Color(0xFFC9B995), 1.8));
    for (int i = 0; i < 4; i++) {
      canvas.drawCircle(Offset(0, -8 + i * 13.0), 2.6, _fill(_ink));
      canvas.drawCircle(Offset(-0.8, -8.8 + i * 13.0), 0.9, _fill(Colors.white));
    }
    // chest pocket
    final Rect pocket = Rect.fromLTWH(-18, -2, 13, 14);
    canvas.drawRRect(_rr(pocket, 2), _fill(shade.withValues(alpha: 0.6)));
    canvas.drawRRect(_rr(pocket, 2), _stroke(const Color(0xFFC9B995), 1.4));
    canvas.drawLine(Offset(pocket.left, pocket.top + 4),
        Offset(pocket.right, pocket.top + 4), _stroke(const Color(0xFFC9B995), 1.4));
    // hanger hook
    canvas.drawArc(Rect.fromCenter(center: const Offset(0, -47), width: 14, height: 14),
        math.pi * 0.9, math.pi * 1.5, false, _stroke(_ink, 2.6));
    canvas.restore();
  }

  void _saveWishlist(Canvas canvas, double w, double h) {
    final double cx = w / 2;
    _ambient(canvas, Offset(cx - 52, 64), 102, const Color(0xFFEF4444), 0.10);
    _ambient(canvas, Offset(cx + 104, 62), 70, _accent, 0.10);
    final double pop = _spring(_seg(0, 0.28));
    final Rect card = Rect.fromCenter(center: Offset(cx - 52, 66), width: 168, height: 112);
    canvas.save();
    canvas.translate(card.center.dx, card.center.dy);
    canvas.scale(0.88 + 0.12 * pop, 0.88 + 0.12 * pop);
    canvas.translate(-card.center.dx, -card.center.dy);
    _premiumCard(canvas, card, 18);
    final Rect tile = Rect.fromLTWH(card.left + 12, card.top + 12, 78, 88);
    canvas.drawRRect(
        _rr(tile, 13),
        _grad(tile, const <Color>[
          Color(0xFFFFFBF2),
          Color(0xFFF7F1E3),
          Color(0xFFEADFC8),
        ]));
    _gloss(canvas, tile, 13, 0.4);
    _shirt(canvas, Offset(card.left + 51, card.top + 60), 0.92);
    _text(canvas, 'Linen', Offset(card.left + 102, card.top + 18), 15, _ink,
        weight: FontWeight.w800);
    _text(canvas, 'Overshirt', Offset(card.left + 102, card.top + 36), 15, _ink,
        weight: FontWeight.w800);
    _text(canvas, 'Sand • M', Offset(card.left + 102, card.top + 56), 10, _gray,
        weight: FontWeight.w600);
    _text(canvas, '\$48', Offset(card.left + 102, card.top + 70), 16, _accentDark,
        weight: FontWeight.w900);
    canvas.restore();

    // heart button: outline -> fill pop + burst
    final Offset hc = Offset(card.right - 6, card.top + 14);
    final double fillP = _seg(0.34, 0.52);
    final double beat = fillP > 0 && fillP < 1
        ? 1 + 0.38 * math.sin(fillP * math.pi)
        : 1 + 0.05 * math.sin(_seg(0.6, 1) * math.pi * 2) * _seg(0.6, 0.8);
    _shadow(canvas, Rect.fromCircle(center: hc, radius: 21), 21, 0.12);
    canvas.drawCircle(
        hc,
        21,
        _radial(Rect.fromCircle(center: hc, radius: 21),
            const <Color>[Colors.white, Color(0xFFF3EDE2)],
            center: const Alignment(-0.4, -0.55)));
    canvas.drawCircle(hc, 21, _stroke(_line, 1.6));
    canvas.drawOval(
        Rect.fromCenter(center: hc + const Offset(-6, -10), width: 18, height: 9),
        _fill(Colors.white.withValues(alpha: 0.75)));
    canvas.save();
    canvas.translate(hc.dx, hc.dy);
    canvas.scale(beat, beat);
    canvas.translate(-hc.dx, -hc.dy);
    _heart(
        canvas,
        Offset(hc.dx, hc.dy - 1),
        11,
        fillP > 0 ? const Color(0xFFEF4444) : Colors.white,
        fillP > 0 ? const Color(0xFFDC2626) : _gray);
    if (fillP > 0 && fillP < 1) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(
          hc.dx - 16, hc.dy + 12 - 26 * fillP, 32, 26 * fillP));
      _heart(canvas, Offset(hc.dx, hc.dy - 1), 11, const Color(0xFFEF4444),
          const Color(0xFFDC2626));
      canvas.restore();
    }
    canvas.restore();
    _burst(canvas, hc, _seg(0.46, 0.78), const Color(0xFFEF4444), 9, 38);
    // little floating hearts
    for (int i = 0; i < 3; i++) {
      final double p = _seg(0.52 + i * 0.08, 0.95);
      if (p <= 0) continue;
      final Offset pos = Offset(hc.dx + 26 + i * 17.0 - math.sin(p * 5 + i) * 5,
          hc.dy + 34 - p * 58);
      _heart(canvas, pos, 5.5 - i * 0.7,
          const Color(0xFFEF4444).withValues(alpha: (1 - p) * 0.9),
          Colors.transparent);
    }

    // wishlist counter pill (right)
    final double countP = _seg(0.55, 0.75);
    final Rect pill = Rect.fromLTWH(cx + 58, 46, 92, 44);
    _premiumPill(canvas, pill, 22,
        const <Color>[Color(0xFF3F3F46), _ink, Color(0xFF000000)]);
    _heart(canvas, Offset(pill.left + 24, pill.center.dy - 1), 9,
        const Color(0xFFEF4444), const Color(0xFFEF4444));
    final int count = countP < 0.5 ? 12 : 13;
    final double numPop = 1 + 0.35 * math.sin(countP * math.pi);
    canvas.save();
    canvas.translate(pill.left + 52, pill.center.dy);
    canvas.scale(numPop, numPop);
    _text(canvas, '$count', const Offset(0, -10), 19, Colors.white,
        weight: FontWeight.w900, align: TextAlign.center);
    canvas.restore();
    _text(canvas, 'saved', Offset(pill.left + 74, pill.center.dy - 6), 10,
        Colors.white.withValues(alpha: 0.75),
        weight: FontWeight.w700);
    _sparkles(canvas, hc, _seg(0.48, 0.96), const Color(0xFFEF4444),
        n: 7, radius: 40, seed: 0.45);
    final double saved = _seg(0.72, 0.9);
    if (saved > 0) {
      _text(canvas, 'Saved to wishlist', Offset(pill.center.dx, 102), 11, _green,
          weight: FontWeight.w800, align: TextAlign.center);
    }
  }

  // ----------------------------------------------------- 2 secureCheckout
  void _secureCheckout(Canvas canvas, double w, double h) {
    final double cx = w / 2;
    _ambient(canvas, Offset(cx - 70, 62), 92, _accent, 0.14);
    _ambient(canvas, Offset(cx + 96, 44), 66, _green, 0.10);
    final Rect card = Rect.fromCenter(center: Offset(cx, 64), width: 252, height: 112);
    final double pop = _spring(_seg(0, 0.24));
    canvas.save();
    canvas.translate(card.center.dx, card.center.dy);
    canvas.scale(0.9 + 0.1 * pop, 0.9 + 0.1 * pop);
    canvas.translate(-card.center.dx, -card.center.dy);
    _premiumCard(canvas, card, 18);

    // padlock: shackle rotates / drops closed
    final Offset lockC = Offset(card.left + 52, card.top + 52);
    final double close = _easeOutBack(_seg(0.18, 0.48));
    final double shackleLift = _lerp(13, 0, _clamp01(close));
    final double shackleTilt = _lerp(-0.5, 0, _clamp01(close));
    canvas.save();
    canvas.translate(lockC.dx + 17, lockC.dy - 16);
    canvas.rotate(shackleTilt);
    canvas.translate(-(lockC.dx + 17), -(lockC.dy - 16) - shackleLift);
    final Path shackle = Path()
      ..moveTo(lockC.dx - 17, lockC.dy - 8)
      ..lineTo(lockC.dx - 17, lockC.dy - 26)
      ..arcToPoint(Offset(lockC.dx + 17, lockC.dy - 26),
          radius: const Radius.circular(17))
      ..lineTo(lockC.dx + 17, lockC.dy - 8);
    canvas.drawPath(shackle, _stroke(_ink, 8));
    canvas.drawPath(shackle, _stroke(Colors.white.withValues(alpha: 0.25), 2.4));
    canvas.restore();
    // lock body
    final Rect body = Rect.fromCenter(
        center: Offset(lockC.dx, lockC.dy + 10), width: 56, height: 46);
    canvas.drawRRect(
        _rr(body, 11),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFFFB923C), _accent, _accentDark],
          ).createShader(body));
    _gloss(canvas, body, 11, 0.55);
    canvas.drawRRect(_rr(body, 11), _stroke(_accentDark, 1.6));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(body.left + 6, body.top + 5, 12, 30), const Radius.circular(6)),
        _fill(Colors.white.withValues(alpha: 0.35)));
    // keyhole
    canvas.drawCircle(Offset(lockC.dx, lockC.dy + 4), 6.5, _fill(Colors.white));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(lockC.dx - 3, lockC.dy + 7, 6, 13), const Radius.circular(3)),
        _fill(Colors.white));
    for (final double dx in <double>[-20, 20]) {
      canvas.drawCircle(Offset(lockC.dx + dx, body.bottom - 7), 2.2,
          _fill(Colors.white.withValues(alpha: 0.7)));
    }
    // click spark when it locks
    _burst(canvas, Offset(lockC.dx, lockC.dy - 34), _seg(0.46, 0.72), _accent, 6, 24);

    _text(canvas, 'Secure checkout', Offset(card.left + 94, card.top + 16), 16, _ink,
        weight: FontWeight.w900);
    _text(canvas, '256-bit encrypted', Offset(card.left + 94, card.top + 37), 10.5, _gray,
        weight: FontWeight.w600);

    // encrypting progress bar 0 -> 100
    final double prog = _easeInOut(_seg(0.30, 0.82));
    final Rect track = Rect.fromLTWH(card.left + 94, card.top + 56, 132, 12);
    canvas.drawRRect(
        _rr(track, 6),
        _grad(track, <Color>[Color(0xFFFFF1E0), _accentLight],
            begin: Alignment.topCenter, end: Alignment.bottomCenter));
    canvas.drawRRect(_rr(track, 6),
        _stroke(const Color(0xFFFED7AA), 1));
    if (prog > 0) {
      final Rect fill = Rect.fromLTWH(track.left, track.top, track.width * prog, 12);
      canvas.save();
      canvas.clipRRect(_rr(track, 6));
      canvas.drawRect(
          fill,
          Paint()
            ..shader = LinearGradient(colors: <Color>[_accent, Color(0xFFFB923C)])
                .createShader(track));
      // moving shine stripes
      for (int i = 0; i < 6; i++) {
        final double x = track.left + ((i * 26 + t * 90) % 150) - 10;
        canvas.drawLine(Offset(x, track.bottom), Offset(x + 8, track.top),
            _stroke(Colors.white.withValues(alpha: 0.45), 4));
      }
      canvas.restore();
    }
    final int pct = (prog * 100).round();
    _text(canvas, prog >= 1 ? 'Encrypted ✓' : 'Encrypting…  $pct%',
        Offset(card.left + 94, card.top + 76), 11,
        prog >= 1 ? _green : _accentDark,
        weight: FontWeight.w800);
    // dots row
    for (int i = 0; i < 4; i++) {
      final bool on = prog > (i + 1) / 5;
      canvas.drawCircle(Offset(card.left + 178 + i * 13.0, card.top + 82), 3.4,
          _fill(on ? _green : _line));
    }
    canvas.restore();

    // verified shield stamps in
    final double shieldP = _seg(0.80, 0.97);
    if (shieldP > 0) {
      final Offset sc = Offset(card.right - 26, card.top + 6);
      final double s = _easeOutBack(shieldP);
      canvas.save();
      canvas.translate(sc.dx, sc.dy);
      canvas.scale(s, s);
      canvas.rotate(_lerp(-0.3, 0, shieldP));
      final Path shield = Path()
        ..moveTo(0, -17)
        ..lineTo(14, -11)
        ..lineTo(14, 3)
        ..quadraticBezierTo(14, 14, 0, 19)
        ..quadraticBezierTo(-14, 14, -14, 3)
        ..lineTo(-14, -11)
        ..close();
      _ambient(canvas, Offset.zero, 34, _green, 0.28);
      canvas.drawPath(
          shield,
          _grad(const Rect.fromLTWH(-15, -18, 30, 38), const <Color>[
            Color(0xFF4ADE80),
            _green,
            Color(0xFF15803D),
          ]));
      _glossPath(canvas, shield, const Rect.fromLTWH(-15, -18, 30, 38), 0.55);
      canvas.drawPath(shield, _stroke(Colors.white, 2.5));
      final Path tick = Path()
        ..moveTo(-6, 0)
        ..lineTo(-1.5, 5)
        ..lineTo(7, -5);
      canvas.drawPath(tick, _stroke(Colors.white, 3.4));
      canvas.restore();
      _burst(canvas, sc, _seg(0.84, 1), _green, 7, 30);
      _sparkles(canvas, sc, _seg(0.82, 1), _green, n: 6, radius: 36, seed: 0.7);
    }
  }

  // -------------------------------------------------------- 3 trackOrder
  void _trackOrder(Canvas canvas, double w, double h) {
    final double cx = w / 2;
    _ambient(canvas, Offset(cx, 62), 130, _green, 0.10);
    final Rect map = Rect.fromCenter(center: Offset(cx, 64), width: 286, height: 112);
    _shadow(canvas, map, 18, 0.13);
    canvas.drawRRect(
        _rr(map, 18),
        _grad(map, const <Color>[
          Color(0xFFF4F8EC),
          Color(0xFFEEF3E8),
          Color(0xFFDFEBD2),
        ]));
    canvas.save();
    canvas.clipRRect(_rr(map, 18));
    // park + river blobs
    canvas.drawCircle(Offset(map.left + 52, map.top + 22), 30, _fill(const Color(0xFFD7EBC3)));
    canvas.drawCircle(Offset(map.right - 40, map.bottom - 14), 36, _fill(const Color(0xFFD7EBC3)));
    final Path river = Path()
      ..moveTo(map.left - 10, map.bottom - 26)
      ..quadraticBezierTo(map.left + 90, map.bottom - 52, map.left + 160, map.bottom - 20)
      ..quadraticBezierTo(map.left + 230, map.bottom + 4, map.right + 10, map.bottom - 34)
      ..lineTo(map.right + 10, map.bottom + 10)
      ..lineTo(map.left - 10, map.bottom + 10)
      ..close();
    canvas.drawPath(
        river,
        _grad(Rect.fromLTWH(map.left, map.bottom - 56, map.width, 66),
            const <Color>[Color(0xFFDBEAFE), Color(0xFF93C5FD)]));
    // city blocks
    final List<Rect> blocks = <Rect>[
      Rect.fromLTWH(map.left + 96, map.top + 12, 42, 26),
      Rect.fromLTWH(map.left + 196, map.top + 10, 52, 30),
      Rect.fromLTWH(map.left + 108, map.top + 66, 38, 24),
      Rect.fromLTWH(map.left + 22, map.top + 58, 44, 24),
      Rect.fromLTWH(map.left + 224, map.top + 58, 40, 22),
    ];
    for (final Rect b in blocks) {
      canvas.drawRRect(_rr(b, 5), _fill(Colors.white.withValues(alpha: 0.75)));
      canvas.drawRRect(_rr(b, 5), _stroke(const Color(0xFFDDE5D2), 1.2));
    }
    // streets (white with center dashes)
    final List<List<Offset>> streets = <List<Offset>>[
      <Offset>[Offset(map.left, map.top + 48), Offset(map.right, map.top + 48)],
      <Offset>[Offset(map.left + 84, map.top), Offset(map.left + 84, map.bottom)],
      <Offset>[Offset(map.left + 168, map.top), Offset(map.left + 168, map.bottom)],
      <Offset>[Offset(map.left, map.top + 94), Offset(map.right, map.top + 94)],
      <Offset>[Offset(map.left + 252, map.top), Offset(map.left + 252, map.bottom)],
    ];
    for (final List<Offset> s in streets) {
      canvas.drawLine(s[0], s[1], _stroke(Colors.white, 11));
      _dashedLine(canvas, s[0], s[1], _stroke(const Color(0xFFD8D2C4), 1.6), 7, 6);
    }
    // tiny trees
    for (final Offset tree in <Offset>[
      Offset(map.left + 38, map.top + 18),
      Offset(map.left + 66, map.top + 34),
      Offset(map.right - 58, map.bottom - 30),
      Offset(map.right - 26, map.bottom - 44),
    ]) {
      canvas.drawCircle(tree, 6, _fill(const Color(0xFF86C06C)));
      canvas.drawCircle(tree + const Offset(-2, -2), 2.4, _fill(const Color(0xFFA7D68F)));
    }

    // route warehouse -> home, drawn progressively
    final Offset start = Offset(map.left + 38, map.top + 82);
    final Offset mid1 = Offset(map.left + 84, map.top + 82);
    final Offset mid2 = Offset(map.left + 84, map.top + 48);
    final Offset mid3 = Offset(map.left + 210, map.top + 48);
    final Offset end = Offset(map.right - 34, map.top + 30);
    final Path route = Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(mid1.dx, mid1.dy)
      ..lineTo(mid2.dx, mid2.dy)
      ..lineTo(mid3.dx, mid3.dy)
      ..quadraticBezierTo(map.right - 60, map.top + 48, end.dx, end.dy);
    final double draw = _easeInOut(_seg(0.10, 0.72));
    for (final metric in route.computeMetrics()) {
      if (draw > 0) {
        canvas.drawPath(
            metric.extractPath(0, metric.length * draw),
            Paint()
              ..color = _accent.withValues(alpha: 0.30)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 13
              ..strokeCap = StrokeCap.round
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
        canvas.drawPath(metric.extractPath(0, metric.length * draw),
            _stroke(Colors.white, 8));
        canvas.drawPath(metric.extractPath(0, metric.length * draw),
            _stroke(_accent, 4.6));
        canvas.drawPath(
            metric.extractPath(0, metric.length * draw),
            _stroke(Colors.white.withValues(alpha: 0.55), 1.6));
      }
      // courier dot rides the tip
      final double ride = _easeInOut(_seg(0.14, 0.78));
      final tangent = metric.getTangentForOffset(metric.length * ride);
      if (tangent != null) {
        final double pulse = 13 + math.sin(t * math.pi * 6) * 2.4;
        canvas.drawCircle(tangent.position, pulse,
            _fill(_accent.withValues(alpha: 0.18)));
        _shadow(
            canvas,
            Rect.fromCircle(center: tangent.position, radius: 10),
            10,
            0.14);
        canvas.drawCircle(
            tangent.position,
            10,
            _radial(
                Rect.fromCircle(center: tangent.position, radius: 10),
                const <Color>[Colors.white, Color(0xFFFFEDD5)],
                center: const Alignment(-0.4, -0.55)));
        canvas.drawCircle(tangent.position, 10, _stroke(_accent, 2.6));
        canvas.drawCircle(
            tangent.position,
            4.4,
            _radial(
                Rect.fromCircle(center: tangent.position, radius: 4.4),
                <Color>[Color(0xFFFDBA74), _accentDark]));
      }
    }
    canvas.restore();
    _gloss(canvas, map, 18, 0.22);
    canvas.drawRRect(_rr(map, 18), _stroke(_line, 1.4));

    // warehouse (start)
    final Offset wh = Offset(map.left + 38, map.top + 82);
    final Rect whBody = Rect.fromCenter(center: wh, width: 34, height: 26);
    _shadow(canvas, whBody, 4, 0.14);
    canvas.drawRRect(
        _rr(whBody, 4),
        _grad(whBody, const <Color>[
          Color(0xFF3F3F46),
          _ink,
          Color(0xFF000000),
        ]));
    _gloss(canvas, whBody, 4, 0.35);
    final Path roof = Path()
      ..moveTo(wh.dx - 20, wh.dy - 12)
      ..lineTo(wh.dx, wh.dy - 24)
      ..lineTo(wh.dx + 20, wh.dy - 12)
      ..close();
    canvas.drawPath(
        roof,
        _grad(Rect.fromLTWH(wh.dx - 20, wh.dy - 24, 40, 14),
            <Color>[Color(0xFFFB923C), _accentDark]));
    canvas.drawRRect(
        _rr(Rect.fromCenter(center: Offset(wh.dx, wh.dy + 5), width: 13, height: 15), 2),
        _fill(Colors.white));
    _text(canvas, 'Warehouse', Offset(wh.dx, wh.dy + 18), 9, _gray,
        weight: FontWeight.w700, align: TextAlign.center);

    // home pin drops at destination
    final Offset home = Offset(map.right - 34, map.top + 30);
    final double pinP = _seg(0.62, 0.82);
    final double pinY = _lerp(-26, 0, _bounce(pinP));
    _ellipseShadow(canvas, Offset(home.dx, home.dy + 24), 13 * pinP + 2, 3.5, 0.14);
    if (pinP > 0) _pin(canvas, Offset(home.dx, home.dy + pinY), 13, _accent);
    _sparkles(canvas, Offset(home.dx, home.dy - 6), _seg(0.74, 1), _accent,
        n: 6, radius: 34, seed: 0.15);
    _text(canvas, 'Home', Offset(home.dx, home.dy + 28), 9, _gray,
        weight: FontWeight.w700, align: TextAlign.center);

    // ETA pill counts 12 -> 5 min
    final double etaP = _easeInOut(_seg(0.14, 0.78));
    final int eta = _lerp(12, 5, etaP).round();
    final Rect pill = Rect.fromLTWH(map.left + 12, map.top + 10, 96, 30);
    _premiumPill(canvas, pill, 15,
        const <Color>[Color(0xFF3F3F46), _ink, Color(0xFF000000)],
        shadowAlpha: 0.14);
    canvas.drawCircle(Offset(pill.left + 17, pill.center.dy), 8, _stroke(Colors.white, 2.2));
    canvas.drawLine(Offset(pill.left + 17, pill.center.dy),
        Offset(pill.left + 17, pill.center.dy - 5), _stroke(_accent, 2.2));
    canvas.drawLine(Offset(pill.left + 17, pill.center.dy),
        Offset(pill.left + 21, pill.center.dy + 1), _stroke(Colors.white, 2.2));
    _text(canvas, 'ETA  $eta min', Offset(pill.left + 32, pill.center.dy - 7), 12.5,
        Colors.white,
        weight: FontWeight.w800);
  }

  // ----------------------------------------------------- 4 outForDelivery
  void _van(Canvas canvas, Offset c, double s, double wheelSpin, double bob) {
    canvas.save();
    canvas.translate(c.dx, c.dy + bob);
    canvas.scale(s, s);
    // cargo box
    final Rect cargo = Rect.fromLTWH(-78, -44, 96, 58);
    canvas.drawRRect(
        _rr(cargo, 8),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Colors.white, Color(0xFFF0EBE0)],
          ).createShader(cargo));
    _gloss(canvas, cargo, 8, 0.42);
    canvas.drawRRect(_rr(cargo, 8), _stroke(const Color(0xFFD6D0C4), 1.8));
    // orange swoosh + logo text on cargo
    final Path swoosh = Path()
      ..moveTo(cargo.left, cargo.bottom - 16)
      ..quadraticBezierTo(cargo.left + 48, cargo.bottom - 34, cargo.right, cargo.bottom - 10)
      ..lineTo(cargo.right, cargo.bottom)
      ..lineTo(cargo.left, cargo.bottom)
      ..close();
    canvas.save();
    canvas.clipRRect(_rr(cargo, 8));
    canvas.drawPath(swoosh, _fill(_accent));
    canvas.restore();
    _box(canvas, Offset(cargo.left + 26, cargo.top + 24), 30, 24);
    _text(canvas, 'SwiftPost', Offset(cargo.left + 46, cargo.top + 12), 13, _ink,
        weight: FontWeight.w900);
    _text(canvas, 'EXPRESS', Offset(cargo.left + 47, cargo.top + 28), 8, _accentDark,
        weight: FontWeight.w800, spacing: 1.6);
    // cab
    final Path cab = Path()
      ..moveTo(20, 14)
      ..lineTo(20, -34)
      ..quadraticBezierTo(20, -42, 30, -42)
      ..lineTo(48, -42)
      ..quadraticBezierTo(58, -42, 66, -24)
      ..lineTo(80, -6)
      ..quadraticBezierTo(86, 2, 84, 14)
      ..close();
    canvas.drawPath(
        cab,
        _grad(const Rect.fromLTWH(18, -44, 70, 60), const <Color>[
          Color(0xFF45454E),
          _ink,
          Color(0xFF000000),
        ]));
    _glossPath(canvas, cab, const Rect.fromLTWH(18, -44, 70, 60), 0.38);
    // windshield + side window
    final Path glass = Path()
      ..moveTo(52, -36)
      ..lineTo(62, -22)
      ..lineTo(72, -10)
      ..lineTo(52, -10)
      ..close();
    canvas.drawPath(
        glass,
        _grad(const Rect.fromLTWH(50, -38, 24, 30), const <Color>[
          Color(0xFFEFF6FF),
          Color(0xFFBFDBFE),
          Color(0xFF60A5FA),
        ]));
    final Rect sideGlass = Rect.fromLTWH(26, -36, 20, 26);
    canvas.drawRRect(
        _rr(sideGlass, 4),
        _grad(sideGlass, const <Color>[
          Color(0xFFEFF6FF),
          Color(0xFFBFDBFE),
          Color(0xFF60A5FA),
        ]));
    _gloss(canvas, sideGlass, 4, 0.6);
    canvas.drawLine(const Offset(28, -12), const Offset(42, -34),
        _stroke(Colors.white.withValues(alpha: 0.7), 3));
    // driver silhouette
    canvas.drawCircle(const Offset(36, -24), 6, _fill(const Color(0xFFF2C49B)));
    canvas.drawArc(Rect.fromCenter(center: const Offset(36, -27), width: 13, height: 10),
        math.pi, math.pi, false, _stroke(_accent, 4));
    // door line, handle, mirror, headlight, bumper
    canvas.drawRRect(_rr(const Rect.fromLTWH(24, -6, 28, 20), 3),
        _stroke(Colors.white.withValues(alpha: 0.35), 1.6));
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(42, 0, 8, 3.4), const Radius.circular(1.7)),
        _fill(Colors.white.withValues(alpha: 0.8)));
    canvas.drawRRect(_rr(const Rect.fromLTWH(66, -20, 6, 11), 2), _fill(_ink));
    canvas.drawCircle(const Offset(80, 2), 4.6, _fill(const Color(0xFFFDE68A)));
    _ambient(canvas, const Offset(84, 2), 22, const Color(0xFFFDE68A), 0.45);
    canvas.drawCircle(const Offset(80, 2), 8,
        _fill(const Color(0xFFFDE68A).withValues(alpha: 0.35)));
    canvas.drawRRect(_rr(const Rect.fromLTWH(72, 10, 14, 7), 3), _fill(_gray));
    canvas.drawRRect(_rr(const Rect.fromLTWH(-82, 10, 10, 7), 3), _fill(_gray));
    // wheel arches + spinning wheels
    for (final double dx in <double>[-48, 52]) {
      canvas.drawCircle(Offset(dx, 16), 17, _fill(const Color(0xFFF4F4F2)));
      canvas.save();
      canvas.translate(dx, 18);
      canvas.rotate(wheelSpin);
      canvas.drawCircle(
          Offset.zero,
          14,
          _radial(Rect.fromCircle(center: Offset.zero, radius: 14),
              const <Color>[Color(0xFF3F3F46), Colors.black],
              center: const Alignment(-0.4, -0.5)));
      canvas.drawCircle(
          Offset.zero,
          8.5,
          _radial(Rect.fromCircle(center: Offset.zero, radius: 8.5),
              const <Color>[Colors.white, Color(0xFFC7CCD4)],
              center: const Alignment(-0.45, -0.55)));
      for (int i = 0; i < 5; i++) {
        final double a = i / 5 * math.pi * 2;
        canvas.drawCircle(Offset(math.cos(a) * 5.4, math.sin(a) * 5.4), 1.9, _fill(_ink));
      }
      canvas.drawCircle(Offset.zero, 2.6, _fill(_accent));
      canvas.restore();
    }
    canvas.restore();
  }

  void _outForDelivery(Canvas canvas, double w, double h) {
    final double cx = w / 2;
    _ambient(canvas, Offset(cx, 58), 132, _accent, 0.11);
    // sky dots / distant houses
    for (final Offset d in <Offset>[
      Offset(cx - 140, 22), Offset(cx - 96, 14), Offset(cx + 118, 18), Offset(cx + 146, 30),
    ]) {
      canvas.drawCircle(d, 2.2, _fill(_line));
    }
    for (int i = 0; i < 3; i++) {
      final double hx = cx - 128 + i * 118.0 - (t * 40 % 118);
      final Rect house = Rect.fromLTWH(hx, 58, 34, 26);
      canvas.drawRect(house, _fill(Colors.white.withValues(alpha: 0.8)));
      final Path roof = Path()
        ..moveTo(hx - 3, 58)
        ..lineTo(hx + 17, 44)
        ..lineTo(hx + 37, 58)
        ..close();
      canvas.drawPath(roof, _fill(const Color(0xFFE7DFD2)));
      canvas.drawRect(Rect.fromLTWH(hx + 12, 68, 10, 16), _fill(_accentLight));
    }
    // road
    final Rect road = Rect.fromLTWH(cx - 156, 96, 312, 22);
    _shadow(canvas, road, 8, 0.14);
    canvas.drawRRect(
        _rr(road, 8),
        _grad(road, const <Color>[
          Color(0xFF3F3F46),
          _ink,
          Color(0xFF000000),
        ], begin: Alignment.topCenter, end: Alignment.bottomCenter));
    canvas.drawLine(Offset(road.left + 10, road.top + 1.4),
        Offset(road.right - 10, road.top + 1.4),
        _stroke(Colors.white.withValues(alpha: 0.35), 1.4));
    final double dashOff = (t * 180) % 44;
    for (double x = cx - 156 - 44 + dashOff; x < cx + 156; x += 44) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, 105, 24, 4), const Radius.circular(2)),
          _fill(Colors.white.withValues(alpha: 0.85)));
    }
    // speed lines behind van
    final double drive = _easeOut(_seg(0, 0.3));
    final double vanX = _lerp(cx - 190, cx - 18, drive) + math.sin(t * math.pi * 2) * 3;
    for (int i = 0; i < 4; i++) {
      final double len = 20 + (i % 2) * 16.0;
      final double y = 42 + i * 13.0;
      final double x = vanX - 96 - ((t * 220 + i * 37) % 56);
      canvas.drawLine(Offset(x, y), Offset(x + len, y),
          _stroke(_accent.withValues(alpha: 0.55), 3.4));
    }
    final double bob = math.sin(t * math.pi * 10) * 1.4;
    _ellipseShadow(canvas, Offset(vanX, 102), 86, 7, 0.14);
    _van(canvas, Offset(vanX, 72), 0.98, t * math.pi * 7, bob);
    // exhaust puffs
    for (int i = 0; i < 3; i++) {
      final double p = ((t * 1.6 + i / 3) % 1).toDouble();
      canvas.drawCircle(Offset(vanX - 88 - p * 30, 92 - p * 12), 3 + p * 6,
          _fill(_gray.withValues(alpha: (1 - p) * 0.30)));
    }

    // status steps under road edge (compact, above reserved pill)
    final double stepP = _seg(0.25, 0.95);
    final double y = 126;
    canvas.drawLine(Offset(cx - 118, y), Offset(cx + 118, y), _stroke(_line, 3));
    canvas.drawLine(Offset(cx - 118, y), Offset(cx - 118 + 236 * _easeInOut(stepP), y),
        _stroke(_accent, 3));
    for (int i = 0; i < 3; i++) {
      final double x = cx - 118 + i * 118.0;
      final bool done = stepP >= i / 2.4;
      final bool current = i == 2 && stepP > 0.55;
      final double r = current ? 8 + math.sin(t * math.pi * 6) * 1.2 : 7;
      canvas.drawCircle(Offset(x, y), r, _fill(done ? _accent : Colors.white));
      canvas.drawCircle(Offset(x, y), r, _stroke(done ? _accent : _line, 2.2));
      if (done && !current) {
        final Path tick = Path()
          ..moveTo(x - 3.4, y)
          ..lineTo(x - 1, y + 2.8)
          ..lineTo(x + 3.8, y - 3);
        canvas.drawPath(tick, _stroke(Colors.white, 2));
      }
      if (current) {
        _ambient(canvas, Offset(x, y), 20, _accent, 0.35);
        canvas.drawCircle(Offset(x, y), 3, _fill(Colors.white));
      }
    }
  }

  // --------------------------------------------------- 5 packageDelivered
  void _packageDelivered(Canvas canvas, double w, double h) {
    final double cx = w / 2;
    _ambient(canvas, Offset(cx - 26, 62), 104, _accent, 0.12);
    // clouds
    for (int i = 0; i < 3; i++) {
      final double x = cx - 128 + i * 118.0 + math.sin(t * math.pi * 2 + i) * 5;
      final double y = 20 + (i % 2) * 14.0;
      _ellipseShadow(canvas, Offset(x, y + 9), 22, 4, 0.07);
      for (final List<double> puff in <List<double>>[
        <double>[0, 0, 11],
        <double>[13, 2, 8.5],
        <double>[-13, 3, 8],
      ]) {
        final Offset pc = Offset(x + puff[0], y + puff[1]);
        canvas.drawCircle(
            pc,
            puff[2],
            _radial(Rect.fromCircle(center: pc, radius: puff[2]),
                const <Color>[Colors.white, Color(0xFFE9E2D6)],
                center: const Alignment(-0.35, -0.6)));
      }
    }
    // doorstep / ground
    final Rect step = Rect.fromLTWH(cx - 118, 108, 236, 12);
    _shadow(canvas, step, 6, 0.10);
    canvas.drawRRect(
        _rr(step, 6),
        _grad(step, const <Color>[Color(0xFFF6EFE2), Color(0xFFD9CBB2)],
            begin: Alignment.topCenter, end: Alignment.bottomCenter));
    final Rect mat = Rect.fromLTWH(cx - 62, 100, 124, 10);
    canvas.drawRRect(
        _rr(mat, 5),
        _grad(mat, const <Color>[Color(0xFFFFF1E0), Color(0xFFFDBA74)],
            begin: Alignment.topCenter, end: Alignment.bottomCenter));
    _gloss(canvas, mat, 5, 0.4);
    _text(canvas, 'WELCOME', Offset(cx, 101.5), 7, _accentDark,
        weight: FontWeight.w800, align: TextAlign.center, spacing: 2.2);
    // door hint at right
    final Rect door = Rect.fromLTWH(cx + 96, 34, 44, 76);
    _shadow(canvas, door, 6, 0.14);
    canvas.drawRRect(
        _rr(door, 6),
        _grad(door, const <Color>[
          Color(0xFF45454E),
          _ink,
          Color(0xFF000000),
        ]));
    _gloss(canvas, door, 6, 0.32);
    final Rect doorGlass = Rect.fromLTWH(door.left + 7, door.top + 8, 30, 26);
    canvas.drawRRect(
        _rr(doorGlass, 4),
        _grad(doorGlass, const <Color>[
          Color(0xFFEFF6FF),
          Color(0xFFBFDBFE),
          Color(0xFF60A5FA),
        ]));
    _gloss(canvas, doorGlass, 4, 0.6);
    canvas.drawCircle(Offset(door.right - 9, door.center.dy + 8), 3.4, _fill(_accent));
    canvas.drawRect(Rect.fromLTWH(door.left + 7, door.top + 44, 30, 22),
        _stroke(Colors.white.withValues(alpha: 0.25), 1.6));

    // parachute + box descent with sway, then squash landing
    final double drop = _seg(0.05, 0.66);
    final double land = _seg(0.66, 0.86);
    final double sway = math.sin(drop * math.pi * 2.4) * 16 * (1 - drop * 0.55);
    final double boxY = _lerp(46, 84, _easeInOut(drop));
    final double boxX = cx - 26 + sway * (drop >= 1 ? 0 : 1);
    final double squash = land > 0 && land < 1
        ? 1 - 0.26 * math.sin(land * math.pi)
        : 1;
    _ellipseShadow(canvas, Offset(cx - 26, 106), _lerp(18, 38, drop), 5,
        _lerp(0.05, 0.16, drop));

    if (drop < 1) {
      // canopy: striped half-dome
      final Offset canopyC = Offset(boxX, boxY - 42);
      final double tilt = math.sin(drop * math.pi * 2.4 + 0.6) * 0.14;
      canvas.save();
      canvas.translate(canopyC.dx, canopyC.dy);
      canvas.rotate(tilt);
      canvas.translate(-canopyC.dx, -canopyC.dy);
      final Rect dome = Rect.fromCenter(center: canopyC, width: 104, height: 62);
      canvas.save();
      final Path domePath = Path()
        ..moveTo(dome.left, canopyC.dy)
        ..arcToPoint(Offset(dome.right, canopyC.dy),
            radius: const Radius.elliptical(52, 31))
        ..close();
      canvas.clipPath(domePath);
      for (int i = 0; i < 6; i++) {
        final Rect stripe =
            Rect.fromLTWH(dome.left + i * 104 / 6, dome.top, 104 / 6, 34);
        canvas.drawRect(
            stripe,
            _grad(
                stripe,
                i.isEven
                    ? <Color>[Color(0xFFFB923C), _accentDark]
                    : const <Color>[Colors.white, Color(0xFFE9E2D6)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter));
      }
      canvas.drawRect(Rect.fromLTWH(dome.left, canopyC.dy - 7, 104, 7),
          _fill(_ink.withValues(alpha: 0.10)));
      canvas.restore();
      canvas.drawPath(domePath, _stroke(_accentDark, 1.8));
      // scalloped rim
      for (int i = 0; i < 6; i++) {
        canvas.drawArc(
            Rect.fromCenter(
                center: Offset(dome.left + 104 / 12 + i * 104 / 6, canopyC.dy),
                width: 104 / 6,
                height: 12),
            0, math.pi, false, _stroke(_accentDark, 1.6));
      }
      // strings to box corners
      for (final double fx in <double>[-48, -17, 17, 48]) {
        canvas.drawLine(Offset(canopyC.dx + fx, canopyC.dy + 2),
            Offset(boxX + fx * 0.42, boxY - 16), _stroke(_ink, 1.5));
      }
      canvas.restore();
    } else {
      // canopy collapses beside the box
      final double fold = _easeOut(land);
      canvas.save();
      canvas.translate(boxX - 46, 98);
      canvas.scale(1, 1 - fold * 0.55);
      canvas.drawArc(Rect.fromCenter(center: Offset.zero, width: 64, height: 30),
          math.pi, math.pi, false, _stroke(_accent, 7));
      canvas.drawArc(Rect.fromCenter(center: Offset.zero, width: 42, height: 20),
          math.pi, math.pi, false, _stroke(Colors.white, 6));
      canvas.restore();
    }

    _box(canvas, Offset(boxX, boxY), 56, 44, squash: squash);
    // dust puffs on landing
    if (land > 0) {
      for (int i = 0; i < 6; i++) {
        final double dir = i.isEven ? -1 : 1;
        final double spread = _easeOut(land) * (26 + i * 7.0);
        canvas.drawCircle(
            Offset(cx - 26 + dir * spread, 104 - math.sin(land * math.pi) * (4 + i * 1.6)),
            3.5 + land * 4,
            _fill(const Color(0xFFD8CDB8).withValues(alpha: (1 - land) * 0.8)));
      }
    }
    _confetti(canvas, Offset(boxX, boxY - 18), _seg(0.72, 1), n: 14, spread: 66);
    _sparkles(canvas, Offset(boxX, boxY - 16), _seg(0.74, 1), _accent,
        n: 7, radius: 52, seed: 0.3);
    _check(canvas, Offset(boxX + 40, boxY - 30), 14, _seg(0.78, 0.95), _green);
    if (_seg(0.82, 0.95) > 0) {
      _text(canvas, 'Delivered', Offset(cx - 26, 14), 13, _ink,
          weight: FontWeight.w900, align: TextAlign.center);
    }
  }

  // ------------------------------------------------------- 6 discountTag
  void _discountTag(Canvas canvas, double w, double h) {
    final double cx = w / 2;
    _ambient(canvas, Offset(cx + 34, 62), 104, _accent, 0.15);
    // peg / nail the string hangs from
    final Offset peg = Offset(cx, 12);
    canvas.drawCircle(peg, 6, _fill(_ink));
    canvas.drawCircle(peg + const Offset(-1.6, -1.6), 2, _fill(Colors.white));
    canvas.drawRRect(_rr(Rect.fromLTWH(cx - 86, 6, 172, 5), 2.5), _fill(_line));

    // pendulum swing, decaying
    final double swingP = _seg(0, 0.85);
    final double angle =
        math.sin(swingP * math.pi * 3.2) * 0.52 * (1 - swingP * 0.72);
    const double stringLen = 34;
    final Offset hole = Offset(
        peg.dx + math.sin(angle) * stringLen, peg.dy + math.cos(angle) * stringLen);
    _dashedLine(canvas, peg, hole, _stroke(_ink, 2), 4, 3);

    canvas.save();
    canvas.translate(hole.dx, hole.dy);
    canvas.rotate(angle * 0.92);
    // tag body: rounded rect with pointed left end
    final Path tag = Path()
      ..moveTo(-16, -8)
      ..lineTo(8, -34)
      ..quadraticBezierTo(14, -38, 22, -38)
      ..lineTo(92, -38)
      ..quadraticBezierTo(102, -38, 102, -28)
      ..lineTo(102, 34)
      ..quadraticBezierTo(102, 44, 92, 44)
      ..lineTo(22, 44)
      ..quadraticBezierTo(14, 44, 8, 40)
      ..lineTo(-16, 14)
      ..quadraticBezierTo(-20, 3, -16, -8)
      ..close();
    _shadow(canvas, const Rect.fromLTWH(-16, -38, 118, 82), 14, 0.12);
    final double glow = _seg(0.42, 0.72);
    if (glow > 0) {
      canvas.drawPath(
          tag,
          Paint()
            ..color = _accent.withValues(alpha: 0.35 * glow)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    }
    canvas.drawPath(
        tag,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color.lerp(Colors.white, _accent, glow * 0.92)!,
              Color.lerp(_accentLight, _accentDark, glow)!,
            ],
          ).createShader(const Rect.fromLTWH(-16, -38, 118, 82)));
    _glossPath(canvas, tag, const Rect.fromLTWH(-16, -38, 118, 82), 0.5);
    canvas.drawPath(tag, _stroke(_accentDark, 2));
    // dashed inner border
    canvas.save();
    canvas.clipPath(tag);
    _dashedLine(canvas, const Offset(16, -29), const Offset(94, -29),
        _stroke(Colors.white.withValues(alpha: 0.75), 1.8), 5, 4);
    _dashedLine(canvas, const Offset(16, 35), const Offset(94, 35),
        _stroke(Colors.white.withValues(alpha: 0.75), 1.8), 5, 4);
    // shine sweep
    final double shine = _seg(0.55, 0.95);
    if (shine > 0 && shine < 1) {
      final double x = _lerp(-30, 130, shine);
      canvas.drawLine(Offset(x, 48), Offset(x + 34, -42),
          _stroke(Colors.white.withValues(alpha: 0.5), 13));
    }
    canvas.restore();
    // hole + ring
    canvas.drawCircle(Offset.zero, 8.5, _fill(const Color(0xFFF4F4F2)));
    canvas.drawCircle(Offset.zero, 8.5, _stroke(_accentDark, 2.4));
    canvas.drawCircle(Offset.zero, 3.4, _stroke(_ink, 2.2));
    // % OFF lights up
    final Color mainText = Color.lerp(_ink, Colors.white, glow)!;
    final double textPop = 1 + 0.16 * math.sin(_seg(0.42, 0.72) * math.pi);
    canvas.save();
    canvas.translate(56, 2);
    canvas.scale(textPop, textPop);
    _text(canvas, '40%', const Offset(0, -27), 34, mainText,
        weight: FontWeight.w900, align: TextAlign.center);
    _text(canvas, 'OFF', const Offset(0, 8), 17, mainText,
        weight: FontWeight.w900, align: TextAlign.center, spacing: 4);
    canvas.restore();
    _text(canvas, 'today only', const Offset(56, 27), 9.5,
        Color.lerp(_gray, Colors.white.withValues(alpha: 0.9), glow)!,
        weight: FontWeight.w700, align: TextAlign.center);
    canvas.restore();

    _confetti(canvas, Offset(cx + 34, 58), _seg(0.58, 0.98), n: 12, spread: 82);
    // sparkles once lit
    _burst(canvas, Offset(cx + 86, 46), _seg(0.6, 0.92), _accent, 6, 24);
    _burst(canvas, Offset(cx - 82, 78), _seg(0.68, 1), _accent, 5, 20);
    for (int i = 0; i < 4; i++) {
      final double p = _seg(0.5 + i * 0.09, 0.9);
      if (p <= 0) continue;
      _star(canvas, Offset(cx - 104 + i * 66.0, 30 + (i % 2) * 72.0),
          5 * math.sin(p * math.pi), _accent);
    }
    // old / new price chips at sides
    final Rect oldChip = Rect.fromLTWH(cx - 152, 92, 62, 28);
    _premiumCard(canvas, oldChip, 14, shadowAlpha: 0.09);
    _text(canvas, '\$100', Offset(oldChip.center.dx, oldChip.top + 7), 13, _gray,
        weight: FontWeight.w800, align: TextAlign.center);
    final double strike = _easeOut(_seg(0.45, 0.65));
    canvas.drawLine(Offset(oldChip.left + 10, oldChip.center.dy + 5),
        Offset(oldChip.left + 10 + 42 * strike, oldChip.center.dy - 5),
        _stroke(const Color(0xFFEF4444), 2.6));
    final double newPop = _easeOutBack(_seg(0.6, 0.82));
    if (newPop > 0) {
      canvas.save();
      canvas.translate(cx + 120, 106);
      canvas.scale(newPop, newPop);
      final Rect chip = Rect.fromCenter(center: Offset.zero, width: 64, height: 30);
      _premiumPill(canvas, chip, 15,
          const <Color>[Color(0xFF3F3F46), _ink, Color(0xFF000000)]);
      _text(canvas, '\$60', const Offset(0, -9), 15, Colors.white,
          weight: FontWeight.w900, align: TextAlign.center);
      canvas.restore();
    }
  }

  // --------------------------------------------------------- 7 priceDrop
  void _watch(Canvas canvas, Offset c, double s, double tick) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(s, s);
    // strap top + bottom with holes (stitched leather gradient)
    for (final double dir in <double>[-1, 1]) {
      final Rect strap = Rect.fromCenter(
          center: Offset(0, dir * 44), width: 34, height: 34);
      canvas.drawRRect(
          _rr(strap, 9),
          _grad(strap, const <Color>[
            Color(0xFF45454E),
            _ink,
            Color(0xFF000000),
          ], begin: Alignment.centerLeft, end: Alignment.centerRight));
      _gloss(canvas, strap, 9, 0.30);
      canvas.drawRRect(_rr(strap, 9), _stroke(Colors.black, 1.4));
      for (int i = 0; i < 3; i++) {
        canvas.drawCircle(Offset(0, dir * (34 + i * 10.0)), 2.4,
            _fill(Colors.white.withValues(alpha: 0.55)));
      }
      canvas.drawLine(Offset(-13, dir * 30), Offset(-13, dir * 58),
          _stroke(_accent.withValues(alpha: 0.8), 1.8));
      canvas.drawLine(Offset(13, dir * 30), Offset(13, dir * 58),
          _stroke(_accent.withValues(alpha: 0.8), 1.8));
    }
    // case + crown + side button
    final Rect watchCase =
        Rect.fromCenter(center: Offset.zero, width: 66, height: 76);
    _shadow(canvas, watchCase, 20, 0.18);
    canvas.drawRRect(
        _rr(watchCase, 20),
        _grad(watchCase, const <Color>[
          Color(0xFF52525B),
          Color(0xFF2A2A2A),
          Color(0xFF09090B),
        ]));
    _gloss(canvas, watchCase, 20, 0.42);
    canvas.drawRRect(_rr(Rect.fromCenter(center: Offset.zero, width: 66, height: 76), 20),
        _stroke(Colors.black, 1.6));
    canvas.drawRRect(_rr(const Rect.fromLTWH(33, -14, 7, 16), 3), _fill(_accent));
    canvas.drawRRect(_rr(const Rect.fromLTWH(33, 8, 6, 22), 3), _fill(_gray));
    // face
    final Rect face = Rect.fromCenter(center: Offset.zero, width: 54, height: 64);
    canvas.drawRRect(
        _rr(face, 16),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF1F2937), Colors.black],
          ).createShader(face));
    // activity rings
    canvas.drawArc(Rect.fromCenter(center: const Offset(0, -12), width: 34, height: 34),
        -math.pi / 2, math.pi * 1.5, false, _stroke(_accent, 4.4));
    canvas.drawArc(Rect.fromCenter(center: const Offset(0, -12), width: 23, height: 23),
        -math.pi / 2, math.pi * 1.15, false, _stroke(_green, 4));
    canvas.drawArc(Rect.fromCenter(center: const Offset(0, -12), width: 12, height: 12),
        -math.pi / 2, math.pi * 0.8, false, _stroke(_blue, 3.6));
    _text(canvas, '10:09', const Offset(0, 12), 15, Colors.white,
        weight: FontWeight.w900, align: TextAlign.center);
    _text(canvas, 'TUE 26', const Offset(0, 28), 7.5, _accent,
        weight: FontWeight.w800, align: TextAlign.center, spacing: 1.2);
    // glass shine
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-24, -30, 13, 46), const Radius.circular(6)),
        _fill(Colors.white.withValues(alpha: 0.14)));
    canvas.restore();
  }

  void _priceDrop(Canvas canvas, double w, double h) {
    final double cx = w / 2;
    _ambient(canvas, Offset(cx - 78, 64), 92, _blue, 0.10);
    _ambient(canvas, Offset(cx + 82, 70), 84, _accent, 0.12);
    final Rect card = Rect.fromCenter(center: Offset(cx, 64), width: 272, height: 112);
    _premiumCard(canvas, card, 18);
    final Rect tile = Rect.fromLTWH(card.left + 12, card.top + 10, 92, 92);
    canvas.drawRRect(
        _rr(tile, 14),
        _grad(tile, const <Color>[
          Color(0xFFFFFFFF),
          Color(0xFFF3F4F6),
          Color(0xFFE2E6EC),
        ]));
    _gloss(canvas, tile, 14, 0.42);
    final double watchIn = _easeOutBack(_seg(0, 0.26));
    canvas.save();
    canvas.translate(card.left + 58, card.center.dy);
    canvas.scale(0.8 + 0.2 * watchIn, 0.8 + 0.2 * watchIn);
    canvas.translate(-(card.left + 58), -card.center.dy);
    _watch(canvas, Offset(card.left + 58, card.center.dy), 0.82, t);
    canvas.restore();

    _text(canvas, 'Pulse Watch S2', Offset(card.left + 118, card.top + 14), 15, _ink,
        weight: FontWeight.w900);
    _text(canvas, 'Price alert on', Offset(card.left + 118, card.top + 34), 10.5, _gray,
        weight: FontWeight.w600);
    // bell icon
    final Offset bell = Offset(card.right - 24, card.top + 22);
    final double ring = math.sin(_seg(0.3, 0.7) * math.pi * 6) * 0.22 * (1 - _seg(0.3, 0.7));
    canvas.save();
    canvas.translate(bell.dx, bell.dy - 8);
    canvas.rotate(ring);
    canvas.translate(-bell.dx, -(bell.dy - 8));
    final Path bellPath = Path()
      ..moveTo(bell.dx - 8, bell.dy + 7)
      ..quadraticBezierTo(bell.dx - 8, bell.dy - 9, bell.dx, bell.dy - 10)
      ..quadraticBezierTo(bell.dx + 8, bell.dy - 9, bell.dx + 8, bell.dy + 7)
      ..close();
    _ambient(canvas, bell, 22, _accent, 0.28);
    canvas.drawPath(
        bellPath,
        _grad(Rect.fromLTWH(bell.dx - 9, bell.dy - 11, 18, 20),
            <Color>[Color(0xFFFDBA74), _accent, _accentDark]));
    _glossPath(canvas, bellPath,
        Rect.fromLTWH(bell.dx - 9, bell.dy - 11, 18, 20), 0.55);
    canvas.drawCircle(Offset(bell.dx, bell.dy + 11), 3.2, _fill(_ink));
    canvas.restore();

    // old price, strike draws across
    final Offset oldPos = Offset(card.left + 118, card.top + 52);
    _text(canvas, '\$249', oldPos, 19, _gray, weight: FontWeight.w800);
    final double strike = _easeOut(_seg(0.34, 0.56));
    if (strike > 0) {
      canvas.drawLine(Offset(oldPos.dx - 3, oldPos.dy + 15),
          Offset(oldPos.dx - 3 + 62 * strike, oldPos.dy + 3),
          _stroke(const Color(0xFFEF4444), 3.4));
    }
    // new price drops in with bounce
    final double dropP = _seg(0.52, 0.86);
    if (dropP > 0) {
      final double y = _lerp(-44, 0, _bounce(dropP));
      final double squash = dropP > 0.72 && dropP < 0.92
          ? 1 - 0.14 * math.sin((dropP - 0.72) / 0.2 * math.pi)
          : 1;
      canvas.save();
      canvas.translate(card.left + 118, card.top + 78 + y);
      canvas.scale(2 - squash > 1.1 ? 1.1 : 2 - squash, squash);
      _text(canvas, '\$199', Offset.zero, 30, _accentDark, weight: FontWeight.w900);
      canvas.restore();
      if (dropP > 0.75) {
        _burst(canvas, Offset(card.left + 150, card.top + 92), _seg(0.78, 1), _accent, 6, 26);
      }
    }
    // -20% badge pops rotated
    final double badge = _easeOutBack(_seg(0.72, 0.92));
    if (badge > 0) {
      canvas.save();
      canvas.translate(card.right - 42, card.bottom - 24);
      canvas.rotate(-0.16);
      canvas.scale(badge, badge);
      final Rect chip = Rect.fromCenter(center: Offset.zero, width: 66, height: 30);
      _premiumPill(canvas, chip, 15,
          const <Color>[Color(0xFF4ADE80), _green, Color(0xFF15803D)]);
      canvas.drawRRect(_rr(chip, 15), _stroke(Colors.white, 2.2));
      _text(canvas, '-20%', const Offset(0, -9), 15, Colors.white,
          weight: FontWeight.w900, align: TextAlign.center);
      canvas.restore();
    }
    _sparkles(canvas, Offset(card.left + 150, card.top + 86),
        _seg(0.74, 1), _accent, n: 6, radius: 46, seed: 0.55);
    // down arrow trail
    final double arrowP = _seg(0.42, 0.66);
    if (arrowP > 0) {
      final Offset a = Offset(card.left + 196, card.top + 50);
      final Offset b = Offset(card.left + 196, card.top + 50 + 30 * _easeOut(arrowP));
      canvas.drawLine(a, b, _stroke(_green, 3.4));
      canvas.drawLine(b, b + const Offset(-6, -8), _stroke(_green, 3.4));
      canvas.drawLine(b, b + const Offset(6, -8), _stroke(_green, 3.4));
    }
  }

  // -------------------------------------------------------- 8 clipCoupon
  void _scissors(Canvas canvas, Offset c, double s, double snip, double angle) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    canvas.scale(s, s);
    final double open = _lerp(0.42, 0.05, snip);
    for (final double dir in <double>[-1, 1]) {
      canvas.save();
      canvas.rotate(dir * open);
      // blade
      final Path blade = Path()
        ..moveTo(0, 0)
        ..lineTo(34, dir * 3)
        ..lineTo(38, dir * 0.5)
        ..lineTo(2, dir * -3.4)
        ..close();
      canvas.drawPath(
          blade,
          _grad(const Rect.fromLTWH(0, -5, 38, 10), const <Color>[
            Color(0xFFF9FAFB),
            Color(0xFFD1D5DB),
            Color(0xFF9CA3AF),
          ], begin: Alignment.topCenter, end: Alignment.bottomCenter));
      canvas.drawLine(const Offset(3, 0), const Offset(34, 0),
          _stroke(Colors.white.withValues(alpha: 0.85), 1.2));
      canvas.drawPath(blade, _stroke(_gray, 1.2));
      // handle loop
      canvas.drawOval(
          Rect.fromCenter(center: Offset(-16, dir * 9), width: 20, height: 13),
          _stroke(_accent, 4.6));
      canvas.drawLine(Offset(-7, dir * 5), Offset.zero, _stroke(_accent, 4.2));
      canvas.restore();
    }
    canvas.drawCircle(Offset.zero, 3.6, _fill(_ink));
    canvas.drawCircle(Offset.zero, 1.5, _fill(Colors.white));
    canvas.restore();
  }

  void _clipCoupon(Canvas canvas, double w, double h) {
    final double cx = w / 2;
    _ambient(canvas, Offset(cx, 60), 126, _accent, 0.12);
    final double split = _easeOutBack(_seg(0.62, 0.86));
    final double gap = 14 * _clamp01(split);
    final double tiltL = -0.05 * _clamp01(split);
    final double tiltR = 0.07 * _clamp01(split);
    final Rect whole = Rect.fromCenter(center: Offset(cx, 60), width: 262, height: 92);
    final double perfX = whole.left + 176;

    void couponHalf(Rect r, bool leftHalf, double dx, double tilt) {
      canvas.save();
      canvas.translate(r.center.dx + dx, r.center.dy);
      canvas.rotate(tilt);
      canvas.translate(-r.center.dx, -r.center.dy);
      _shadow(canvas, r, 14, 0.12);
      canvas.drawRRect(
          _rr(r, 14),
          _grad(
              r,
              leftHalf
                  ? const <Color>[
                      Colors.white,
                      Color(0xFFFBF8F2),
                      Color(0xFFF0E7D8),
                    ]
                  : const <Color>[
                      Color(0xFF45454E),
                      _ink,
                      Color(0xFF000000),
                    ]));
      _gloss(canvas, r, 14, leftHalf ? 0.38 : 0.34);
      canvas.drawRRect(_rr(r, 14), _stroke(leftHalf ? _line : _ink, 1.5));
      canvas.restore();
    }

    final Rect leftRect = Rect.fromLTWH(whole.left, whole.top, 176, 92);
    final Rect rightRect = Rect.fromLTWH(perfX, whole.top, 86, 92);
    couponHalf(leftRect, true, -gap, tiltL);
    couponHalf(rightRect, false, gap, tiltR);

    // left content
    canvas.save();
    canvas.translate(leftRect.center.dx - gap, leftRect.center.dy);
    canvas.rotate(tiltL);
    canvas.translate(-leftRect.center.dx, -leftRect.center.dy);
    final Offset pctC = Offset(leftRect.left + 30, leftRect.center.dy);
    _ambient(canvas, pctC, 32, _accent, 0.22);
    canvas.drawCircle(
        pctC,
        19,
        _radial(Rect.fromCircle(center: pctC, radius: 19),
            <Color>[Color(0xFFFFF7ED), _accentLight, Color(0xFFFED7AA)],
            center: const Alignment(-0.4, -0.55)));
    canvas.drawCircle(pctC, 19, _stroke(const Color(0xFFFED7AA), 1.4));
    _text(canvas, '%', Offset(leftRect.left + 30, leftRect.center.dy - 11), 21, _accentDark,
        weight: FontWeight.w900, align: TextAlign.center);
    _text(canvas, '\$10 OFF', Offset(leftRect.left + 58, leftRect.top + 16), 21, _ink,
        weight: FontWeight.w900);
    _text(canvas, 'orders over \$50', Offset(leftRect.left + 59, leftRect.top + 42), 11, _gray,
        weight: FontWeight.w600);
    _text(canvas, 'SAVE10', Offset(leftRect.left + 59, leftRect.top + 60), 11, _accentDark,
        weight: FontWeight.w900, spacing: 2);
    canvas.restore();

    // right stub content
    canvas.save();
    canvas.translate(rightRect.center.dx + gap, rightRect.center.dy);
    canvas.rotate(tiltR);
    canvas.translate(-rightRect.center.dx, -rightRect.center.dy);
    _text(canvas, 'CLIP', Offset(rightRect.center.dx, rightRect.top + 18), 13, Colors.white,
        weight: FontWeight.w900, align: TextAlign.center, spacing: 2);
    // barcode
    double bx = rightRect.left + 16;
    final List<double> bars = <double>[3, 1.6, 4.4, 1.6, 2.6, 5, 1.8, 3.4, 2, 4];
    for (final double bw in bars) {
      canvas.drawRect(Rect.fromLTWH(bx, rightRect.top + 42, bw, 26), _fill(Colors.white));
      bx += bw + 2.4;
    }
    _text(canvas, 'No. 0042', Offset(rightRect.center.dx, rightRect.top + 72), 8.5,
        Colors.white.withValues(alpha: 0.7),
        weight: FontWeight.w700, align: TextAlign.center);
    canvas.restore();

    // perforation dashes + notches (fade as it splits)
    if (split < 0.6) {
      _dashedLine(canvas, Offset(perfX, whole.top + 8), Offset(perfX, whole.bottom - 8),
          _stroke(_gray.withValues(alpha: 1 - split), 2.2), 6, 5);
      canvas.drawCircle(Offset(perfX, whole.top), 8, _fill(const Color(0xFFF4F4F2)));
      canvas.drawCircle(Offset(perfX, whole.bottom), 8, _fill(const Color(0xFFF4F4F2)));
    }

    // scissors travel up the perforation, snipping
    final double travel = _seg(0.16, 0.62);
    if (travel > 0 && travel < 1) {
      final double e = _easeInOut(travel);
      final Offset pos = Offset(perfX + 4, _lerp(whole.bottom + 6, whole.top - 4, e));
      final double snip = (math.sin(travel * math.pi * 9) * 0.5 + 0.5).toDouble();
      _scissors(canvas, pos, 0.92, snip, -math.pi / 2 + 0.18);
      // cut progress: orange dashes behind scissors
      _dashedLine(canvas, Offset(perfX, whole.bottom - 6), Offset(perfX, pos.dy),
          _stroke(_accent, 2.6), 6, 5);
      // paper bits
      for (int i = 0; i < 4; i++) {
        final double p = ((travel * 3 + i / 4) % 1).toDouble();
        canvas.save();
        canvas.translate(pos.dx + 14 + p * 18, pos.dy + p * 22);
        canvas.rotate(p * 4 + i);
        canvas.drawRect(const Rect.fromLTWH(-3, -2, 6, 4),
            _fill(Colors.white.withValues(alpha: 1 - p)));
        canvas.restore();
      }
    }

    // applied stamp
    final double applied = _easeOutBack(_seg(0.80, 0.97));
    if (applied > 0) {
      canvas.save();
      canvas.translate(cx - 58, 112);
      canvas.rotate(-0.06);
      canvas.scale(applied, applied);
      final Rect chip = Rect.fromCenter(center: Offset.zero, width: 132, height: 28);
      _premiumPill(canvas, chip, 14,
          const <Color>[Color(0xFF4ADE80), _green, Color(0xFF15803D)]);
      _text(canvas, '✓  Coupon applied', const Offset(0, -8), 12, Colors.white,
          weight: FontWeight.w800, align: TextAlign.center);
      canvas.restore();
      _burst(canvas, Offset(cx + 34, 112), _seg(0.84, 1), _green, 6, 24);
      _confetti(canvas, Offset(cx - 20, 104), _seg(0.82, 1), n: 12, spread: 72);
      _sparkles(canvas, Offset(cx - 58, 108), _seg(0.82, 1), _green,
          n: 6, radius: 58, seed: 0.8);
    }
  }

  // ---------------------------------------------------- 9 paymentSuccess
  void _paymentSuccess(Canvas canvas, double w, double h) {
    final double cx = w / 2;
    _ambient(canvas, Offset(cx - 34, 62), 116, _accent, 0.14);
    _ambient(canvas, Offset(cx + 112, 84), 66, _green, 0.12);
    // card slides in from left, settles with slight tilt
    final double slide = _spring(_seg(0.02, 0.46));
    final double cardX = _lerp(cx - 240, cx - 34, _clamp01(slide));
    final double tilt = _lerp(-0.14, -0.045, _clamp01(slide)) +
        math.sin(_seg(0.4, 0.8) * math.pi) * 0.02;
    final Rect card = Rect.fromCenter(center: Offset(cardX, 62), width: 208, height: 104);
    canvas.save();
    canvas.translate(card.center.dx, card.center.dy);
    canvas.rotate(tilt);
    canvas.translate(-card.center.dx, -card.center.dy);
    _shadow(canvas, card, 18, 0.16);
    canvas.drawRRect(
        _rr(card, 18),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF2B2B2B), _ink, Color(0xFF3A2410)],
          ).createShader(card));
    _gloss(canvas, card, 18, 0.30);
    canvas.drawRRect(_rr(card, 18), _stroke(Colors.black, 1.4));
    canvas.drawRRect(_rr(card.deflate(1.2), 17),
        _stroke(Colors.white.withValues(alpha: 0.22), 0.9));
    // orange glow blob + rings decoration
    canvas.save();
    canvas.clipRRect(_rr(card, 18));
    canvas.drawCircle(Offset(card.right - 18, card.top + 8), 52,
        _fill(_accent.withValues(alpha: 0.85)));
    canvas.drawCircle(Offset(card.right - 18, card.top + 8), 36,
        _fill(_accentDark.withValues(alpha: 0.65)));
    canvas.drawCircle(Offset(card.left + 22, card.bottom + 18), 44,
        _stroke(Colors.white.withValues(alpha: 0.14), 10));
    // shine sweep after landing
    final double shine = _seg(0.42, 0.78);
    if (shine > 0 && shine < 1) {
      final double x = _lerp(card.left - 40, card.right + 40, shine);
      canvas.drawLine(Offset(x, card.bottom + 8), Offset(x + 44, card.top - 8),
          _stroke(Colors.white.withValues(alpha: 0.28), 18));
    }
    canvas.restore();
    _text(canvas, 'VISA', Offset(card.right - 16, card.top + 12), 16, Colors.white,
        weight: FontWeight.w900, align: TextAlign.right, spacing: 1.4);
    // chip
    final Rect chip = Rect.fromLTWH(card.left + 18, card.top + 18, 34, 26);
    _shadow(canvas, chip, 6, 0.18);
    canvas.drawRRect(
        _rr(chip, 6),
        _grad(chip, const <Color>[
          Color(0xFFFFE9B0),
          Color(0xFFF5C86B),
          Color(0xFFD9A441),
        ]));
    _gloss(canvas, chip, 6, 0.55);
    canvas.drawRRect(_rr(chip, 6), _stroke(const Color(0xFFC99A3C), 1.4));
    canvas.drawLine(Offset(chip.left, chip.center.dy), Offset(chip.right, chip.center.dy),
        _stroke(const Color(0xFFC99A3C), 1.4));
    canvas.drawLine(Offset(chip.center.dx, chip.top), Offset(chip.center.dx, chip.bottom),
        _stroke(const Color(0xFFC99A3C), 1.4));
    canvas.drawRRect(_rr(Rect.fromCenter(center: chip.center, width: 14, height: 12), 3),
        _stroke(const Color(0xFFC99A3C), 1.4));
    // contactless waves
    for (int i = 0; i < 3; i++) {
      canvas.drawArc(
          Rect.fromCenter(
              center: Offset(card.left + 66, card.top + 31),
              width: 12 + i * 10.0,
              height: 12 + i * 10.0),
          -0.9, 1.8, false, _stroke(Colors.white.withValues(alpha: 0.85), 2.4));
    }
    _text(canvas, '••••  ••••  ••••  4242', Offset(card.left + 18, card.top + 56), 14,
        Colors.white,
        weight: FontWeight.w700, spacing: 1);
    _text(canvas, 'PARTH', Offset(card.left + 18, card.top + 80), 10,
        Colors.white.withValues(alpha: 0.75),
        weight: FontWeight.w700, spacing: 1.6);
    _text(canvas, '12/28', Offset(card.right - 18, card.top + 80), 10,
        Colors.white.withValues(alpha: 0.75),
        weight: FontWeight.w700, align: TextAlign.right);
    canvas.restore();

    // amount counts up
    final double amtP = _easeOut(_seg(0.36, 0.72));
    final int amt = (129 * amtP).round();
    _text(canvas, '\$$amt', Offset(cx + 112, 30), 30, _ink,
        weight: FontWeight.w900, align: TextAlign.center);
    _text(canvas, 'paid', Offset(cx + 112, 64), 11, _gray,
        weight: FontWeight.w700, align: TextAlign.center);

    // check draws itself inside a circle
    final Offset cc = Offset(cx + 112, 98);
    final double circleP = _easeInOut(_seg(0.58, 0.84));
    if (circleP > 0) {
      _ambient(canvas, cc, 42, _green, 0.22 * circleP);
      canvas.drawCircle(
          cc,
          21,
          _radial(Rect.fromCircle(center: cc, radius: 21), <Color>[
            Colors.white.withValues(alpha: circleP),
            _greenLight.withValues(alpha: circleP),
          ], center: const Alignment(-0.4, -0.55)));
      canvas.drawArc(Rect.fromCircle(center: cc, radius: 21), -math.pi / 2,
          math.pi * 2 * circleP, false, _stroke(_green, 4.2));
    }
    final double tickP = _easeOut(_seg(0.80, 0.97));
    if (tickP > 0) {
      final Path tick = Path()
        ..moveTo(cc.dx - 10, cc.dy + 1)
        ..lineTo(cc.dx - 3, cc.dy + 8)
        ..lineTo(cc.dx + 11, cc.dy - 8);
      for (final metric in tick.computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * tickP),
            _stroke(_green, 4.6));
      }
      _burst(canvas, cc, _seg(0.86, 1), _green, 7, 34);
      _confetti(canvas, cc, _seg(0.84, 1), n: 16, spread: 62);
      _sparkles(canvas, cc, _seg(0.82, 1), _green, n: 7, radius: 42, seed: 0.1);
    }
  }

  // ------------------------------------------------------- 10 easyReturns
  void _easyReturns(Canvas canvas, double w, double h) {
    final double cx = w / 2;
    _ambient(canvas, Offset(cx + 108, 72), 84, _accent, 0.12);
    _ambient(canvas, Offset(cx - 96, 72), 72, _blue, 0.08);
    // store (right)
    final Rect store = Rect.fromLTWH(cx + 62, 40, 92, 74);
    _premiumCard(canvas, store, 8, shadowAlpha: 0.10);
    // awning stripes
    canvas.save();
    canvas.clipRRect(_rr(Rect.fromLTWH(store.left - 4, store.top - 14, 100, 24), 8));
    for (int i = 0; i < 6; i++) {
      final Rect stripe =
          Rect.fromLTWH(store.left - 4 + i * 17.0, store.top - 14, 17, 24);
      canvas.drawRect(
          stripe,
          _grad(
              stripe,
              i.isEven
                  ? <Color>[Color(0xFFFB923C), _accentDark]
                  : const <Color>[Colors.white, Color(0xFFE9E2D6)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter));
    }
    canvas.restore();
    for (int i = 0; i < 6; i++) {
      canvas.drawArc(
          Rect.fromCenter(
              center: Offset(store.left + 4 + i * 17.0, store.top + 10), width: 17, height: 12),
          0, math.pi, false, _stroke(_accentDark, 1.6));
    }
    _text(canvas, 'STORE', Offset(store.center.dx, store.top + 16), 12, _ink,
        weight: FontWeight.w900, align: TextAlign.center, spacing: 2.4);
    // door + window
    final Rect shopGlass = Rect.fromLTWH(store.left + 12, store.top + 36, 30, 38);
    canvas.drawRRect(
        _rr(shopGlass, 4),
        _grad(shopGlass, const <Color>[
          Color(0xFFEFF6FF),
          Color(0xFFBFDBFE),
          Color(0xFF60A5FA),
        ]));
    _gloss(canvas, shopGlass, 4, 0.55);
    canvas.drawLine(Offset(store.left + 27, store.top + 36), Offset(store.left + 27, store.bottom),
        _stroke(Colors.white, 2.4));
    final Rect shopDoor = Rect.fromLTWH(store.right - 36, store.top + 36, 26, 38);
    canvas.drawRRect(
        _rr(shopDoor, 4),
        _grad(shopDoor, const <Color>[
          Color(0xFF45454E),
          _ink,
          Color(0xFF000000),
        ]));
    _gloss(canvas, shopDoor, 4, 0.32);
    canvas.drawCircle(Offset(store.right - 30, store.top + 56), 3, _fill(_accent));
    canvas.drawRRect(_rr(Rect.fromLTWH(cx + 46, 112, 124, 8), 4),
        _fill(const Color(0xFFE7DFD2)));

    // home doorstep (left)
    canvas.drawRRect(_rr(Rect.fromLTWH(cx - 156, 112, 104, 8), 4),
        _fill(const Color(0xFFE7DFD2)));
    final Rect homeDoor = Rect.fromLTWH(cx - 148, 52, 40, 62);
    _shadow(canvas, homeDoor, 6, 0.13);
    canvas.drawRRect(
        _rr(homeDoor, 6),
        _grad(homeDoor, const <Color>[
          Color(0xFF45454E),
          _ink,
          Color(0xFF000000),
        ]));
    _gloss(canvas, homeDoor, 6, 0.32);
    final Rect homeGlass =
        Rect.fromLTWH(homeDoor.left + 6, homeDoor.top + 7, 28, 22);
    canvas.drawRRect(
        _rr(homeGlass, 4),
        _grad(homeGlass, const <Color>[
          Color(0xFFEFF6FF),
          Color(0xFFBFDBFE),
          Color(0xFF60A5FA),
        ]));
    _gloss(canvas, homeGlass, 4, 0.55);
    canvas.drawCircle(Offset(homeDoor.right - 8, homeDoor.center.dy + 10), 3.2, _fill(_accent));
    _text(canvas, 'You', Offset(homeDoor.center.dx, 118), 9.5, _gray,
        weight: FontWeight.w700, align: TextAlign.center);

    // dashed return arc path
    final Offset from = Offset(cx - 76, 92);
    final Offset to = Offset(store.left + 22, 78);
    final Path arc = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(cx - 6, 2, to.dx, to.dy);
    _dashedLinePath(
        canvas,
        arc,
        Paint()
          ..color = _accent.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    _dashedLinePath(canvas, arc, _stroke(_accent.withValues(alpha: 0.75), 2.6));
    // arrowhead at store end
    final double arrowIn = _easeOutBack(_seg(0.55, 0.72));
    if (arrowIn > 0) {
      canvas.save();
      canvas.translate(to.dx + 8, to.dy - 4);
      canvas.rotate(0.9);
      canvas.scale(arrowIn, arrowIn);
      final Path head = Path()
        ..moveTo(0, -9)
        ..lineTo(7, 5)
        ..lineTo(-7, 5)
        ..close();
      canvas.drawPath(head, _fill(_accent));
      canvas.restore();
    }

    // box arcs back along the path, rotating, then lands in store window
    final double fly = _seg(0.12, 0.66);
    final double e = _easeInOut(fly);
    Offset boxPos = from;
    for (final metric in arc.computeMetrics()) {
      final tangent = metric.getTangentForOffset(metric.length * e);
      if (tangent != null) boxPos = tangent.position;
    }
    final double land = _seg(0.66, 0.84);
    final double squash =
        land > 0 && land < 1 ? 1 - 0.22 * math.sin(land * math.pi) : 1;
    if (fly > 0 && fly < 1) {
      for (int i = 1; i <= 4; i++) {
        final double q = _clamp01(e - i * 0.08);
        for (final metric in arc.computeMetrics()) {
          final tangent = metric.getTangentForOffset(metric.length * q);
          if (tangent != null) {
            canvas.drawCircle(tangent.position, 3 - i * 0.45,
                _fill(_accent.withValues(alpha: 0.4 - i * 0.08)));
          }
        }
      }
    }
    canvas.save();
    canvas.translate(boxPos.dx, boxPos.dy);
    canvas.rotate(math.sin(e * math.pi) * -0.28);
    canvas.translate(-boxPos.dx, -boxPos.dy);
    _box(canvas, boxPos, 50, 40, squash: squash);
    canvas.restore();
    // return label on box route
    _text(canvas, '30-day returns', Offset(cx - 6, 12), 11, _gray,
        weight: FontWeight.w800, align: TextAlign.center);

    _sparkles(canvas, Offset(store.center.dx, store.top + 18),
        _seg(0.70, 0.98), _accent, n: 6, radius: 52, seed: 0.6);
    _confetti(canvas, Offset(store.center.dx, 62), _seg(0.74, 1),
        n: 12, spread: 60);
    _check(canvas, Offset(store.right - 4, store.top - 16), 13, _seg(0.72, 0.88), _green);

    // refund pill slides up
    final double refund = _easeOutBack(_seg(0.78, 0.97));
    if (refund > 0) {
      final double y = _lerp(26, 0, _clamp01(refund));
      canvas.save();
      canvas.translate(cx - 66, 104 + y);
      canvas.scale(refund, refund);
      final Rect pill = Rect.fromCenter(center: Offset.zero, width: 142, height: 32);
      _premiumPill(canvas, pill, 16,
          const <Color>[Color(0xFF3F3F46), _ink, Color(0xFF000000)]);
      canvas.drawCircle(
          const Offset(-52, 0),
          10,
          _radial(Rect.fromCircle(center: const Offset(-52, 0), radius: 10),
              const <Color>[Color(0xFF4ADE80), Color(0xFF15803D)],
              center: const Alignment(-0.45, -0.55)));
      _text(canvas, '\$', const Offset(-52, -8), 13, Colors.white,
          weight: FontWeight.w900, align: TextAlign.center);
      _text(canvas, 'Refund  \$79', const Offset(12, -8), 13.5, Colors.white,
          weight: FontWeight.w900, align: TextAlign.center);
      canvas.restore();
    }
  }

  void _dashedLinePath(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        final double end = math.min(d + 6, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d = end + 5;
      }
    }
  }
}
