import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Premium healthcare micro-scenes: layered gradients, gloss, soft
/// depth shadows, glow and drifting particles over detailed vectors.
///
/// The host draws the black header and the status pill in the bottom
/// 34 logical pixels, so every scene keeps its artwork above that strip.
/// Canvas is expected to be roughly 340 x 168. [t] runs from 0 to 1.
class MicroHealthcarePainter extends CustomPainter {
  MicroHealthcarePainter(this.scene, this.t,
      {this.accent, this.dark = false, this.lite = false});

  final int scene;
  final double t;

  /// Optional scene-accent override (host `color:`); null keeps the
  /// signature healthcare orange. Teal/red medical semantics stay.
  final Color? accent;

  /// Dark-theme stage: background wash dims to a warm pearl so the
  /// card sits inside the deep host frame without glaring.
  final bool dark;

  /// Lite quality: fewer drifting particles and fewer
  /// blurred shadow layers. Scene, timing and colours
  /// are unchanged.
  final bool lite;

  Color get _accent => accent ?? orange;
  Color get _accentDark =>
      accent == null ? orangeDark : Color.lerp(accent, Colors.black, 0.18)!;
  Color get _accentDeep =>
      accent == null ? orangeDeep : Color.lerp(accent, Colors.black, 0.34)!;
  Color get _accentSoft =>
      accent == null ? peach : Color.lerp(accent, Colors.white, 0.84)!;

  static const Color orange = Color(0xFFF97316);
  static const Color orangeDark = Color(0xFFEA580C);
  static const Color orangeDeep = Color(0xFFC2410C);
  static const Color amber = Color(0xFFF59E0B);
  static const Color peach = Color(0xFFFFEDD5);
  static const Color cream = Color(0xFFFFFBF5);
  static const Color ink = Color(0xFF171717);
  static const Color slate = Color(0xFF475569);
  static const Color muted = Color(0xFF94A3B8);
  static const Color lineGrey = Color(0xFFE2E8F0);
  static const Color teal = Color(0xFF0D9488);
  static const Color mint = Color(0xFFCCFBF1);
  static const Color green = Color(0xFF16A34A);
  static const Color red = Color(0xFFEF4444);
  static const Color rose = Color(0xFFFB7185);
  static const Color skin = Color(0xFFF2C29B);
  static const Color hair = Color(0xFF292524);
  static const Color silver = Color(0xFFCBD5E1);
  static const Color silverLight = Color(0xFFF1F5F9);

  double clamp01(double value) {
    return value.clamp(0.0, 1.0).toDouble();
  }

  double seg(double a, double b) {
    if (b <= a) {
      return t >= b ? 1.0 : 0.0;
    }
    return clamp01((t - a) / (b - a));
  }

  double easeOut(double x) {
    final double v = clamp01(x);
    return 1.0 - pow(1.0 - v, 3.0).toDouble();
  }

  double easeInOut(double x) {
    final double v = clamp01(x);
    return v * v * (3.0 - 2.0 * v);
  }

  double easeBack(double x) {
    final double v = clamp01(x);
    const double c = 1.70158;
    final double u = v - 1.0;
    return 1.0 + (c + 1.0) * u * u * u + c * u * u;
  }

  /// Damped-spring easing: overshoots slightly, then settles.
  double spring(double x) {
    final double v = clamp01(x);
    if (v <= 0.0) {
      return 0.0;
    }
    if (v >= 1.0) {
      return 1.0;
    }
    return 1.0 - exp(-5.2 * v) * cos(v * pi * 2.6);
  }

  double lerp(double a, double b, double x) {
    return a + (b - a) * clamp01(x);
  }

  double pulse(double speed, double phase) {
    return 0.5 + 0.5 * sin((t * speed + phase) * pi * 2.0);
  }

  RRect rr(Rect rect, double radius) {
    return RRect.fromRectAndRadius(rect, Radius.circular(radius));
  }

  Paint fill(Color color) {
    return Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
  }

  Paint stroke(Color color, double width) {
    return Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
  }

  Paint gradient(Rect rect, List<Color> colors, bool vertical) {
    return Paint()
      ..shader = LinearGradient(
        begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
        end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
        colors: colors,
      ).createShader(rect)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
  }

  Paint diagGradient(Rect rect, List<Color> colors) {
    return Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(rect)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
  }

  Paint radialPaint(Rect rect, List<Color> colors) {
    return Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.45),
        radius: 1.05,
        colors: colors,
      ).createShader(rect)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
  }

  Paint blurred(Color color, double sigma) {
    return fill(color)..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
  }

  /// Soft coloured halo fading to transparent.
  void radialGlow(Canvas canvas, Offset center, double radius, Color color, double alpha) {
    final Rect rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[color.withValues(alpha: alpha), color.withValues(alpha: 0.0)],
        ).createShader(rect)
        ..isAntiAlias = true,
    );
  }

  /// Diagonal glass sheen clipped to a rounded rect.
  void gloss(Canvas canvas, Rect rect, double radius, double alpha) {
    canvas.save();
    canvas.clipRRect(rr(rect, radius));
    final Path sheen = Path();
    sheen.moveTo(rect.left + rect.width * 0.08, rect.bottom);
    sheen.lineTo(rect.left + rect.width * 0.52, rect.top);
    sheen.lineTo(rect.left + rect.width * 0.78, rect.top);
    sheen.lineTo(rect.left + rect.width * 0.34, rect.bottom);
    sheen.close();
    canvas.drawPath(sheen, fill(Colors.white.withValues(alpha: alpha)));
    final Path thin = Path();
    thin.moveTo(rect.left + rect.width * 0.84, rect.bottom);
    thin.lineTo(rect.left + rect.width * 1.02, rect.top);
    thin.lineTo(rect.left + rect.width * 1.10, rect.top);
    thin.lineTo(rect.left + rect.width * 0.92, rect.bottom);
    thin.close();
    canvas.drawPath(thin, fill(Colors.white.withValues(alpha: alpha * 0.55)));
    canvas.drawRRect(
      rr(Rect.fromLTWH(rect.left + 5, rect.top + 4, rect.width - 10, rect.height * 0.22), radius),
      fill(Colors.white.withValues(alpha: alpha * 0.8)),
    );
    canvas.restore();
  }

  /// Deterministic drifting motes with a gentle sinusoidal float.
  void particles(
    Canvas canvas,
    Offset center,
    int count,
    double radiusX,
    double radiusY,
    Color color,
    double seed,
  ) {
    if (lite) count = (count / 2).ceil();
    for (int i = 0; i < count; i++) {
      final double a = seed + i * 2.39996;
      final double drift = sin(t * pi * 2.0 + i * 1.37 + seed) * 4.0;
      final double rise = cos(t * pi * 1.6 + i * 0.91) * 3.0;
      final Offset at = Offset(
        center.dx + cos(a) * radiusX * (0.45 + (i % 4) * 0.18) + drift,
        center.dy + sin(a) * radiusY * (0.45 + (i % 3) * 0.24) + rise,
      );
      final double twinkle = 0.35 + 0.65 * pulse(1.4, i * 0.17 + seed);
      final double r = 1.1 + (i % 3) * 0.7;
      circle(canvas, at, r * 2.6, color.withValues(alpha: 0.10 * twinkle));
      circle(canvas, at, r, color.withValues(alpha: 0.55 * twinkle));
      circle(canvas, at, r * 0.45, Colors.white.withValues(alpha: 0.75 * twinkle));
    }
  }

  /// Glossy sphere: radial shading, specular dot and rim light.
  void orb(Canvas canvas, Offset center, double radius, List<Color> colors) {
    final Rect rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(center + Offset(0, radius * 0.16), radius * 0.94,
        blurred(ink.withValues(alpha: 0.16), radius * 0.28));
    canvas.drawCircle(center, radius, radialPaint(rect, colors));
    canvas.drawArc(rect.deflate(radius * 0.10), pi * 0.55, pi * 0.85, false,
        stroke(Colors.white.withValues(alpha: 0.35), radius * 0.10));
    circle(canvas, center + Offset(-radius * 0.34, -radius * 0.40),
        radius * 0.24, Colors.white.withValues(alpha: 0.85));
    circle(canvas, center + Offset(radius * 0.30, radius * 0.42),
        radius * 0.12, Colors.white.withValues(alpha: 0.28));
  }

  void txt(
    Canvas canvas,
    String value,
    Offset at,
    double size,
    Color color, {
    FontWeight weight = FontWeight.w700,
    bool center = false,
    bool right = false,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: weight,
          letterSpacing: 0.2,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    );
    painter.layout();
    double dx = at.dx;
    if (center) {
      dx = at.dx - painter.width / 2.0;
    }
    if (right) {
      dx = at.dx - painter.width;
    }
    painter.paint(canvas, Offset(dx, at.dy - painter.height / 2.0));
  }

  void shadow(Canvas canvas, Offset center, double rx, double ry, double alpha) {
    final Rect rect = Rect.fromCenter(
      center: center,
      width: rx * 2.0,
      height: ry * 2.0,
    );
    if (!lite) {
      canvas.drawOval(
          rect.inflate(6), blurred(ink.withValues(alpha: alpha * 0.55), 7));
    }
    canvas.drawOval(rect, blurred(ink.withValues(alpha: alpha), 4));
    final Rect soft = Rect.fromCenter(
      center: center,
      width: rx * 1.30,
      height: ry * 1.30,
    );
    canvas.drawOval(soft, blurred(ink.withValues(alpha: alpha * 0.8), 2.5));
  }

  void circle(Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawCircle(center, radius, fill(color));
  }

  void ring(Canvas canvas, Offset center, double radius, Color color, double width) {
    canvas.drawCircle(center, radius, stroke(color, width));
  }

  void line(Canvas canvas, Offset a, Offset b, Color color, double width) {
    canvas.drawLine(a, b, stroke(color, width));
  }

  void card(Canvas canvas, Rect rect, double radius, Color color) {
    canvas.drawRRect(rr(rect.shift(const Offset(0, 7)), radius),
        blurred(ink.withValues(alpha: 0.10), 8));
    canvas.drawRRect(rr(rect.shift(const Offset(0, 3)), radius),
        blurred(ink.withValues(alpha: 0.08), 3.5));
    canvas.drawRRect(
      rr(rect, radius),
      diagGradient(rect, <Color>[Colors.white, color, silverLight]),
    );
    gloss(canvas, rect, radius, 0.10);
    canvas.drawRRect(rr(rect, radius), stroke(Colors.white.withValues(alpha: 0.85), 1.0));
    canvas.drawRRect(rr(rect.deflate(0.7), radius), stroke(lineGrey.withValues(alpha: 0.65), 0.7));
  }

  void sparkle(Canvas canvas, Offset center, double size, Color color, double alpha) {
    final double a = clamp01(alpha);
    radialGlow(canvas, center, size * 2.4, color, 0.28 * a);
    final double waist = size * 0.20;
    final Path star = Path();
    star.moveTo(center.dx, center.dy - size);
    star.quadraticBezierTo(center.dx + waist, center.dy - waist, center.dx + size, center.dy);
    star.quadraticBezierTo(center.dx + waist, center.dy + waist, center.dx, center.dy + size);
    star.quadraticBezierTo(center.dx - waist, center.dy + waist, center.dx - size, center.dy);
    star.quadraticBezierTo(center.dx - waist, center.dy - waist, center.dx, center.dy - size);
    star.close();
    canvas.drawPath(star, fill(color.withValues(alpha: a)));
    canvas.drawCircle(center, size * 0.20, fill(Colors.white.withValues(alpha: a)));
  }

  Path heartPath(Offset center, double size) {
    final Path path = Path();
    path.moveTo(center.dx, center.dy + size * 0.72);
    path.cubicTo(
      center.dx - size * 1.15,
      center.dy + size * 0.05,
      center.dx - size * 0.72,
      center.dy - size * 0.78,
      center.dx - size * 0.34,
      center.dy - size * 0.78,
    );
    path.cubicTo(
      center.dx - size * 0.12,
      center.dy - size * 0.78,
      center.dx,
      center.dy - size * 0.58,
      center.dx,
      center.dy - size * 0.42,
    );
    path.cubicTo(
      center.dx,
      center.dy - size * 0.58,
      center.dx + size * 0.12,
      center.dy - size * 0.78,
      center.dx + size * 0.34,
      center.dy - size * 0.78,
    );
    path.cubicTo(
      center.dx + size * 0.72,
      center.dy - size * 0.78,
      center.dx + size * 1.15,
      center.dy + size * 0.05,
      center.dx,
      center.dy + size * 0.72,
    );
    path.close();
    return path;
  }

  void drawHeart(Canvas canvas, Offset center, double size, Color color) {
    final Path path = heartPath(center, size);
    final Rect bounds = path.getBounds();
    radialGlow(canvas, center, size * 1.85, color, 0.30);
    canvas.drawPath(
      path.shift(const Offset(0, 3.5)),
      blurred(ink.withValues(alpha: 0.18), 4),
    );
    canvas.drawPath(
      path,
      radialPaint(bounds, <Color>[
        const Color(0xFFFFC9D2),
        rose,
        color,
        _accentDeep,
      ]),
    );
    canvas.save();
    canvas.clipPath(path);
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(-size * 0.34, -size * 0.42),
        width: size * 0.85,
        height: size * 0.52,
      ),
      fill(Colors.white.withValues(alpha: 0.38)),
    );
    canvas.drawRect(
      Rect.fromLTWH(bounds.left, center.dy + size * 0.18, bounds.width, bounds.height),
      fill(_accentDeep.withValues(alpha: 0.20)),
    );
    canvas.restore();
    canvas.drawPath(path, stroke(Colors.white.withValues(alpha: 0.45), 1.0));
    final Path shine = Path();
    shine.moveTo(center.dx - size * 0.48, center.dy - size * 0.34);
    shine.quadraticBezierTo(
      center.dx - size * 0.62,
      center.dy - size * 0.05,
      center.dx - size * 0.42,
      center.dy + size * 0.16,
    );
    canvas.drawPath(shine, stroke(Colors.white.withValues(alpha: 0.75), size * 0.13));
  }

  void drawCapsule(
    Canvas canvas,
    Offset center,
    double length,
    double angle,
    Color leftColor,
    Color rightColor,
  ) {
    final double radius = length * 0.24;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final Rect body = Rect.fromCenter(
      center: Offset.zero,
      width: length,
      height: radius * 2.0,
    );
    canvas.drawRRect(
      rr(body.shift(const Offset(0, 3)), radius),
      blurred(ink.withValues(alpha: 0.20), 3),
    );
    canvas.save();
    canvas.clipRRect(rr(body, radius));
    canvas.drawRect(
      Rect.fromLTWH(-length / 2.0, -radius, length / 2.0, radius * 2.0),
      gradient(body, <Color>[leftColor, leftColor.withValues(alpha: 0.82)], true),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, -radius, length / 2.0, radius * 2.0),
      gradient(body, <Color>[Colors.white, rightColor], true),
    );
    canvas.drawRRect(
      rr(Rect.fromLTWH(-length * 0.40, -radius * 0.66, length * 0.68, radius * 0.38), radius * 0.2),
      fill(Colors.white.withValues(alpha: 0.60)),
    );
    canvas.drawRect(
      Rect.fromLTWH(-length / 2.0, radius * 0.42, length, radius * 0.58),
      fill(ink.withValues(alpha: 0.10)),
    );
    circle(canvas, Offset(-length * 0.34, -radius * 0.30), radius * 0.20,
        Colors.white.withValues(alpha: 0.85));
    canvas.restore();
    canvas.drawRRect(rr(body, radius), stroke(ink.withValues(alpha: 0.10), 0.8));
    line(canvas, Offset(0, -radius), Offset(0, radius), ink.withValues(alpha: 0.10), 0.8);
    canvas.restore();
  }

  void drawFootprint(Canvas canvas, Offset center, double angle, Color color, double scale) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.scale(scale, scale);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0.8, 5), width: 12, height: 18),
      blurred(ink.withValues(alpha: 0.14), 2.2),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 3), width: 11, height: 17),
      fill(color),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 11), width: 8, height: 7),
      fill(color),
    );
    circle(canvas, const Offset(-6, -7), 2.5, color);
    circle(canvas, const Offset(-2, -9.5), 2.8, color);
    circle(canvas, const Offset(2.5, -9.5), 2.5, color);
    circle(canvas, const Offset(6.5, -7), 2.1, color);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Rect full = Rect.fromLTWH(0, 0, w, h);
    canvas.drawRect(
      full,
      diagGradient(
          full,
          dark
              ? const <Color>[
                  Color(0xFFF6EBDB),
                  Color(0xFFF0DFC6),
                  Color(0xFFDDEEE4),
                ]
              : const <Color>[
                  Color(0xFFFFFBF5),
                  Color(0xFFFFF3E2),
                  Color(0xFFF0FDF9),
                ]),
    );
    radialGlow(canvas, Offset(w * 0.16, h * 0.10), 150, amber, 0.20);
    radialGlow(canvas, Offset(w * 0.88, h * 0.92), 150, teal, 0.12);
    radialGlow(canvas, Offset(w * 0.62, h * 0.02), 110, rose, 0.10);
    for (int i = 0; i < 9; i++) {
      for (int j = 0; j < 4; j++) {
        final Offset dot = Offset(18.0 + i * 38.0, 14.0 + j * 30.0);
        final double tw = 0.5 + 0.5 * sin(t * pi * 2.0 + i * 0.8 + j * 1.3);
        circle(canvas, dot, 1.1, _accent.withValues(alpha: 0.045 + tw * 0.05));
      }
    }
    particles(canvas, Offset(w / 2.0, h * 0.42), 7, w * 0.46, 52, amber, 1.7);
    switch (scene) {
      case 0:
        sceneHeartBeat(canvas, w, h);
        break;
      case 1:
        scenePillPop(canvas, w, h);
        break;
      case 2:
        sceneDnaSpin(canvas, w, h);
        break;
      case 3:
        sceneSyringeFill(canvas, w, h);
        break;
      case 4:
        sceneTempRise(canvas, w, h);
        break;
      case 5:
        sceneDoctorCall(canvas, w, h);
        break;
      case 6:
        sceneLabSpin(canvas, w, h);
        break;
      case 7:
        sceneCrossBuild(canvas, w, h);
        break;
      case 8:
        sceneBreathBloom(canvas, w, h);
        break;
      case 9:
        sceneStepRing(canvas, w, h);
        break;
      default:
        sceneHeartBeat(canvas, w, h);
        break;
    }
  }

  // 0 ---------------------------------------------------------------------
  void sceneHeartBeat(Canvas canvas, double w, double h) {
    final double intro = easeOut(seg(0.0, 0.16));
    final Rect panel = Rect.fromLTWH(22, 16 + (1.0 - intro) * 8.0, 218, 96);
    card(canvas, panel, 16, Colors.white);
    canvas.save();
    canvas.clipRRect(rr(panel, 16));
    for (int i = 1; i < 11; i++) {
      final double x = panel.left + i * panel.width / 11.0;
      line(canvas, Offset(x, panel.top), Offset(x, panel.bottom), _accentSoft, 1.0);
    }
    for (int i = 1; i < 5; i++) {
      final double y = panel.top + i * panel.height / 5.0;
      line(canvas, Offset(panel.left, y), Offset(panel.right, y), _accentSoft, 1.0);
    }
    for (int i = 1; i < 22; i++) {
      final double x = panel.left + i * panel.width / 22.0;
      line(
        canvas,
        Offset(x, panel.top),
        Offset(x, panel.bottom),
        _accentSoft.withValues(alpha: 0.45),
        0.5,
      );
    }
    canvas.restore();
    txt(canvas, 'ECG', Offset(panel.left + 14, panel.top + 14), 9, muted);
    final double blink = pulse(2.0, 0.0);
    circle(canvas, Offset(panel.right - 42, panel.top + 14), 3.2, red.withValues(alpha: 0.35 + blink * 0.65));
    txt(canvas, 'LIVE', Offset(panel.right - 34, panel.top + 14), 8, slate);
    final double baseY = panel.top + 58;
    final List<Offset> points = <Offset>[
      Offset(panel.left + 12, baseY),
      Offset(panel.left + 34, baseY),
      Offset(panel.left + 44, baseY - 9),
      Offset(panel.left + 54, baseY + 5),
      Offset(panel.left + 64, baseY),
      Offset(panel.left + 78, baseY),
      Offset(panel.left + 86, baseY + 13),
      Offset(panel.left + 96, baseY - 34),
      Offset(panel.left + 106, baseY + 16),
      Offset(panel.left + 114, baseY),
      Offset(panel.left + 136, baseY),
      Offset(panel.left + 146, baseY - 10),
      Offset(panel.left + 156, baseY + 4),
      Offset(panel.left + 166, baseY),
      Offset(panel.left + 180, baseY),
      Offset(panel.left + 188, baseY + 12),
      Offset(panel.left + 197, baseY - 30),
      Offset(panel.left + 206, baseY + 14),
      Offset(panel.left + 213, baseY),
    ];
    final Path ecg = Path();
    ecg.moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      ecg.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(ecg, stroke(_accent.withValues(alpha: 0.16), 7.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5));
    canvas.drawPath(ecg, stroke(_accent.withValues(alpha: 0.14), 5.5));
    final double drawP = easeInOut(seg(0.06, 0.78));
    Offset glowAt = points.first;
    for (final ui.PathMetric metric in ecg.computeMetrics()) {
      final double len = metric.length * drawP;
      final Path part = metric.extractPath(0, len);
      canvas.drawPath(part, stroke(_accentDark.withValues(alpha: 0.35), 4.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2));
      canvas.drawPath(part, stroke(_accent, 2.8));
      canvas.drawPath(part, stroke(Colors.white.withValues(alpha: 0.55), 1.0));
      final ui.Tangent? tangent = metric.getTangentForOffset(len);
      if (tangent != null) {
        glowAt = tangent.position;
      }
      break;
    }
    circle(canvas, glowAt, 10.0, _accent.withValues(alpha: 0.16));
    circle(canvas, glowAt, 6.0, _accent.withValues(alpha: 0.28));
    circle(canvas, glowAt, 3.4, Colors.white);
    circle(canvas, glowAt, 2.2, _accentDark);
    final double beat = 1.0 + 0.13 * pow(pulse(1.2, 0.15), 3.0).toDouble();
    final Offset heartAt = Offset(282, 48);
    circle(canvas, heartAt, 27.0 * beat, _accentSoft.withValues(alpha: 0.75));
    ring(canvas, heartAt, 27.0 * beat, _accent.withValues(alpha: 0.22), 1.2);
    drawHeart(canvas, heartAt, 19.0 * beat, red);
    final int bpm = lerp(58, 72, easeOut(seg(0.12, 0.82))).round();
    txt(canvas, bpm.toString(), const Offset(282, 94), 27, ink, center: true, weight: FontWeight.w900);
    txt(canvas, 'BPM', const Offset(282, 114), 9, _accentDark, center: true, weight: FontWeight.w900);
    txt(canvas, 'Resting', const Offset(282, 126), 8.5, muted, center: true, weight: FontWeight.w600);
    for (int i = 0; i < 2; i++) {
      final double ringP = clamp01((t * 1.25 + i * 0.5) % 1.0);
      ring(canvas, heartAt, lerp(30, 52, ringP),
          red.withValues(alpha: (1.0 - ringP) * 0.28), 1.8);
    }
    gloss(canvas, panel, 16, 0.07);
    particles(canvas, heartAt, 6, 46, 40, rose, 0.4);
    sparkle(canvas, const Offset(248, 24), 4, amber, 0.5 + blink * 0.5);
    sparkle(canvas, const Offset(318, 76), 3.5, _accent, 0.45);
  }

  // 1 ---------------------------------------------------------------------
  void scenePillPop(Canvas canvas, double w, double h) {
    final double intro = easeOut(seg(0.0, 0.15));
    shadow(canvas, const Offset(170, 122), 126, 8, 0.08);
    canvas.save();
    canvas.translate(92, 66 + (1.0 - intro) * 10.0);
    canvas.rotate(-0.07);
    final Rect pack = Rect.fromCenter(center: Offset.zero, width: 128, height: 92);
    canvas.drawRRect(
      rr(pack.shift(const Offset(0, 4)), 14),
      fill(ink.withValues(alpha: 0.10)),
    );
    canvas.drawRRect(
      rr(pack, 14),
      gradient(pack, const <Color>[Color(0xFFF8FAFC), silver, Color(0xFFE2E8F0)], true),
    );
    canvas.drawRRect(rr(pack, 14), stroke(silver, 1.2));
    canvas.drawRRect(
      rr(Rect.fromLTWH(pack.left + 7, pack.top + 7, pack.width - 14, 14), 7),
      fill(Colors.white.withValues(alpha: 0.55)),
    );
    txt(canvas, 'DAILY DOSE', const Offset(0, -35), 7.5, slate, center: true, weight: FontWeight.w900);
    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < 4; col++) {
        final Offset pocket = Offset(-45.0 + col * 30.0, -14.0 + row * 25.0);
        final int index = row * 4 + col;
        final bool emptied = index < 7;
        circle(canvas, pocket + const Offset(0, 1.5), 10.5, ink.withValues(alpha: 0.10));
        canvas.drawCircle(
          pocket,
          10.5,
          gradient(
            Rect.fromCircle(center: pocket, radius: 10.5),
            emptied
                ? const <Color>[Color(0xFFE7E5E4), Color(0xFFD6D3D1)]
                : const <Color>[Colors.white, Color(0xFFE0F2FE)],
            true,
          ),
        );
        ring(canvas, pocket, 10.5, Colors.white.withValues(alpha: 0.9), 1.4);
        ring(canvas, pocket, 8.2, silver.withValues(alpha: 0.55), 0.8);
        if (emptied) {
          line(
            canvas,
            pocket + const Offset(-5, -5),
            pocket + const Offset(5, 5),
            silver.withValues(alpha: 0.65),
            1.0,
          );
          line(
            canvas,
            pocket + const Offset(5, -5),
            pocket + const Offset(-5, 5),
            silver.withValues(alpha: 0.45),
            1.0,
          );
        } else {
          drawCapsule(canvas, pocket, 15, 0.65, _accent, _accentSoft);
        }
        final Path shine = Path();
        shine.arcTo(
          Rect.fromCircle(center: pocket, radius: 7.5),
          pi * 0.95,
          pi * 0.55,
          false,
        );
        canvas.drawPath(shine, stroke(Colors.white.withValues(alpha: 0.85), 1.6));
      }
    }
    canvas.restore();
    final Rect bottle = Rect.fromLTWH(238, 48, 66, 76);
    final double fillP = easeInOut(seg(0.18, 0.88));
    canvas.drawRRect(
      rr(bottle.shift(const Offset(0, 4)), 13),
      fill(ink.withValues(alpha: 0.12)),
    );
    canvas.save();
    canvas.clipRRect(rr(bottle, 13));
    canvas.drawRect(
      bottle,
      gradient(bottle, const <Color>[Color(0xFFFDE68A), amber, Color(0xFFD97706)], false),
    );
    final double fillTop = lerp(bottle.bottom - 12, bottle.top + 24, fillP);
    canvas.drawRect(
      Rect.fromLTRB(bottle.left, fillTop, bottle.right, bottle.bottom),
      fill(_accentDeep.withValues(alpha: 0.34)),
    );
    for (int i = 0; i < 9; i++) {
      final double x = bottle.left + 10.0 + (i % 3) * 20.0;
      final double y = bottle.bottom - 12.0 - (i ~/ 3) * 15.0;
      if (y > fillTop + 5) {
        drawCapsule(canvas, Offset(x, y), 17, i.isEven ? 0.35 : -0.3, _accent, Colors.white);
      }
    }
    canvas.drawRect(
      Rect.fromLTWH(bottle.left + 7, bottle.top + 6, 9, bottle.height - 14),
      fill(Colors.white.withValues(alpha: 0.34)),
    );
    canvas.restore();
    canvas.drawRRect(rr(bottle, 13), stroke(Color(0xFFB45309).withValues(alpha: 0.45), 1.2));
    final Rect neck = Rect.fromLTWH(252, 36, 38, 15);
    canvas.drawRRect(
      rr(neck, 4),
      gradient(neck, const <Color>[amber, Color(0xFFD97706)], false),
    );
    final Rect cap = Rect.fromLTWH(248, 20, 46, 19);
    canvas.drawRRect(
      rr(cap.shift(const Offset(0, 2)), 6),
      fill(ink.withValues(alpha: 0.12)),
    );
    canvas.drawRRect(
      rr(cap, 6),
      gradient(cap, <Color>[_accent, _accentDeep], true),
    );
    for (int i = 0; i < 7; i++) {
      final double x = cap.left + 6.0 + i * 5.6;
      line(canvas, Offset(x, cap.top + 4), Offset(x, cap.bottom - 4), Colors.white.withValues(alpha: 0.35), 1.6);
    }
    final Rect label = Rect.fromLTWH(248, 78, 46, 34);
    canvas.drawRRect(rr(label, 6), fill(Colors.white.withValues(alpha: 0.94)));
    canvas.drawRRect(rr(Rect.fromLTWH(266, 83, 10, 24), 3), fill(_accent));
    canvas.drawRRect(rr(Rect.fromLTWH(259, 90, 24, 10), 3), fill(_accent));
    for (int i = 0; i < 6; i++) {
      final double start = 0.10 + i * 0.105;
      final double p = easeInOut(seg(start, start + 0.34));
      if (p <= 0.0 || p >= 1.0) {
        continue;
      }
      final Offset from = Offset(128.0 + (i % 3) * 12.0, 52.0 + (i ~/ 3) * 28.0);
      final Offset to = const Offset(271, 42);
      final Offset control = Offset(198, 8.0 + i * 3.0);
      final double inv = 1.0 - p;
      final Offset pos = Offset(
        inv * inv * from.dx + 2.0 * inv * p * control.dx + p * p * to.dx,
        inv * inv * from.dy + 2.0 * inv * p * control.dy + p * p * to.dy,
      );
      final double spin = lerp(-0.7, 2.4, p) + i * 0.35;
      drawCapsule(canvas, pos, 24, spin, i.isEven ? _accent : teal, _accentSoft);
    }
    radialGlow(canvas, const Offset(271, 82), 58, amber, 0.22);
    gloss(canvas, bottle, 13, 0.14);
    gloss(canvas, cap, 6, 0.20);
    particles(canvas, const Offset(190, 58), 8, 118, 42, amber, 2.9);
    txt(canvas, '2x daily', const Offset(271, 132), 8.5, slate, center: true, weight: FontWeight.w700);
  }

  // 2 ---------------------------------------------------------------------
  void sceneDnaSpin(Canvas canvas, double w, double h) {
    final Offset center = Offset(w / 2.0, 66);
    shadow(canvas, Offset(center.dx, 126), 78, 7, 0.08);
    circle(canvas, center, 58, _accentSoft.withValues(alpha: 0.42));
    ring(canvas, center, 58, _accent.withValues(alpha: 0.13), 1.2);
    ring(canvas, center, 46, _accent.withValues(alpha: 0.08), 1.0);
    final double intro = easeOut(seg(0.0, 0.18));
    final double spin = t * pi * 2.4;
    final int rows = 13;
    final List<Offset> leftPoints = <Offset>[];
    final List<Offset> rightPoints = <Offset>[];
    final List<double> depths = <double>[];
    for (int i = 0; i < rows; i++) {
      final double f = i / (rows - 1);
      final double y = lerp(18, 114, f);
      final double phase = spin + f * pi * 2.55;
      final double sway = sin(phase);
      final double depth = cos(phase);
      final double width = 46.0 * intro;
      leftPoints.add(Offset(center.dx + sway * width, y));
      rightPoints.add(Offset(center.dx - sway * width, y));
      depths.add(depth);
    }
    for (int i = 0; i < rows; i++) {
      final double depth = depths[i];
      final double alpha = 0.30 + (depth + 1.0) * 0.30;
      final Color rungColor = i.isEven ? _accent : teal;
      line(
        canvas,
        leftPoints[i],
        rightPoints[i],
        rungColor.withValues(alpha: clamp01(alpha)),
        2.2 + (depth + 1.0) * 0.7,
      );
      final Offset mid = Offset(
        (leftPoints[i].dx + rightPoints[i].dx) / 2.0,
        leftPoints[i].dy,
      );
      circle(canvas, mid, 1.8, Colors.white.withValues(alpha: 0.75));
    }
    void strand(List<Offset> points, Color base, bool frontWhenPositive) {
      for (int i = 0; i < points.length - 1; i++) {
        final double depth = depths[i] * (frontWhenPositive ? 1.0 : -1.0);
        final double alpha = 0.35 + (depth + 1.0) * 0.30;
        line(
          canvas,
          points[i],
          points[i + 1],
          base.withValues(alpha: clamp01(alpha)),
          3.0 + (depth + 1.0) * 0.9,
        );
      }
    }

    strand(leftPoints, _accentDark, true);
    strand(rightPoints, teal, false);
    for (int pass = 0; pass < 2; pass++) {
      for (int i = 0; i < rows; i++) {
        final bool leftFront = depths[i] >= 0;
        if (pass == 0 && leftFront) {
          continue;
        }
        if (pass == 1 && !leftFront) {
          continue;
        }
        final double leftRadius = 4.2 + (depths[i] + 1.0) * 1.7;
        final double rightRadius = 4.2 + (1.0 - depths[i]) * 1.7;
        circle(canvas, leftPoints[i] + const Offset(0, 1.5), leftRadius, ink.withValues(alpha: 0.10));
        canvas.drawCircle(
          leftPoints[i],
          leftRadius,
          gradient(
            Rect.fromCircle(center: leftPoints[i], radius: leftRadius),
            <Color>[amber, _accentDark],
            true,
          ),
        );
        circle(
          canvas,
          leftPoints[i] + Offset(-leftRadius * 0.32, -leftRadius * 0.34),
          leftRadius * 0.28,
          Colors.white.withValues(alpha: 0.80),
        );
        circle(canvas, rightPoints[i] + const Offset(0, 1.5), rightRadius, ink.withValues(alpha: 0.10));
        canvas.drawCircle(
          rightPoints[i],
          rightRadius,
          gradient(
            Rect.fromCircle(center: rightPoints[i], radius: rightRadius),
            const <Color>[Color(0xFF5EEAD4), teal],
            true,
          ),
        );
        circle(
          canvas,
          rightPoints[i] + Offset(-rightRadius * 0.32, -rightRadius * 0.34),
          rightRadius * 0.28,
          Colors.white.withValues(alpha: 0.80),
        );
      }
    }
    final List<String> bases = <String>['A', 'T', 'G', 'C'];
    for (int i = 0; i < 4; i++) {
      final double appear = easeBack(seg(0.22 + i * 0.10, 0.42 + i * 0.10));
      final Offset at = Offset(i.isEven ? 72 : 268, 34.0 + i * 24.0);
      circle(canvas, at, 13.0 * appear, Colors.white);
      ring(canvas, at, 13.0 * appear, i.isEven ? _accentSoft : mint, 1.4);
      if (appear > 0.55) {
        txt(
          canvas,
          bases[i],
          at,
          10,
          i.isEven ? _accentDark : teal,
          center: true,
          weight: FontWeight.w900,
        );
      }
      line(
        canvas,
        Offset(at.dx + (i.isEven ? 15 : -15), at.dy),
        Offset(center.dx + (i.isEven ? -52 : 52), at.dy),
        lineGrey,
        1.0,
      );
    }
    radialGlow(canvas, center, 74, _accent, 0.16);
    particles(canvas, center, 10, 86, 56, teal, 4.1);
    sparkle(canvas, Offset(center.dx - 62, 96), 3.4, amber, 0.4 + pulse(1.6, 0.2) * 0.6);
    txt(canvas, 'DNA', Offset(center.dx, 132), 8.5, slate, center: true, weight: FontWeight.w900);
    sparkle(canvas, const Offset(104, 22), 4, amber, 0.65);
    sparkle(canvas, const Offset(238, 108), 3.5, teal, 0.55);
  }

  // 3 ---------------------------------------------------------------------
  void sceneSyringeFill(Canvas canvas, double w, double h) {
    shadow(canvas, const Offset(174, 124), 128, 8, 0.08);
    final double fillP = easeInOut(seg(0.14, 0.82));
    final Rect vial = Rect.fromLTWH(30, 58, 44, 62);
    canvas.drawRRect(rr(vial.shift(const Offset(0, 3)), 9), fill(ink.withValues(alpha: 0.10)));
    canvas.save();
    canvas.clipRRect(rr(vial, 9));
    canvas.drawRect(
      vial,
      gradient(vial, const <Color>[Color(0xFFF0FDFA), mint], false),
    );
    final double vialLevel = lerp(76, 96, fillP);
    canvas.drawRect(
      Rect.fromLTRB(vial.left, vialLevel, vial.right, vial.bottom),
      fill(teal.withValues(alpha: 0.30)),
    );
    canvas.drawRect(
      Rect.fromLTWH(vial.left + 6, vial.top + 7, 7, vial.height - 14),
      fill(Colors.white.withValues(alpha: 0.55)),
    );
    canvas.restore();
    canvas.drawRRect(rr(vial, 9), stroke(teal.withValues(alpha: 0.35), 1.2));
    final Rect vialCap = Rect.fromLTWH(39, 46, 26, 14);
    canvas.drawRRect(rr(vialCap, 4), gradient(vialCap, const <Color>[slate, ink], true));
    for (int i = 0; i < 5; i++) {
      final double x = vialCap.left + 4.0 + i * 4.6;
      line(canvas, Offset(x, 49), Offset(x, 57), Colors.white.withValues(alpha: 0.35), 1.3);
    }
    final Rect vialLabel = Rect.fromLTWH(37, 84, 30, 24);
    canvas.drawRRect(rr(vialLabel, 4), fill(Colors.white.withValues(alpha: 0.92)));
    line(canvas, const Offset(43, 92), const Offset(61, 92), _accent, 2.4);
    line(canvas, const Offset(43, 99), const Offset(56, 99), lineGrey, 2.0);
    canvas.save();
    canvas.translate(190, 66);
    canvas.rotate(-0.42);
    final double pull = lerp(0, 34, fillP);
    line(canvas, const Offset(-132, 0), const Offset(-78, 0), silver, 2.0);
    final Path needleTip = Path();
    needleTip.moveTo(-140, 0);
    needleTip.lineTo(-128, -2.2);
    needleTip.lineTo(-128, 2.2);
    needleTip.close();
    canvas.drawPath(needleTip, fill(slate));
    circle(canvas, const Offset(-140, 5), 2.4, _accent.withValues(alpha: 0.75));
    final Rect hub = Rect.fromLTWH(-84, -8, 18, 16);
    canvas.drawRRect(rr(hub, 4), gradient(hub, <Color>[amber, _accentDark], true));
    line(canvas, const Offset(-76, -8), const Offset(-76, 8), Colors.white.withValues(alpha: 0.45), 2.0);
    final Rect barrel = Rect.fromLTWH(-68, -21, 128, 42);
    canvas.drawRRect(
      rr(barrel.shift(const Offset(0, 4)), 10),
      fill(ink.withValues(alpha: 0.10)),
    );
    canvas.save();
    canvas.clipRRect(rr(barrel, 10));
    canvas.drawRect(
      barrel,
      gradient(barrel, const <Color>[Colors.white, Color(0xFFF0F9FF)], true),
    );
    final double liquidRight = lerp(barrel.left + 10, barrel.right - 12, fillP);
    canvas.drawRect(
      Rect.fromLTRB(barrel.left, barrel.top + 4, liquidRight, barrel.bottom - 4),
      gradient(barrel, <Color>[amber, _accent, _accentDeep], true),
    );
    canvas.drawRect(
      Rect.fromLTWH(barrel.left + 6, barrel.top + 5, barrel.width - 12, 7),
      fill(Colors.white.withValues(alpha: 0.55)),
    );
    for (int i = 0; i < 12; i++) {
      final double bx = barrel.left + 12.0 + i * 8.5;
      if (bx > liquidRight - 5) {
        continue;
      }
      final double bob = sin(t * pi * 4.0 + i * 1.7) * 2.4;
      final double by = (i.isEven ? 7.0 : -6.0) + bob;
      final double br = 2.0 + (i % 3) * 0.9;
      circle(canvas, Offset(bx, by), br, Colors.white.withValues(alpha: 0.48));
      ring(canvas, Offset(bx, by), br, Colors.white.withValues(alpha: 0.65), 0.7);
    }
    canvas.restore();
    canvas.drawRRect(rr(barrel, 10), stroke(silver, 1.6));
    for (int i = 0; i <= 10; i++) {
      final double x = barrel.left + 12.0 + i * 10.4;
      final bool major = i % 5 == 0;
      line(
        canvas,
        Offset(x, barrel.top + 4),
        Offset(x, barrel.top + (major ? 15 : 10)),
        slate.withValues(alpha: 0.72),
        major ? 1.5 : 1.0,
      );
      if (major && i > 0) {
        txt(
          canvas,
          (i ~/ 5).toString(),
          Offset(x, barrel.bottom - 8),
          7.5,
          slate,
          center: true,
          weight: FontWeight.w800,
        );
      }
    }
    txt(canvas, 'ml', Offset(barrel.left + 15, barrel.bottom - 8), 7, muted, center: true);
    final Rect flange = Rect.fromLTWH(58, -30, 9, 60);
    canvas.drawRRect(rr(flange, 4), gradient(flange, const <Color>[silverLight, silver], false));
    canvas.drawRRect(rr(flange, 4), stroke(silver, 1.0));
    final double sealX = lerp(barrel.left + 14, barrel.right - 10, fillP);
    final Rect seal = Rect.fromLTWH(sealX - 5, -18, 10, 36);
    canvas.drawRRect(rr(seal, 3), fill(ink.withValues(alpha: 0.78)));
    line(canvas, Offset(sealX, -12), Offset(sealX, 12), Colors.white.withValues(alpha: 0.35), 2.0);
    final Rect rod = Rect.fromLTWH(sealX + 4, -5, 58 + pull, 10);
    canvas.drawRRect(rr(rod, 5), gradient(rod, const <Color>[silverLight, silver], true));
    line(canvas, Offset(sealX + 8, 0), Offset(sealX + 56 + pull, 0), Colors.white.withValues(alpha: 0.65), 2.0);
    final Rect thumb = Rect.fromLTWH(112 + pull, -19, 11, 38);
    canvas.drawRRect(
      rr(thumb.shift(const Offset(0, 3)), 5),
      fill(ink.withValues(alpha: 0.12)),
    );
    canvas.drawRRect(rr(thumb, 5), gradient(thumb, <Color>[_accent, _accentDeep], false));
    line(
      canvas,
      Offset(thumb.center.dx, thumb.top + 6),
      Offset(thumb.center.dx, thumb.bottom - 6),
      Colors.white.withValues(alpha: 0.45),
      2.0,
    );
    canvas.restore();
    final int dose = (fillP * 20).round();
    final String doseText = (dose / 10.0).toStringAsFixed(1) + ' ml';
    final Rect dosePill = Rect.fromLTWH(252, 104, 62, 24);
    canvas.drawRRect(rr(dosePill, 12), fill(ink));
    circle(canvas, Offset(dosePill.left + 13, dosePill.center.dy), 3, _accent);
    txt(canvas, doseText, Offset(dosePill.center.dx + 6, dosePill.center.dy), 10, Colors.white, center: true, weight: FontWeight.w900);
    radialGlow(canvas, const Offset(52, 88), 52, teal, 0.18);
    gloss(canvas, vial, 9, 0.16);
    gloss(canvas, dosePill, 12, 0.22);
    particles(canvas, const Offset(190, 52), 8, 126, 40, amber, 5.3);
    sparkle(canvas, const Offset(300, 28), 4, amber, 0.6);
    sparkle(canvas, const Offset(96, 24), 3.2, _accent, 0.5);
  }

  // 4 ---------------------------------------------------------------------
  void sceneTempRise(Canvas canvas, double w, double h) {
    shadow(canvas, const Offset(118, 126), 62, 7, 0.08);
    final double rise = easeInOut(seg(0.10, 0.82));
    final Offset bulb = const Offset(112, 104);
    final Rect tube = Rect.fromLTWH(100, 14, 24, 92);
    canvas.drawRRect(
      rr(tube.shift(const Offset(0, 3)), 12),
      fill(ink.withValues(alpha: 0.08)),
    );
    canvas.drawRRect(
      rr(tube, 12),
      gradient(tube, const <Color>[Colors.white, Color(0xFFF0F9FF)], false),
    );
    final double columnTop = lerp(92, 34, rise);
    canvas.save();
    canvas.clipRRect(rr(tube, 12));
    canvas.drawRect(
      Rect.fromLTRB(107, columnTop, 117, 108),
      gradient(tube, <Color>[amber, _accent, red], true),
    );
    canvas.drawRect(
      Rect.fromLTWH(102.5, tube.top + 6, 4, tube.height - 14),
      fill(Colors.white.withValues(alpha: 0.65)),
    );
    canvas.restore();
    canvas.drawRRect(rr(tube, 12), stroke(silver, 1.5));
    circle(canvas, bulb + const Offset(0, 3), 20, ink.withValues(alpha: 0.10));
    canvas.drawCircle(
      bulb,
      20,
      gradient(
        Rect.fromCircle(center: bulb, radius: 20),
        <Color>[amber, _accent, red],
        true,
      ),
    );
    ring(canvas, bulb, 20, silver, 1.5);
    circle(canvas, bulb + const Offset(-6, -7), 5, Colors.white.withValues(alpha: 0.55));
    circle(canvas, bulb, 7, Colors.white.withValues(alpha: 0.18));
    final Rect cap = Rect.fromLTWH(104, 8, 16, 12);
    canvas.drawRRect(rr(cap, 5), gradient(cap, <Color>[_accent, _accentDeep], true));
    for (int i = 0; i <= 12; i++) {
      final double y = 96.0 - i * 5.4;
      final bool major = i % 3 == 0;
      line(
        canvas,
        Offset(128, y),
        Offset(major ? 143 : 137, y),
        major ? slate : muted,
        major ? 1.6 : 1.0,
      );
      if (major) {
        final int label = 96 + (i ~/ 3) * 2;
        txt(canvas, label.toString(), Offset(151, y), 8, slate, weight: FontWeight.w700);
      }
    }
    line(canvas, Offset(124, columnTop), Offset(145, columnTop), _accentDark, 1.4);
    circle(canvas, Offset(124, columnTop), 3, _accentDark);
    for (int i = 0; i < 3; i++) {
      final double waveP = seg(0.25 + i * 0.12, 0.85);
      final double x = 66.0 + i * 14.0;
      final Path heat = Path();
      heat.moveTo(x, 58);
      heat.cubicTo(x - 5, 48, x + 5, 40, x, 30);
      heat.cubicTo(x - 4, 22, x + 4, 17, x, 10);
      canvas.drawPath(
        heat,
        stroke(_accent.withValues(alpha: 0.18 + waveP * 0.42), 2.2),
      );
    }
    final double value = lerp(96.4, 98.6, rise);
    txt(canvas, 'BODY TEMP', const Offset(250, 30), 8.5, muted, center: true, weight: FontWeight.w900);
    txt(
      canvas,
      value.toStringAsFixed(1) + '°F',
      const Offset(250, 58),
      34,
      ink,
      center: true,
      weight: FontWeight.w900,
    );
    final Rect status = Rect.fromLTWH(206, 80, 88, 26);
    final double pop = spring(seg(0.62, 0.90));
    canvas.save();
    canvas.translate(status.center.dx, status.center.dy);
    canvas.scale(max(0.01, pop), max(0.01, pop));
    canvas.translate(-status.center.dx, -status.center.dy);
    canvas.drawRRect(rr(status, 13), fill(Color(0xFFDCFCE7)));
    canvas.drawRRect(rr(status, 13), stroke(green.withValues(alpha: 0.35), 1.0));
    circle(canvas, Offset(status.left + 16, status.center.dy), 8, green);
    final Path check = Path();
    check.moveTo(status.left + 12.5, status.center.dy);
    check.lineTo(status.left + 15.2, status.center.dy + 3);
    check.lineTo(status.left + 20, status.center.dy - 3.4);
    canvas.drawPath(check, stroke(Colors.white, 2.0));
    txt(canvas, 'Normal', Offset(status.center.dx + 10, status.center.dy), 11, green, center: true, weight: FontWeight.w900);
    canvas.restore();
    txt(canvas, 'Healthy range', const Offset(250, 120), 8.5, muted, center: true, weight: FontWeight.w600);
    radialGlow(canvas, bulb, 46, _accent, 0.26);
    gloss(canvas, tube, 12, 0.18);
    for (int i = 0; i < 5; i++) {
      final double bp = clamp01((t * 0.9 + i * 0.21) % 1.0);
      final double by = lerp(104, columnTop + 6, bp);
      circle(canvas, Offset(112 + sin(i * 2.1 + t * pi * 3.0) * 2.6, by),
          1.4 + (i % 3) * 0.7, Colors.white.withValues(alpha: (1.0 - bp) * 0.65));
    }
    particles(canvas, const Offset(250, 62), 6, 58, 44, amber, 6.2);
    sparkle(canvas, const Offset(306, 24), 3.6, amber, 0.55);
  }

  // 5 ---------------------------------------------------------------------
  void sceneDoctorCall(Canvas canvas, double w, double h) {
    shadow(canvas, const Offset(170, 126), 124, 7, 0.08);
    final double intro = easeOut(seg(0.0, 0.18));
    final Offset phoneCenter = Offset(126, 66 + (1.0 - intro) * 8.0);
    for (int i = 0; i < 3; i++) {
      final double ringP = clamp01((t * 1.35 + i * 0.28) % 1.0);
      final double radius = lerp(48, 82, ringP);
      ring(
        canvas,
        phoneCenter,
        radius,
        _accent.withValues(alpha: (1.0 - ringP) * 0.22),
        1.6,
      );
    }
    final Rect phone = Rect.fromCenter(center: phoneCenter, width: 88, height: 118);
    canvas.drawRRect(
      rr(phone.shift(const Offset(0, 4)), 20),
      fill(ink.withValues(alpha: 0.16)),
    );
    canvas.drawRRect(rr(phone, 20), fill(ink));
    final Rect screen = phone.deflate(5);
    canvas.save();
    canvas.clipRRect(rr(screen, 16));
    canvas.drawRect(
      screen,
      gradient(screen, <Color>[Color(0xFFFFF7ED), _accentSoft, Color(0xFFE0F2FE)], true),
    );
    circle(canvas, Offset(screen.center.dx, 43), 31, Colors.white.withValues(alpha: 0.55));
    final Offset head = Offset(screen.center.dx, 42);
    final Rect coat = Rect.fromLTWH(screen.left + 12, 66, screen.width - 24, 34);
    canvas.drawRRect(
      rr(coat, 15),
      gradient(coat, const <Color>[Colors.white, silverLight], true),
    );
    final Path shirt = Path();
    shirt.moveTo(head.dx - 10, 68);
    shirt.lineTo(head.dx + 10, 68);
    shirt.lineTo(head.dx, 88);
    shirt.close();
    canvas.drawPath(shirt, fill(teal));
    line(canvas, Offset(head.dx - 13, 68), Offset(head.dx - 4, 86), silver, 1.4);
    line(canvas, Offset(head.dx + 13, 68), Offset(head.dx + 4, 86), silver, 1.4);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(head.dx, 72), width: 34, height: 30),
      pi * 0.12,
      pi * 0.76,
      false,
      stroke(slate, 2.4),
    );
    circle(canvas, Offset(head.dx + 17, 84), 5, silver);
    circle(canvas, Offset(head.dx + 17, 84), 2.6, slate);
    circle(canvas, head + const Offset(0, 2), 17, ink.withValues(alpha: 0.08));
    circle(canvas, head, 17, skin);
    final Path hairPath = Path();
    hairPath.addArc(Rect.fromCircle(center: head + const Offset(0, -2), radius: 17.5), pi, pi);
    hairPath.quadraticBezierTo(head.dx + 8, head.dy - 8, head.dx, head.dy - 7);
    hairPath.quadraticBezierTo(head.dx - 9, head.dy - 10, head.dx - 17, head.dy - 2);
    hairPath.close();
    canvas.drawPath(hairPath, fill(hair));
    circle(canvas, head + const Offset(-6, 1), 1.7, ink);
    circle(canvas, head + const Offset(6, 1), 1.7, ink);
    canvas.drawArc(
      Rect.fromCenter(center: head + const Offset(0, 5), width: 13, height: 9),
      pi * 0.15,
      pi * 0.70,
      false,
      stroke(ink, 1.5),
    );
    circle(canvas, head + const Offset(-11, 6), 3.2, rose.withValues(alpha: 0.38));
    circle(canvas, head + const Offset(11, 6), 3.2, rose.withValues(alpha: 0.38));
    final Rect badge = Rect.fromLTWH(screen.right - 25, 72, 17, 17);
    canvas.drawRRect(rr(badge, 5), fill(_accent));
    canvas.drawRRect(rr(Rect.fromLTWH(badge.center.dx - 1.8, badge.top + 3.5, 3.6, 10), 1.5), fill(Colors.white));
    canvas.drawRRect(rr(Rect.fromLTWH(badge.left + 3.5, badge.center.dy - 1.8, 10, 3.6), 1.5), fill(Colors.white));
    final Rect notch = Rect.fromLTWH(screen.center.dx - 14, screen.top + 4, 28, 6);
    canvas.drawRRect(rr(notch, 3), fill(ink.withValues(alpha: 0.88)));
    canvas.restore();
    canvas.drawRRect(rr(screen, 16), stroke(Colors.white.withValues(alpha: 0.18), 1.0));
    final List<Color> buttonColors = <Color>[slate, red, slate];
    for (int i = 0; i < 3; i++) {
      final Offset at = Offset(phoneCenter.dx - 26.0 + i * 26.0, phone.bottom - 15);
      circle(canvas, at + const Offset(0, 1.5), 10.5, ink.withValues(alpha: 0.18));
      circle(canvas, at, 10.5, buttonColors[i]);
      if (i == 0) {
        canvas.drawRRect(rr(Rect.fromCenter(center: at + const Offset(0, -2), width: 5, height: 9), 2.5), fill(Colors.white));
        canvas.drawArc(
          Rect.fromCenter(center: at + const Offset(0, 1), width: 11, height: 10),
          pi * 0.08,
          pi * 0.84,
          false,
          stroke(Colors.white, 1.7),
        );
        line(canvas, at + const Offset(0, 6), at + const Offset(0, 8.5), Colors.white, 1.7);
      } else if (i == 1) {
        canvas.drawArc(
          Rect.fromCenter(center: at + const Offset(0, -3), width: 15, height: 13),
          pi * 0.12,
          pi * 0.76,
          false,
          stroke(Colors.white, 3.0),
        );
        circle(canvas, at + const Offset(-6.5, 1), 2.6, Colors.white);
        circle(canvas, at + const Offset(6.5, 1), 2.6, Colors.white);
      } else {
        canvas.drawRRect(
          rr(Rect.fromCenter(center: at + const Offset(-1.5, 0), width: 10, height: 8), 2),
          fill(Colors.white),
        );
        final Path lens = Path();
        lens.moveTo(at.dx + 3.5, at.dy - 2.5);
        lens.lineTo(at.dx + 8, at.dy - 5);
        lens.lineTo(at.dx + 8, at.dy + 5);
        lens.lineTo(at.dx + 3.5, at.dy + 2.5);
        lens.close();
        canvas.drawPath(lens, fill(Colors.white));
      }
    }
    final Rect info = Rect.fromLTWH(204, 24, 112, 88);
    card(canvas, info, 16, Colors.white);
    final double connected = spring(seg(0.30, 0.56));
    circle(canvas, Offset(info.left + 17, info.top + 19), 5.0 * max(0.01, connected), green);
    circle(canvas, Offset(info.left + 17, info.top + 19), 9.0 * max(0.01, connected), green.withValues(alpha: 0.14));
    txt(canvas, 'Connected', Offset(info.left + 29, info.top + 19), 11, ink, weight: FontWeight.w900);
    txt(canvas, 'Dr. Care', Offset(info.left + 16, info.top + 40), 13, slate, weight: FontWeight.w800);
    final int seconds = (easeInOut(seg(0.34, 0.96)) * 42).round();
    final String secText = seconds < 10 ? '0' + seconds.toString() : seconds.toString();
    txt(canvas, '00:' + secText, Offset(info.left + 16, info.top + 60), 16, _accentDark, weight: FontWeight.w900);
    for (int i = 0; i < 7; i++) {
      final double wave = 0.35 + 0.65 * pulse(2.2, i * 0.13);
      final double barH = lerp(4, 16, wave) * seg(0.36, 0.55);
      final double x = info.left + 66.0 + i * 6.0;
      canvas.drawRRect(
        rr(Rect.fromCenter(center: Offset(x, info.top + 60), width: 3.4, height: max(2.0, barH)), 2),
        fill(i.isEven ? _accent : teal),
      );
    }
    txt(canvas, 'Video visit', Offset(info.left + 16, info.bottom - 11), 8.5, muted, weight: FontWeight.w700);
    radialGlow(canvas, phoneCenter, 78, _accent, 0.16);
    gloss(canvas, screen, 16, 0.13);
    gloss(canvas, info, 16, 0.08);
    particles(canvas, const Offset(190, 60), 7, 128, 48, teal, 7.4);
  }

  // 6 ---------------------------------------------------------------------
  void sceneLabSpin(Canvas canvas, double w, double h) {
    shadow(canvas, const Offset(170, 126), 118, 8, 0.09);
    final double intro = easeOut(seg(0.0, 0.16));
    final Rect body = Rect.fromLTWH(58, 34 + (1.0 - intro) * 8.0, 224, 88);
    canvas.drawRRect(
      rr(body.shift(const Offset(0, 4)), 20),
      fill(ink.withValues(alpha: 0.12)),
    );
    canvas.drawRRect(
      rr(body, 20),
      gradient(body, const <Color>[Colors.white, silverLight, Color(0xFFE2E8F0)], true),
    );
    canvas.drawRRect(rr(body, 20), stroke(silver, 1.3));
    canvas.drawRRect(
      rr(Rect.fromLTWH(body.left + 10, body.top + 8, body.width - 20, 12), 6),
      fill(Colors.white.withValues(alpha: 0.65)),
    );
    final double lidOpen = easeInOut(seg(0.04, 0.34));
    canvas.save();
    canvas.translate(body.left + 24, body.top + 4);
    canvas.rotate(-0.38 * lidOpen);
    final Rect lid = Rect.fromLTWH(0, -13, 128, 17);
    canvas.drawRRect(rr(lid.shift(const Offset(0, 2)), 8), fill(ink.withValues(alpha: 0.10)));
    canvas.drawRRect(rr(lid, 8), gradient(lid, <Color>[_accent, _accentDeep], true));
    canvas.drawRRect(
      rr(Rect.fromLTWH(48, -18, 34, 8), 4),
      fill(_accentDark),
    );
    line(canvas, const Offset(12, -4.5), const Offset(116, -4.5), Colors.white.withValues(alpha: 0.42), 2.0);
    canvas.restore();
    circle(canvas, Offset(body.left + 24, body.top + 4), 5, slate);
    circle(canvas, Offset(body.left + 24, body.top + 4), 2.2, silverLight);
    final Offset hub = Offset(132, 80 + (1.0 - intro) * 8.0);
    circle(canvas, hub + const Offset(0, 3), 43, ink.withValues(alpha: 0.10));
    canvas.drawCircle(
      hub,
      43,
      gradient(
        Rect.fromCircle(center: hub, radius: 43),
        const <Color>[Color(0xFF1E293B), ink],
        true,
      ),
    );
    ring(canvas, hub, 43, silver, 2.0);
    ring(canvas, hub, 37, Colors.white.withValues(alpha: 0.12), 1.2);
    final double spinP = easeInOut(seg(0.10, 0.96));
    final double angle = spinP * pi * 7.0;
    for (int i = 0; i < 5; i++) {
      final double start = angle - i * 0.34;
      canvas.drawArc(
        Rect.fromCircle(center: hub, radius: 33.0 - i * 1.6),
        start,
        0.72,
        false,
        stroke(_accent.withValues(alpha: 0.30 - i * 0.045), 3.2),
      );
      canvas.drawArc(
        Rect.fromCircle(center: hub, radius: 27.0 - i * 1.2),
        start + pi,
        0.58,
        false,
        stroke(teal.withValues(alpha: 0.24 - i * 0.035), 2.6),
      );
    }
    for (int i = 0; i < 6; i++) {
      final double a = angle + i * pi / 3.0;
      final Offset tubeAt = Offset(
        hub.dx + cos(a) * 25.0,
        hub.dy + sin(a) * 25.0,
      );
      canvas.save();
      canvas.translate(tubeAt.dx, tubeAt.dy);
      canvas.rotate(a + pi / 2.0);
      final Rect tube = Rect.fromCenter(center: Offset.zero, width: 13, height: 27);
      canvas.drawRRect(rr(tube.shift(const Offset(0, 1.5)), 6), fill(ink.withValues(alpha: 0.25)));
      canvas.save();
      canvas.clipRRect(rr(tube, 6));
      canvas.drawRect(tube, fill(Colors.white.withValues(alpha: 0.92)));
      final Color liquid = i.isEven ? _accent : teal;
      canvas.drawRect(
        Rect.fromLTRB(tube.left, 1, tube.right, tube.bottom),
        gradient(tube, <Color>[liquid.withValues(alpha: 0.72), liquid], true),
      );
      canvas.drawRect(
        Rect.fromLTWH(tube.left + 2, tube.top + 3, 3, tube.height - 6),
        fill(Colors.white.withValues(alpha: 0.60)),
      );
      canvas.restore();
      canvas.drawRRect(rr(tube, 6), stroke(Colors.white.withValues(alpha: 0.75), 1.0));
      canvas.drawRRect(
        rr(Rect.fromLTWH(-7.5, -16, 15, 6), 3),
        fill(i.isEven ? _accentDark : teal),
      );
      canvas.restore();
      line(canvas, hub, tubeAt, silver.withValues(alpha: 0.42), 2.2);
    }
    circle(canvas, hub, 11, silverLight);
    ring(canvas, hub, 11, silver, 1.4);
    orb(canvas, hub, 6.5, <Color>[Color(0xFFFDE68A), amber, _accentDeep]);
    final Rect panel = Rect.fromLTWH(202, 52, 62, 54);
    canvas.drawRRect(rr(panel, 12), fill(ink));
    canvas.drawRRect(rr(panel, 12), stroke(slate, 1.0));
    final int rpm = (spinP * 3000).round();
    txt(canvas, rpm.toString(), Offset(panel.center.dx, panel.top + 17), 15, Colors.white, center: true, weight: FontWeight.w900);
    txt(canvas, 'RPM', Offset(panel.center.dx, panel.top + 31), 7.5, amber, center: true, weight: FontWeight.w900);
    for (int i = 0; i < 3; i++) {
      final Offset at = Offset(panel.left + 15.0 + i * 16.0, panel.bottom - 11);
      circle(canvas, at, 5.2, i == 1 ? _accent : slate);
      circle(canvas, at + const Offset(-1.4, -1.4), 1.5, Colors.white.withValues(alpha: 0.55));
    }
    txt(canvas, 'LAB', Offset(body.right - 24, body.top + 16), 8, muted, center: true, weight: FontWeight.w900);
    canvas.drawRRect(rr(Rect.fromLTWH(82, 122, 28, 7), 3.5), fill(slate));
    canvas.drawRRect(rr(Rect.fromLTWH(230, 122, 28, 7), 3.5), fill(slate));
    radialGlow(canvas, hub, 62, _accent, 0.20);
    gloss(canvas, body, 20, 0.10);
    gloss(canvas, panel, 12, 0.18);
    particles(canvas, hub, 9, 88, 50, amber, 8.6);
    sparkle(canvas, const Offset(292, 28), 3.8, amber, 0.55);
  }

  // 7 ---------------------------------------------------------------------
  void sceneCrossBuild(Canvas canvas, double w, double h) {
    shadow(canvas, const Offset(170, 126), 122, 8, 0.08);
    final Rect record = Rect.fromLTWH(196, 22, 104, 100);
    final double recordIn = easeOut(seg(0.08, 0.30));
    canvas.save();
    canvas.translate((1.0 - recordIn) * 18.0, 0);
    card(canvas, record, 14, Colors.white);
    final Rect clip = Rect.fromLTWH(record.center.dx - 18, record.top - 6, 36, 15);
    canvas.drawRRect(rr(clip, 6), gradient(clip, const <Color>[slate, ink], true));
    circle(canvas, clip.center, 3.2, silverLight);
    txt(canvas, 'RECORDS', Offset(record.left + 14, record.top + 20), 8, muted, weight: FontWeight.w900);
    for (int i = 0; i < 4; i++) {
      final double lineP = easeOut(seg(0.34 + i * 0.10, 0.58 + i * 0.10));
      final double y = record.top + 40.0 + i * 15.0;
      circle(canvas, Offset(record.left + 16, y), 6, i.isEven ? _accentSoft : mint);
      final Path check = Path();
      check.moveTo(record.left + 13.2, y);
      check.lineTo(record.left + 15.4, y + 2.4);
      check.lineTo(record.left + 19.2, y - 2.6);
      canvas.drawPath(check, stroke(i.isEven ? _accentDark : teal, 1.7));
      final double fullWidth = i == 3 ? 38.0 : 58.0;
      canvas.drawRRect(
        rr(Rect.fromLTWH(record.left + 29, y - 3, fullWidth, 6), 3),
        fill(lineGrey),
      );
      canvas.drawRRect(
        rr(Rect.fromLTWH(record.left + 29, y - 3, fullWidth * lineP, 6), 3),
        fill(i.isEven ? _accent.withValues(alpha: 0.72) : teal.withValues(alpha: 0.62)),
      );
    }
    canvas.restore();
    final Offset center = const Offset(104, 68);
    for (int i = 0; i < 2; i++) {
      final double ringP = clamp01((t * 1.15 + i * 0.5) % 1.0);
      final double appear = seg(0.48, 0.68);
      ring(
        canvas,
        center,
        lerp(44, 72, ringP),
        _accent.withValues(alpha: (1.0 - ringP) * 0.24 * appear),
        2.0,
      );
    }
    circle(canvas, center, 54, _accentSoft.withValues(alpha: 0.48));
    ring(canvas, center, 54, _accent.withValues(alpha: 0.14), 1.2);
    final List<Offset> finals = <Offset>[
      const Offset(0, 0),
      const Offset(0, -29),
      const Offset(0, 29),
      const Offset(-29, 0),
      const Offset(29, 0),
    ];
    final List<Offset> starts = <Offset>[
      const Offset(0, -78),
      const Offset(-76, -58),
      const Offset(72, 62),
      const Offset(-82, 34),
      const Offset(78, -44),
    ];
    final List<Color> pieceColors = <Color>[
      _accent,
      amber,
      _accentDeep,
      Color(0xFFFB923C),
      _accentDark,
    ];
    for (int i = 0; i < finals.length; i++) {
      final double p = spring(seg(0.06 + i * 0.09, 0.50 + i * 0.09));
      final double travel = clamp01(p);
      final Offset at = Offset(
        center.dx + lerp(starts[i].dx, finals[i].dx, travel),
        center.dy + lerp(starts[i].dy, finals[i].dy, travel) -
            sin(travel * pi) * 10.0,
      );
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate((1.0 - travel) * (i.isEven ? 0.85 : -0.75));
      final double scale = lerp(0.72, 1.0, travel);
      canvas.scale(scale, scale);
      final Rect piece = Rect.fromCenter(center: Offset.zero, width: 31, height: 31);
      canvas.drawRRect(
        rr(piece.shift(const Offset(0, 3)), 8),
        fill(ink.withValues(alpha: 0.13)),
      );
      canvas.drawRRect(
        rr(piece, 8),
        gradient(piece, <Color>[pieceColors[i].withValues(alpha: 0.82), pieceColors[i]], true),
      );
      canvas.drawRRect(
        rr(Rect.fromLTWH(piece.left + 4, piece.top + 4, piece.width - 8, 8), 4),
        fill(Colors.white.withValues(alpha: 0.28)),
      );
      canvas.drawRRect(rr(piece, 8), stroke(Colors.white.withValues(alpha: 0.55), 1.0));
      canvas.restore();
      if (travel > 0.04 && travel < 0.96) {
        line(
          canvas,
          Offset(center.dx + starts[i].dx, center.dy + starts[i].dy),
          at,
          _accent.withValues(alpha: 0.13),
          2.0,
        );
      }
    }
    final double shineP = seg(0.58, 0.88);
    if (shineP > 0.0 && shineP < 1.0) {
      canvas.save();
      final Path crossClip = Path();
      crossClip.addRRect(rr(Rect.fromCenter(center: center, width: 31, height: 89), 8));
      crossClip.addRRect(rr(Rect.fromCenter(center: center, width: 89, height: 31), 8));
      canvas.clipPath(crossClip);
      final double x = lerp(center.dx - 62, center.dx + 62, shineP);
      canvas.translate(x, center.dy);
      canvas.rotate(0.45);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 17, height: 130),
        fill(Colors.white.withValues(alpha: 0.34)),
      );
      canvas.restore();
    }
    sparkle(canvas, const Offset(42, 24), 4, amber, 0.65);
    sparkle(canvas, const Offset(164, 112), 3.4, _accent, 0.55);
    radialGlow(canvas, center, 72, _accent, 0.20);
    gloss(canvas, record, 14, 0.08);
    particles(canvas, center, 8, 76, 54, amber, 9.8);
    txt(canvas, 'Care ready', const Offset(104, 132), 8.5, slate, center: true, weight: FontWeight.w800);
  }

  // 8 ---------------------------------------------------------------------
  void sceneBreathBloom(Canvas canvas, double w, double h) {
    final Offset center = Offset(w / 2.0, 64);
    shadow(canvas, Offset(center.dx, 126), 82, 7, 0.07);
    final double bloom = easeInOut(seg(0.04, 0.48));
    final double breathWave = 0.5 - 0.5 * cos(t * pi * 2.0);
    final double breath = lerp(0.88, 1.10, breathWave);
    final double open = lerp(0.38, 1.0, bloom) * breath;
    for (int i = 0; i < 3; i++) {
      final double ringP = clamp01(t * 1.2 + i * 0.33);
      ring(
        canvas,
        center,
        lerp(34, 76, ringP),
        _accent.withValues(alpha: (1.0 - ringP) * 0.16),
        1.5,
      );
    }
    circle(canvas, center, 62.0 * breath, _accentSoft.withValues(alpha: 0.34));
    ring(canvas, center, 62.0 * breath, _accent.withValues(alpha: 0.10), 1.1);
    final double rotation = t * pi * 0.55;
    for (int layer = 0; layer < 2; layer++) {
      final int petals = layer == 0 ? 8 : 6;
      final double layerScale = layer == 0 ? 1.0 : 0.68;
      final double layerTurn = layer == 0 ? 0.0 : pi / 6.0;
      for (int i = 0; i < petals; i++) {
        final double angle = rotation + layerTurn + i * pi * 2.0 / petals;
        final double distance = lerp(7, 25, open) * layerScale;
        final Offset petalBase = Offset(
          center.dx + cos(angle) * distance,
          center.dy + sin(angle) * distance,
        );
        final double length = lerp(24, 43, open) * layerScale;
        final double width = lerp(11, 20, open) * layerScale;
        canvas.save();
        canvas.translate(petalBase.dx, petalBase.dy);
        canvas.rotate(angle + pi / 2.0);
        final Path petal = Path();
        petal.moveTo(0, 0);
        petal.cubicTo(-width, -length * 0.28, -width * 0.72, -length * 0.82, 0, -length);
        petal.cubicTo(width * 0.72, -length * 0.82, width, -length * 0.28, 0, 0);
        petal.close();
        final Rect bounds = Rect.fromLTWH(-width, -length, width * 2.0, length);
        final List<Color> colors = layer == 0
            ? <Color>[_accentSoft, Color(0xFFFDBA74), _accent]
            : <Color>[Color(0xFFFFE4E6), rose, _accentDark];
        canvas.drawPath(
          petal.shift(const Offset(0, 2.5)),
          fill(ink.withValues(alpha: 0.07)),
        );
        canvas.drawPath(petal, gradient(bounds, colors, true));
        final Path vein = Path();
        vein.moveTo(0, -4);
        vein.quadraticBezierTo(width * 0.10, -length * 0.48, 0, -length * 0.86);
        canvas.drawPath(vein, stroke(Colors.white.withValues(alpha: 0.55), 1.4));
        canvas.drawPath(petal, stroke(Colors.white.withValues(alpha: 0.48), 0.9));
        canvas.restore();
      }
    }
    circle(canvas, center, 21.0 * breath, _accent.withValues(alpha: 0.16));
    circle(canvas, center, 15.0 * breath, amber.withValues(alpha: 0.38));
    canvas.drawCircle(
      center,
      10.5 * breath,
      gradient(
        Rect.fromCircle(center: center, radius: 10.5 * breath),
        <Color>[Color(0xFFFDE68A), _accent],
        true,
      ),
    );
    circle(
      canvas,
      center + Offset(-3.2 * breath, -3.4 * breath),
      3.0 * breath,
      Colors.white.withValues(alpha: 0.78),
    );
    for (int i = 0; i < 10; i++) {
      final double a = rotation * 1.7 + i * pi * 0.62;
      final double r = 48.0 + sin(t * pi * 2.0 + i) * 5.0;
      final Offset mote = Offset(center.dx + cos(a) * r, center.dy + sin(a) * r * 0.82);
      circle(canvas, mote, 1.8, amber.withValues(alpha: 0.48));
    }
    final bool breathingIn = t < 0.5;
    final String label = breathingIn ? 'Breathe in' : 'Breathe out';
    txt(canvas, label, Offset(center.dx, 124), 12, ink, center: true, weight: FontWeight.w900);
    final Rect track = Rect.fromLTWH(center.dx - 42, 112, 84, 4);
    canvas.drawRRect(rr(track, 2), fill(_accentSoft));
    final double phaseP = breathingIn ? seg(0.0, 0.5) : seg(0.5, 1.0);
    canvas.drawRRect(
      rr(Rect.fromLTWH(track.left, track.top, track.width * phaseP, 4), 2),
      fill(_accent),
    );
    radialGlow(canvas, center, 78.0 * breath, rose, 0.20);
    particles(canvas, center, 10, 92, 54, rose, 11.1);
    sparkle(canvas, const Offset(88, 28), 3.8, amber, 0.55);
    sparkle(canvas, const Offset(254, 96), 3.4, rose, 0.50);
  }

  // 9 ---------------------------------------------------------------------
  void sceneStepRing(Canvas canvas, double w, double h) {
    shadow(canvas, const Offset(170, 126), 124, 8, 0.08);
    final double fillP = easeInOut(seg(0.08, 0.86));
    final Offset watchCenter = const Offset(112, 66);
    final Rect strapTop = Rect.fromLTWH(92, 2, 40, 34);
    final Rect strapBottom = Rect.fromLTWH(92, 96, 40, 34);
    canvas.drawRRect(
      rr(strapTop, 12),
      gradient(strapTop, const <Color>[slate, ink], false),
    );
    canvas.drawRRect(
      rr(strapBottom, 12),
      gradient(strapBottom, const <Color>[ink, slate], false),
    );
    for (int i = 0; i < 3; i++) {
      circle(canvas, Offset(112, 12.0 + i * 9.0), 2.4, silver.withValues(alpha: 0.55));
      circle(canvas, Offset(112, 108.0 + i * 9.0), 2.4, silver.withValues(alpha: 0.55));
    }
    line(canvas, const Offset(98, 6), const Offset(98, 30), Colors.white.withValues(alpha: 0.16), 3.0);
    line(canvas, const Offset(98, 102), const Offset(98, 126), Colors.white.withValues(alpha: 0.16), 3.0);
    final Rect watch = Rect.fromCenter(center: watchCenter, width: 92, height: 104);
    canvas.drawRRect(
      rr(watch.shift(const Offset(0, 4)), 26),
      fill(ink.withValues(alpha: 0.16)),
    );
    canvas.drawRRect(rr(watch, 26), fill(ink));
    canvas.drawRRect(
      rr(Rect.fromLTWH(watch.right - 2, 48, 7, 22), 3.5),
      fill(slate),
    );
    canvas.drawRRect(
      rr(Rect.fromLTWH(watch.right - 1, 78, 5, 14), 2.5),
      fill(_accentDark),
    );
    final Rect face = watch.deflate(6);
    canvas.save();
    canvas.clipRRect(rr(face, 21));
    canvas.drawRect(
      face,
      gradient(face, const <Color>[Color(0xFF1E293B), ink], true),
    );
    circle(canvas, Offset(face.left + 18, face.top + 14), 26, _accent.withValues(alpha: 0.13));
    canvas.drawRect(
      Rect.fromLTWH(face.left + 8, face.top + 5, 18, face.height - 10),
      fill(Colors.white.withValues(alpha: 0.05)),
    );
    canvas.restore();
    canvas.drawRRect(rr(face, 21), stroke(Colors.white.withValues(alpha: 0.14), 1.0));
    for (int i = 0; i < 24; i++) {
      final double a = i * pi / 12.0;
      final bool major = i % 6 == 0;
      final double r1 = major ? 33.0 : 35.0;
      final Offset p1 = Offset(
        watchCenter.dx + cos(a) * r1,
        watchCenter.dy - 5 + sin(a) * r1,
      );
      final Offset p2 = Offset(
        watchCenter.dx + cos(a) * 37.0,
        watchCenter.dy - 5 + sin(a) * 37.0,
      );
      line(canvas, p1, p2, Colors.white.withValues(alpha: major ? 0.42 : 0.18), major ? 1.6 : 1.0);
    }
    final Rect ringRect = Rect.fromCircle(
      center: Offset(watchCenter.dx, watchCenter.dy - 5),
      radius: 29,
    );
    canvas.drawArc(ringRect, 0, pi * 2.0, false, stroke(Colors.white.withValues(alpha: 0.14), 7.0));
    final Paint ringPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -pi / 2.0,
        endAngle: pi * 1.5,
        colors: <Color>[amber, _accent, rose, amber],
      ).createShader(ringRect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawArc(
      ringRect,
      -pi / 2.0,
      pi * 2.0 * 0.80 * fillP,
      false,
      ringPaint,
    );
    final double endAngle = -pi / 2.0 + pi * 2.0 * 0.80 * fillP;
    final Offset endDot = Offset(
      watchCenter.dx + cos(endAngle) * 29.0,
      watchCenter.dy - 5 + sin(endAngle) * 29.0,
    );
    circle(canvas, endDot, 6.0, _accent.withValues(alpha: 0.25));
    circle(canvas, endDot, 3.6, Colors.white);
    final int steps = (fillP * 8000).round();
    txt(
      canvas,
      steps.toString(),
      Offset(watchCenter.dx, watchCenter.dy - 10),
      19,
      Colors.white,
      center: true,
      weight: FontWeight.w900,
    );
    txt(
      canvas,
      'steps',
      Offset(watchCenter.dx, watchCenter.dy + 6),
      8,
      silver,
      center: true,
      weight: FontWeight.w700,
    );
    drawHeart(canvas, Offset(watchCenter.dx - 15, watchCenter.dy + 36), 6.5, red);
    txt(canvas, '72', Offset(watchCenter.dx + 1, watchCenter.dy + 36), 9, Colors.white, weight: FontWeight.w800);
    final Rect info = Rect.fromLTWH(188, 24, 124, 86);
    card(canvas, info, 16, Colors.white);
    txt(canvas, 'TODAY', Offset(info.left + 15, info.top + 17), 8, muted, weight: FontWeight.w900);
    txt(canvas, '8,000', Offset(info.left + 15, info.top + 38), 22, ink, weight: FontWeight.w900);
    txt(canvas, 'of 10,000 goal', Offset(info.left + 15, info.top + 56), 8.5, slate, weight: FontWeight.w700);
    final Rect goalTrack = Rect.fromLTWH(info.left + 15, info.top + 68, 92, 6);
    canvas.drawRRect(rr(goalTrack, 3), fill(_accentSoft));
    canvas.drawRRect(
      rr(Rect.fromLTWH(goalTrack.left, goalTrack.top, goalTrack.width * 0.80 * fillP, 6), 3),
      gradient(goalTrack, <Color>[amber, _accent], false),
    );
    final double distance = fillP * 5.6;
    txt(
      canvas,
      distance.toStringAsFixed(1) + ' km',
      Offset(info.right - 14, info.top + 17),
      10,
      _accentDark,
      right: true,
      weight: FontWeight.w900,
    );
    for (int i = 0; i < 5; i++) {
      final double appear = spring(seg(0.18 + i * 0.13, 0.42 + i * 0.13));
      if (appear <= 0.0) {
        continue;
      }
      final bool leftFoot = i.isEven;
      final Offset at = Offset(
        204.0 + i * 24.0,
        leftFoot ? 124.0 : 116.0,
      );
      drawFootprint(
        canvas,
        at,
        leftFoot ? -0.18 : 0.18,
        _accent.withValues(alpha: 0.28 + i * 0.14),
        max(0.01, appear) * 0.82,
      );
    }
    radialGlow(canvas, watchCenter, 72, _accent, 0.18);
    gloss(canvas, face, 21, 0.16);
    gloss(canvas, info, 16, 0.08);
    particles(canvas, const Offset(200, 58), 7, 118, 46, amber, 12.3);
    sparkle(canvas, const Offset(306, 20), 3.6, amber, 0.55);
  }

  @override
  bool shouldRepaint(covariant MicroHealthcarePainter oldDelegate) {
    return oldDelegate.scene != scene ||
        oldDelegate.t != t ||
        oldDelegate.accent != accent ||
        oldDelegate.dark != dark ||
        oldDelegate.lite != lite;
  }
}
