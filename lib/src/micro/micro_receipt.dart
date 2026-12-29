import 'dart:math' as math;
import 'dart:typed_data' as typed_data;

import 'package:flutter/material.dart';

/// Looping thermal-receipt micro scene for a 340 x 168 canvas (t loops 0..1).
/// 0.00-0.06 idle, Print hint pulses; 0.06-0.46 paper feeds out of the dark
/// slot, printing as it goes; 0.46-0.60 full receipt holds with a slight
/// sway while the perforation appears; 0.60-0.86 tear — the stub stays in
/// the slot and the receipt falls, rotates and fades; 0.86-1.00 stub
/// retracts and the scene resets. The bottom 34px stay blank (and clipped)
/// for the host's status pill.
///
/// Rendering notes: layered soft shadows, fibrous paper texture with curl
/// shading, a glossed brushed-metal printer housing, a roller pinch at the
/// slot, and deterministic paper-fibre particles for the tear. All motion is
/// a pure function of [t], so the loop is seamless and allocation-light.
class MicroReceiptPainter extends CustomPainter {
  MicroReceiptPainter(this.t,
      {this.accent, this.dark = false, this.lite = false});

  final double t;

  /// Optional scene-accent override (host `color:`); null keeps the
  /// signature receipt orange.
  final Color? accent;

  /// Dark-theme stage: backdrop dims to warm pearl inside the deep
  /// host frame; the paper itself stays paper-white.
  final bool dark;

  /// Lite quality: fewer paper-fibre particles and texture
  /// strokes. Scene, timing and colours are unchanged.
  final bool lite;

  Color get _accent => accent ?? _orange;
  Color get _accentDeep =>
      accent == null ? _deep : Color.lerp(accent, Colors.black, 0.16)!;

  static const double _w = 340, _h = 168, _reserved = 34;
  static const double _paperX = 93, _paperW = 154;
  static const double _paperTop = 22, _paperH = 109, _tearOffset = 8;

  static const Color _ink = Color(0xFF20242B), _gray = Color(0xFF8A929E);
  static const Color _faint = Color(0xFFD8DDE3), _halo = Color(0xFFF2F6FC);
  static const Color _paper = Color(0xFFFFFEF9), _shade = Color(0xFFF6F1E6);
  static const Color _paperEdge = Color(0xFFE9E2D2);
  static const Color _dark = Color(0xFF2B2F36), _darker = Color(0xFF111318);
  static const Color _metal = Color(0xFF454C57), _metalHi = Color(0xFF7C8593);
  static const Color _orange = Color(0xFFFF7A1A), _deep = Color(0xFFF25C05);
  static const Color _green = Color(0xFF2FBF71);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _w, size.height / _h);
    final double tt = t % 1.0;
    final double feedP = _seg(tt, 0.06, 0.46);
    final double tearP = _seg(tt, 0.60, 0.86);
    canvas.drawRect(const Rect.fromLTWH(0, 0, _w, _h),
        _fill(dark ? const Color(0xFFF1E9DA) : Colors.white));
    canvas.clipRect(const Rect.fromLTWH(0, 0, _w, _h - _reserved));
    _background(canvas, tt, feedP, tearP);
    _sideUi(canvas, tt, feedP, tearP);
    _receipt(canvas, tt, feedP, tearP);
    _particles(canvas, tt, feedP, tearP);
    _printer(canvas, tt, feedP, tearP);
    canvas.restore();
  }

  // ------------------------------------------------------------------ scene

  void _background(Canvas canvas, double tt, double feedP, double tearP) {
    // Soft studio backdrop: cool vertical wash, warm centre glow.
    const Rect stage = Rect.fromLTWH(0, 0, _w, _h - _reserved);
    canvas.drawRect(
        stage,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const <Color>[Color(0xFFF3ECDD), Color(0xFFE4D9C4)]
                : const <Color>[Color(0xFFFCFDFF), Color(0xFFEDF2F8)],
          ).createShader(stage));
    for (int i = 5; i >= 1; i--) {
      _circ(canvas, 170, 78, 24.0 + i * 13, _a(_halo, 0.10 + 0.05 * i));
    }
    canvas.drawCircle(const Offset(170, 78), 61, _stroke(_a(_faint, 0.5), 1));
    canvas.drawCircle(
        const Offset(170, 78), 74, _stroke(_a(_faint, 0.22), 1));

    // Dot grid that fades away from the stage centre.
    for (double x = 14; x < _w; x += 16) {
      for (double y = 12; y < _h - _reserved - 4; y += 16) {
        final double d = math.sqrt(
            math.pow(x - 170, 2).toDouble() + math.pow(y - 74, 2).toDouble());
        final double fade = _clamp01(1.15 - d / 150);
        if (fade > 0.03) _circ(canvas, x, y, 0.8, _a(_gray, 0.15 * fade));
      }
    }

    // Grounding contact shadow beneath the hanging receipt. It deepens as
    // paper arrives and lifts away as the torn piece falls out of frame.
    final double present = _easeOut(feedP) * (1 - _seg(tearP, 0.25, 1));
    if (present > 0.01) {
      final Rect pool = Rect.fromCenter(
          center: const Offset(172, 130),
          width: 120 + 44 * present,
          height: 9 + 3 * present);
      canvas.drawOval(
          pool,
          _fill(_a(_ink, 0.10 * present))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawOval(
          pool.deflate(16),
          _fill(_a(_ink, 0.08 * present))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    }
  }

  void _sideUi(Canvas canvas, double tt, double feedP, double tearP) {
    // Left step rail: FEED -> TEAR -> DONE, with a filled progress spine.
    final int active = feedP < 1 ? 0 : (tearP < 1 ? 1 : 2);
    const List<String> steps = <String>['FEED', 'TEAR', 'DONE'];
    const List<String> nums = <String>['01', '02', '03'];
    _line(canvas, 30, 52, 30, 104, _a(_faint, 0.9), 1.4);
    final double spine = active == 0
        ? feedP * 0.5
        : active == 1
            ? 0.5 + tearP * 0.5
            : 1.0;
    if (spine > 0.01) {
      canvas.drawLine(
          const Offset(30, 52),
          Offset(30, 52 + 52 * spine),
          _stroke(_accent, 1.6)..strokeCap = StrokeCap.round);
    }
    for (int i = 0; i < steps.length; i++) {
      final double y = 52 + i * 26.0;
      final bool on = i == active;
      final bool done = i < active;
      if (on) {
        _circ(canvas, 30, y, 8, _a(_accent, 0.14));
        canvas.drawCircle(
            Offset(30, y), 6.2, _stroke(_a(_accent, 0.4), 1));
      }
      _circ(canvas, 30, y, on ? 3.6 : 2.6,
          on ? _accent : (done ? _green : _faint));
      if (done) {
        _line(canvas, 28.6, y, 29.7, y + 1.1, Colors.white, 0.9);
        _line(canvas, 29.7, y + 1.1, 31.6, y - 1.2, Colors.white, 0.9);
      } else {
        _circ(canvas, 29.2, y - 0.9, 0.9, _a(Colors.white, on ? 0.75 : 0.5));
      }
      _text(canvas, nums[i], 42, y - 7, 5, _gray, spacing: 0.8);
      _text(canvas, steps[i], 42, y - 1, 6.5, on ? _ink : _gray,
          weight: on ? FontWeight.w800 : FontWeight.w600, spacing: 1.1);
    }

    // Right orange Print / Tear hint button, pulsing when it wants a tap.
    final String label = (tt >= 0.46 && tt < 0.86) ? 'TEAR' : 'PRINT';
    const Rect btn = Rect.fromLTWH(272, 86, 56, 24);
    if (tt < 0.06 || (tt >= 0.46 && tt < 0.60)) {
      final double pulse = (tt * 5) % 1.0;
      _rr(canvas, btn.inflate(2 + pulse * 5), 16,
          _stroke(_a(_accent, 0.45 * (1 - pulse)), 1.4));
      _rr(canvas, btn.inflate(1 + pulse * 2.5), 14,
          _stroke(_a(_accent, 0.28 * (1 - pulse)), 1));
    }
    _rr(
        canvas,
        btn.translate(0, 3.5),
        12,
        _fill(_a(_accentDeep, 0.30))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5));
    _rr(canvas, btn.translate(0, 1.2), 12, _fill(_a(_accentDeep, 0.35)));
    _rr(
        canvas,
        btn,
        12,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFFFF9A3D), _accent, _accentDeep],
            stops: <double>[0, 0.45, 1],
          ).createShader(btn));
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(btn, const Radius.circular(12)));
    // Glass gloss sweeping the top half of the pill.
    final Path gloss = Path()
      ..moveTo(btn.left - 6, btn.top + 10)
      ..quadraticBezierTo(btn.center.dx, btn.top - 3, btn.right + 6, btn.top + 8)
      ..lineTo(btn.right + 6, btn.top - 4)
      ..lineTo(btn.left - 6, btn.top - 4)
      ..close();
    canvas.drawPath(gloss, _fill(_a(Colors.white, 0.28)));
    canvas.drawRect(Rect.fromLTWH(btn.left, btn.bottom - 3, btn.width, 3),
        _fill(_a(_accentDeep, 0.35)));
    canvas.restore();
    _rr(canvas, btn, 12, _stroke(_a(Colors.white, 0.35), 0.8));
    final Path glyph = Path()
      ..moveTo(283, 93)
      ..lineTo(289, 98)
      ..lineTo(283, 103)
      ..close();
    canvas.drawPath(glyph.shift(const Offset(0, 0.8)),
        _fill(_a(_accentDeep, 0.45)));
    canvas.drawPath(glyph, _fill(Colors.white));
    _text(canvas, label, 308, 94.5, 7.5, Colors.white,
        weight: FontWeight.w800, align: TextAlign.center, spacing: 1.2);
    _text(canvas, 'tap', 300, 114, 5.5, _gray,
        align: TextAlign.center, spacing: 1.4);

    // Success badge that pops in once the tear completes.
    final double pop = _easeOutBack(_seg(tt, 0.84, 0.94));
    if (pop > 0.01) {
      final double r = 9 * pop;
      _circ(canvas, 300, 52, r + 3.5, _a(_green, 0.16 * pop));
      canvas.drawCircle(
          Offset(300, 53.5),
          r,
          _fill(_a(_ink, 0.16 * pop))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5));
      _circ(canvas, 300, 52, r, _a(_green, pop));
      _circ(canvas, 300 - r * 0.32, 52 - r * 0.38, r * 0.34,
          _a(Colors.white, 0.35 * pop));
      final Paint tick = _stroke(_a(Colors.white, pop), 1.8)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final Path check = Path()
        ..moveTo(300 - r * 0.42, 52)
        ..lineTo(300 - r * 0.12, 52 + r * 0.36)
        ..lineTo(300 + r * 0.46, 52 - r * 0.38);
      canvas.drawPath(check, tick);
    }

    // Dashed hint arrow from the button up to the perforation while holding.
    final double hint = _seg(tt, 0.46, 0.54) * (1 - _seg(tt, 0.58, 0.64));
    if (hint > 0.01) {
      final Path curve = Path()
        ..moveTo(270, 90)
        ..quadraticBezierTo(262, 58, 252, 38);
      for (final metric in curve.computeMetrics()) {
        for (double d = 0; d < metric.length; d += 6.5) {
          canvas.drawPath(metric.extractPath(d, math.min(d + 3.5, metric.length)),
              _stroke(_a(_accent, 0.75 * hint), 1.2));
        }
      }
      final Path head = Path()
        ..moveTo(252, 36)
        ..lineTo(246, 41)
        ..lineTo(254, 44)
        ..close();
      canvas.drawPath(head, _fill(_a(_accent, 0.85 * hint)));
    }
  }

  void _receipt(Canvas canvas, double tt, double feedP, double tearP) {
    // Thermal feed: eased, with tiny stepped pauses like a real print head.
    final double feed =
        _easeInOut(feedP) + math.sin(feedP * math.pi * 10) * 0.004 * (1 - feedP);
    final double length = _paperH * _clamp01(feed);
    final double sway = math.sin(tt * math.pi * 6) * 0.007 * feedP * (1 - tearP);
    final double jitterX = feedP > 0 && feedP < 1 ? math.sin(tt * math.pi * 40) * 0.35 : 0;
    // Anticipation: the sheet is tugged down and skews a touch before it rips.
    final double tug = _seg(tt, 0.555, 0.60);
    final double sheen = _seg(tt, 0.46, 0.62);

    if (tearP <= 0) {
      if (length > 1) {
        _piece(canvas,
            x: _paperX + jitterX,
            y: _paperTop + 1.6 * tug * tug,
            h: length,
            contentDy: 0,
            alpha: 1,
            topJag: false,
            rotation: sway + 0.012 * tug,
            skew: -0.02 * tug,
            lift: 0,
            sheen: sheen);
      }
    } else {
      // Two pieces: the stub left in the slot (with a recoil wobble) and the
      // torn-off receipt, which snaps free, flutters, then falls under gravity.
      final double stubH = _tearOffset * (1 - _seg(tt, 0.72, 0.88));
      if (stubH > 0.6) {
        final double recoil =
            math.sin(tearP * math.pi * 7) * 0.02 * (1 - _seg(tearP, 0, 0.5));
        _piece(canvas,
            x: _paperX,
            y: _paperTop,
            h: stubH,
            contentDy: 0,
            alpha: 1,
            topJag: false,
            rotation: recoil,
            skew: 0,
            lift: 0,
            sheen: 0);
      }
      final double gap = 9 * _easeOutBack(_seg(tearP, 0, 0.28));
      final double fallP = _seg(tearP, 0.08, 1);
      final double alpha = 1 - _seg(tearP, 0.42, 1);
      if (alpha > 0.01) {
        final double flutter =
            math.sin(tearP * math.pi * 5.5) * 0.045 * (1 - tearP) * tearP * 4;
        _piece(canvas,
            x: _paperX + 14 * _easeOut(_seg(tearP, 0, 0.8)) +
                math.sin(tearP * math.pi * 3) * 2.5 * (1 - tearP),
            y: _paperTop + _tearOffset + gap + 34 * fallP * fallP,
            h: _paperH - _tearOffset,
            contentDy: -_tearOffset,
            alpha: alpha,
            topJag: true,
            rotation: sway + 0.14 * _easeOut(_seg(tearP, 0, 0.7)) + flutter,
            skew: 0.03 * math.sin(tearP * math.pi * 4) * (1 - tearP),
            lift: fallP,
            sheen: 1);
      }
    }

    // Perforation line + travelling scissors just before the tear.
    final double perf = _seg(tt, 0.48, 0.56) * (1 - _seg(tt, 0.60, 0.64));
    if (perf > 0.01) {
      final double y = _paperTop + _tearOffset + 1.6 * tug * tug;
      _dashed(canvas, _paperX + 3, _paperX + _paperW - 3, y, _accent, perf, 4, 3, 1.1);
      _scissors(canvas, _lerp(_paperX + 8, _paperX + _paperW - 10, _seg(tt, 0.50, 0.60)), y, perf);
    }
  }

  /// Deterministic paper-fibre particles: a small burst along the tear line,
  /// plus faint dust drifting from the slot while the head is printing.
  void _particles(Canvas canvas, double tt, double feedP, double tearP) {
    if (feedP > 0 && feedP < 1) {
      for (int i = 0; i < (lite ? 7 : 14); i++) {
        final double life = (tt * 2.2 + _rand(i * 3 + 1)) % 1.0;
        final double px = _paperX + 6 + _rand(i * 7 + 2) * (_paperW - 12) +
            math.sin((tt + i) * math.pi * 2) * 2;
        final double py = _paperTop + 3 + life * 16;
        _circ(canvas, px, py, 0.7 + _rand(i + 40) * 0.7,
            _a(_gray, 0.20 * (1 - life)));
      }
    }
    if (tearP <= 0 || tearP >= 0.72) return;
    for (int i = 0; i < (lite ? 15 : 30); i++) {
      final double seedA = _rand(i * 11 + 5);
      final double seedB = _rand(i * 17 + 9);
      final double seedC = _rand(i * 23 + 3);
      final double life = _clamp01(tearP / 0.72 + seedC * 0.08);
      final double ox = _paperX + 4 + seedA * (_paperW - 8);
      final double vx = (seedB - 0.5) * 34 + 10;
      final double vy = -14 - seedC * 20;
      final double px = ox + vx * life + math.sin(life * 9 + i) * 2.2;
      final double py = _paperTop + _tearOffset + vy * life + 58 * life * life;
      final double alpha = (1 - life) * 0.9;
      if (alpha <= 0.02) continue;
      final Color tone = i % 7 == 0
          ? _accent
          : (i % 3 == 0 ? _paperEdge : _paper);
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(seedA * math.pi + life * (4 + seedB * 6));
      final double w = 1.6 + seedB * 2.6;
      canvas.drawRect(Rect.fromCenter(
          center: Offset.zero, width: w, height: 0.9 + seedC * 0.8),
          _fill(_a(tone, alpha)));
      canvas.restore();
    }
  }

  void _piece(Canvas canvas,
      {required double x,
      required double y,
      required double h,
      required double contentDy,
      required double alpha,
      required bool topJag,
      required double rotation,
      required double skew,
      required double lift,
      required double sheen}) {
    canvas.save();
    final Offset pivot = Offset(x + _paperW / 2, y);
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(rotation);
    if (skew != 0) canvas.transform(_skewX(skew));
    canvas.translate(-pivot.dx, -pivot.dy);

    final Path path = _paperPath(x, y, _paperW, h, topJag: topJag);

    // Layered depth: a wide ambient shadow plus a tighter contact shadow.
    // Both spread, soften and fade as the torn piece lifts and falls.
    canvas.drawPath(
        path.shift(Offset(3 + 7 * lift, 6 + 10 * lift)),
        _fill(_a(_ink, 0.13 * alpha * (1 - 0.55 * lift)))
          ..maskFilter =
              MaskFilter.blur(BlurStyle.normal, 5 + 6 * lift));
    canvas.drawPath(
        path.shift(Offset(1.5 + 3 * lift, 3 + 5 * lift)),
        _fill(_a(_ink, 0.16 * alpha * (1 - 0.6 * lift)))
          ..maskFilter =
              MaskFilter.blur(BlurStyle.normal, 2.5 + 3 * lift));

    canvas.save();
    canvas.clipPath(path);
    final Rect body = Rect.fromLTWH(x, y, _paperW, h);

    // Base stock: warm vertical falloff, brighter where it leaves the slot.
    canvas.drawRect(
        body,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              _a(Colors.white, alpha),
              _a(_paper, alpha),
              _a(_shade, alpha),
            ],
            stops: const <double>[0, 0.35, 1],
          ).createShader(body));

    // Curl shading across the width: shaded edges, lit belly, soft valley.
    canvas.drawRect(
        body,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[
              _a(_ink, 0.10 * alpha),
              _a(_ink, 0.015 * alpha),
              _a(Colors.white, 0.35 * alpha),
              _a(_ink, 0.03 * alpha),
              _a(_ink, 0.13 * alpha),
            ],
            stops: const <double>[0, 0.10, 0.42, 0.82, 1],
          ).createShader(body));

    // Fibrous texture: short deterministic strokes and specks in the stock.
    for (int i = 0; i < (lite ? 36 : 110); i++) {
      final double fx = x + 2 + _rand(i * 13 + 1) * (_paperW - 4);
      final double fy = y + _rand(i * 29 + 7) * h;
      final double len = 1.5 + _rand(i * 7 + 3) * 3.5;
      final double ang = _rand(i * 19 + 11) * math.pi;
      final bool bright = i.isEven;
      canvas.drawLine(
          Offset(fx, fy),
          Offset(fx + math.cos(ang) * len, fy + math.sin(ang) * len * 0.35),
          _stroke(_a(bright ? Colors.white : _gray,
              (bright ? 0.5 : 0.10) * alpha), 0.55));
    }
    for (int i = 0; i < (lite ? 16 : 46); i++) {
      final double fx = x + 2 + _rand(i * 31 + 17) * (_paperW - 4);
      final double fy = y + _rand(i * 41 + 5) * h;
      _circ(canvas, fx, fy, 0.45 + _rand(i + 90) * 0.5,
          _a(_gray, 0.10 * alpha));
    }

    // Faint thermal print bands and a fresh-ink darkening near the slot.
    for (double by = y + 12; by < y + h; by += 12) {
      canvas.drawRect(Rect.fromLTWH(x, by, _paperW, 1),
          _fill(_a(_gray, 0.045 * alpha)));
    }
    final Rect fresh = Rect.fromLTWH(x, y, _paperW, math.min(16, h));
    canvas.drawRect(
        fresh,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[_a(_ink, 0.07 * alpha), _a(_ink, 0)],
          ).createShader(fresh));

    _receiptContent(canvas, x, y + contentDy, alpha);

    // Diagonal sheen that sweeps once the print is complete / falling.
    if (sheen > 0.01) {
      final double sx = x - 50 + (_paperW + 100) * _easeInOut(sheen);
      final Path band = Path()
        ..moveTo(sx, y + h)
        ..lineTo(sx + 34, y)
        ..lineTo(sx + 58, y)
        ..lineTo(sx + 24, y + h)
        ..close();
      canvas.drawPath(band, _fill(_a(Colors.white, 0.20 * alpha)));
      final Path band2 = Path()
        ..moveTo(sx + 62, y + h)
        ..lineTo(sx + 84, y)
        ..lineTo(sx + 92, y)
        ..lineTo(sx + 70, y + h)
        ..close();
      canvas.drawPath(band2, _fill(_a(Colors.white, 0.10 * alpha)));
    }

    // Bottom curl: shadow gathering above the cut edge, lit lip below it.
    if (h > 14) {
      final Rect curl = Rect.fromLTWH(x, y + h - 13, _paperW, 10);
      canvas.drawRect(
          curl,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[_a(_ink, 0), _a(_ink, 0.09 * alpha)],
            ).createShader(curl));
      canvas.drawRect(Rect.fromLTWH(x, y + h - 3.4, _paperW, 1.1),
          _fill(_a(Colors.white, 0.55 * alpha)));
    }
    canvas.restore();

    // Edge definition: warm outline, bright left rim, shaded right rim.
    canvas.drawPath(path, _stroke(_a(_paperEdge, alpha), 0.9));
    _line(canvas, x + 0.6, y + 2, x + 0.6, y + h - 3,
        _a(Colors.white, 0.8 * alpha), 0.9);
    _line(canvas, x + _paperW - 0.6, y + 2, x + _paperW - 0.6, y + h - 3,
        _a(_ink, 0.14 * alpha), 0.9);
    canvas.restore();
  }

  void _receiptContent(Canvas canvas, double x, double y, double alpha) {
    final double cx = x + _paperW / 2, left = x + 11, right = x + _paperW - 11;
    Color c(Color base) => _a(base, alpha);

    // Studio mark: glossed dark tile with an orange spring coil.
    final Rect tile = Rect.fromLTWH(cx - 56, y + 9, 13, 13);
    _rr(canvas, tile.translate(0, 1),
        3.5, _fill(_a(_ink, 0.18 * alpha)));
    _rr(
        canvas,
        tile,
        3.5,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[c(_metal), c(_ink)],
          ).createShader(tile));
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(tile, const Radius.circular(3.5)));
    canvas.drawRect(Rect.fromLTWH(tile.left, tile.top, tile.width, 5),
        _fill(_a(Colors.white, 0.20 * alpha)));
    canvas.restore();
    final Path coil = Path()..moveTo(tile.left + 3, tile.top + 3.5);
    for (int i = 1; i <= 4; i++) {
      coil.lineTo(tile.left + 3 + i * 1.75, tile.top + (i.isOdd ? 9.5 : 3.5));
    }
    canvas.drawPath(coil.shift(const Offset(0, 0.6)),
        _stroke(_a(_accentDeep, 0.5 * alpha), 1.3)..strokeCap = StrokeCap.round);
    canvas.drawPath(coil, _stroke(c(_accent), 1.3)..strokeCap = StrokeCap.round);
    _text(canvas, 'SPRING STUDIO', cx + 9, y + 10, 9.5, c(_ink),
        weight: FontWeight.w900, align: TextAlign.center, spacing: 1.1);
    _text(canvas, 'ORDER #0482', cx, y + 21, 5.8, c(_gray),
        weight: FontWeight.w700, align: TextAlign.center, spacing: 1.6);
    _dashed(canvas, left, right, y + 27, _gray, 0.55 * alpha, 3, 2.5, 0.8);
    _text(canvas, 'ITEM', left, y + 30, 4.8, c(_gray),
        weight: FontWeight.w700, spacing: 1);
    _text(canvas, 'AMOUNT', right, y + 30, 4.8, c(_gray),
        weight: FontWeight.w700, align: TextAlign.right, spacing: 1);

    const List<List<String>> items = <List<String>>[
      <String>['Iced Spanish Latte', '\$5.50'],
      <String>['Matcha Oat Cortado', '\$6.00'],
      <String>['2x Almond Croissant', '\$7.00'],
    ];
    for (int i = 0; i < items.length; i++) {
      final double ry = y + 36 + i * 7.0;
      if (i.isOdd) {
        _rr(canvas, Rect.fromLTWH(left - 3, ry - 0.6, right - left + 6, 7),
            2, _fill(_a(_ink, 0.035 * alpha)));
      }
      _text(canvas, items[i][0], left, ry, 6.3, c(_ink),
          weight: FontWeight.w600, family: 'monospace');
      _text(canvas, items[i][1], right, ry, 6.3, c(_ink),
          weight: FontWeight.w600, align: TextAlign.right, family: 'monospace');
      for (double dx = left + 86; dx < right - 30; dx += 4) {
        _circ(canvas, dx, ry + 5.4, 0.7, c(_faint)); // dotted leader
      }
    }

    _dashed(canvas, left, right, y + 55, _gray, 0.55 * alpha, 3, 2.5, 0.8);
    _moneyRow(canvas, 'Subtotal', '\$17.62', left, right, y + 58, alpha);
    _moneyRow(canvas, 'Tax', '\$0.88', left, right, y + 64, alpha);

    // Total pill: warm gradient, hairline border, top gloss.
    final Rect total = Rect.fromLTWH(left - 3, y + 70, right - left + 6, 11.5);
    _rr(canvas, total.translate(0, 1), 3,
        _fill(_a(_accentDeep, 0.14 * alpha)));
    _rr(
        canvas,
        total,
        3,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[
              _a(_accent, 0.10 * alpha),
              _a(_accent, 0.20 * alpha),
              _a(_accent, 0.10 * alpha),
            ],
          ).createShader(total));
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(total, const Radius.circular(3)));
    canvas.drawRect(
        Rect.fromLTWH(total.left, total.top, total.width, 4.5),
        _fill(_a(Colors.white, 0.30 * alpha)));
    canvas.restore();
    _rr(canvas, total, 3, _stroke(_a(_accent, 0.35 * alpha), 0.7));
    _text(canvas, 'TOTAL', left, y + 72, 7.5, c(_ink),
        weight: FontWeight.w900, spacing: 1.2);
    _text(canvas, '\$18.50', right, y + 71.4, 8.6, c(_ink),
        weight: FontWeight.w900, align: TextAlign.right, family: 'monospace');

    _star(canvas, cx - 52, y + 87, 3, _a(_accent, alpha));
    _star(canvas, cx + 52, y + 87, 3, _a(_accent, alpha));
    _text(canvas, 'HAVE A NICE DAY', cx, y + 83.5, 6.2, c(_ink),
        weight: FontWeight.w800, align: TextAlign.center, spacing: 1.5);
    _barcode(canvas, cx, y + 91, alpha);
    _text(canvas, '0 4 8 2   1 8 5 0', cx, y + 101, 4.6, c(_gray),
        align: TextAlign.center, family: 'monospace', spacing: 0.6);
  }

  void _moneyRow(Canvas canvas, String label, String value, double left,
      double right, double y, double alpha) {
    _text(canvas, label, left, y, 6, _a(_gray, alpha),
        weight: FontWeight.w600, family: 'monospace');
    _text(canvas, value, right, y, 6, _a(_ink, alpha),
        weight: FontWeight.w600, align: TextAlign.right, family: 'monospace');
  }

  void _barcode(Canvas canvas, double cx, double y, double alpha) {
    const List<int> bars = <int>[2, 1, 3, 1, 1, 2, 1, 3, 2, 1, 1, 1, 3, 1, 2, 2, 1, 3, 1, 1, 2, 1];
    double total = 0;
    for (final int b in bars) {
      total += b + 1.4;
    }
    double bx = cx - total / 2;
    for (int i = 0; i < bars.length; i++) {
      // Guard bars run taller; ink density varies a touch bar to bar.
      final bool guard = i == 0 || i == bars.length ~/ 2 || i == bars.length - 1;
      canvas.drawRect(
          Rect.fromLTWH(bx, y, bars[i].toDouble(), guard ? 10.5 : 9),
          _fill(_a(_ink, alpha * (0.88 + 0.12 * _rand(i * 3 + 2)))));
      bx += bars[i] + 1.4;
    }
  }

  void _printer(Canvas canvas, double tt, double feedP, double tearP) {
    const Rect housing = Rect.fromLTWH(76, 5, 188, 20);

    // Cast shadow: broad ambient pool plus a tight contact line.
    _rr(
        canvas,
        housing.translate(0, 4.5),
        8,
        _fill(_a(_ink, 0.20))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    _rr(
        canvas,
        housing.translate(0, 2),
        7,
        _fill(_a(_ink, 0.22))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5));

    // Housing body: brushed dark metal with a lit crown and dark belly.
    _rr(
        canvas,
        housing,
        7,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[_metal, _dark, _darker],
            stops: <double>[0, 0.38, 1],
          ).createShader(housing));
    canvas.save();
    canvas.clipRRect(
        RRect.fromRectAndRadius(housing, const Radius.circular(7)));
    // Fine horizontal brushing.
    for (double by = housing.top + 1.6; by < housing.bottom; by += 1.7) {
      canvas.drawRect(Rect.fromLTWH(housing.left, by, housing.width, 0.55),
          _fill(_a(Colors.white, 0.035)));
    }
    // Diagonal gloss sheen, drifting very slowly for a living surface.
    final double drift = math.sin(tt * math.pi * 2) * 9;
    final Path sheen = Path()
      ..moveTo(118 + drift, housing.bottom)
      ..lineTo(158 + drift, housing.top)
      ..lineTo(196 + drift, housing.top)
      ..lineTo(156 + drift, housing.bottom)
      ..close();
    canvas.drawPath(
        sheen,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[
              _a(Colors.white, 0),
              _a(Colors.white, 0.13),
              _a(Colors.white, 0),
            ],
          ).createShader(sheen.getBounds()));
    // Crown highlight and lower rim light.
    canvas.drawRect(
        Rect.fromLTWH(housing.left, housing.top, housing.width, 5),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[_a(Colors.white, 0.26), _a(Colors.white, 0)],
          ).createShader(
              Rect.fromLTWH(housing.left, housing.top, housing.width, 5)));
    canvas.drawRect(
        Rect.fromLTWH(housing.left, housing.bottom - 2.2, housing.width, 2.2),
        _fill(_a(_metalHi, 0.20)));
    canvas.restore();
    _rr(canvas, housing, 7, _stroke(_a(Colors.white, 0.14), 0.8));
    _line(canvas, 84, 6.2, 256, 6.2, _a(Colors.white, 0.30), 1);

    // Orange end caps with their own gloss and seam shadow.
    for (final double capX in <double>[76, 258]) {
      final Rect cap = Rect.fromLTWH(capX, 5, 6, 20);
      _rr(
          canvas,
          cap,
          3,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[Color(0xFFFF9A3D), _accent, _accentDeep],
            ).createShader(cap));
      _line(canvas, capX + 1.6, 7.5, capX + 1.6, 22.5,
          _a(Colors.white, 0.45), 1);
      _line(canvas, capX + (capX < 170 ? 6 : 0), 6.5,
          capX + (capX < 170 ? 6 : 0), 23.5, _a(_darker, 0.55), 0.8);
    }

    // Engraved label plate.
    final Rect plate = Rect.fromLTWH(116, 7.2, 108, 8.6);
    _rr(canvas, plate, 4, _fill(_a(Colors.black, 0.28)));
    _rr(canvas, plate.translate(0, 0.7), 4,
        _stroke(_a(Colors.white, 0.10), 0.7));
    _text(canvas, 'SPRING - THERMAL 80MM', 170, 8.9, 5,
        _a(Colors.white, 0.62),
        weight: FontWeight.w700, align: TextAlign.center, spacing: 1.6);

    // Vent slits flanking the plate.
    for (int i = 0; i < 3; i++) {
      for (final double vx in <double>[96.0 + i * 4.4, 234.0 + i * 4.4]) {
        _rr(canvas, Rect.fromLTWH(vx, 8.4, 2.2, 5.4), 1.1,
            _fill(_a(Colors.black, 0.4)));
        _line(canvas, vx + 0.5, 8.8, vx + 0.5, 13.4,
            _a(Colors.white, 0.14), 0.6);
      }
    }

    // Status LED: amber while feeding / tearing, green when ready. Glass dome
    // with halo, inner core and a specular dot.
    final bool busy = (feedP > 0 && feedP < 1) || (tearP > 0 && tearP < 1);
    final Color led = busy ? _accent : _green;
    final double glow = 0.55 + 0.45 * math.sin(tt * math.pi * 8).abs();
    _circ(canvas, 248, 11, 6.5, _a(led, 0.13 * glow));
    _circ(canvas, 248, 11, 4.5, _a(led, 0.24 * glow));
    _circ(canvas, 248, 11, 2.5, _a(_darker, 0.85));
    _circ(canvas, 248, 11, 2.1, led);
    _circ(canvas, 248, 11, 1.1, _a(Colors.white, 0.55 * glow));
    _circ(canvas, 247.3, 10.3, 0.55, _a(Colors.white, 0.9));

    // Machined screws with a rotated slot and rim light.
    for (int s = 0; s < 2; s++) {
      final double screwX = s == 0 ? 88 : 232;
      _circ(canvas, screwX, 11.4, 2.0, _a(Colors.black, 0.45));
      _circ(canvas, screwX, 11, 1.9, _metalHi);
      _circ(canvas, screwX, 11, 1.35, _metal);
      final double ang = s == 0 ? 0.6 : -0.35;
      canvas.drawLine(
          Offset(screwX - math.cos(ang) * 1.25, 11 - math.sin(ang) * 1.25),
          Offset(screwX + math.cos(ang) * 1.25, 11 + math.sin(ang) * 1.25),
          _stroke(_a(_darker, 0.9), 0.75)..strokeCap = StrokeCap.round);
      _circ(canvas, screwX - 0.6, 10.4, 0.45, _a(Colors.white, 0.65));
    }

    // The dark slot the paper feeds from: recessed throat, pinch roller,
    // warm print-head glow while feeding, and metallic cutter teeth below.
    const Rect slot = Rect.fromLTWH(90, 17, 160, 5.5);
    _rr(
        canvas,
        slot,
        2.75,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Colors.black, Color(0xFF1A1D22), Colors.black],
          ).createShader(slot));
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(slot, const Radius.circular(2.75)));
    // Rubber pinch roller, its grip ribs scrolling while paper feeds.
    final Rect roller = Rect.fromLTWH(92, 18.6, 156, 3.4);
    canvas.drawRect(
        roller,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              _a(_metalHi, 0.55),
              _a(_metal, 0.35),
              _a(Colors.black, 0.5),
            ],
          ).createShader(roller));
    final double ribShift = (feedP * 90) % 7;
    for (double rx = 92 - ribShift; rx < 248; rx += 7) {
      canvas.drawRect(Rect.fromLTWH(rx, 18.6, 1.1, 3.4),
          _fill(_a(Colors.black, 0.30)));
    }
    if (feedP > 0 && feedP < 1) {
      // Warm print-head glow inside the slot while feeding.
      final Rect heat = Rect.fromLTWH(94, 20.4, 152 * feedP, 1.4);
      canvas.drawRect(
          heat,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: <Color>[_a(_accentDeep, 0.85), _a(_accent, 0.85)],
            ).createShader(heat));
      canvas.drawRect(Rect.fromLTWH(94, 19.6, 152 * feedP, 2.8),
          _fill(_a(_accent, 0.16)));
    }
    canvas.restore();
    _line(canvas, 94, 17.7, 246, 17.7, _a(Colors.white, 0.18), 0.8);
    _line(canvas, 94, 22.3, 246, 22.3, _a(Colors.white, 0.10), 0.7);

    // Cutter teeth: brushed steel triangles with a lit leading edge.
    for (double tx = 96; tx < 246; tx += 6) {
      final Path tri = Path()
        ..moveTo(tx, 22.6)
        ..lineTo(tx + 3, 22.6)
        ..lineTo(tx + 1.5, 24.4)
        ..close();
      canvas.drawPath(
          tri,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[_a(_metalHi, 0.85), _a(_metal, 0.7)],
            ).createShader(tri.getBounds()));
      _line(canvas, tx + 0.4, 22.8, tx + 1.5, 24.1,
          _a(Colors.white, 0.55), 0.55);
    }
  }

  // -------------------------------------------------------------- helpers

  Path _paperPath(double x, double y, double w, double h, {required bool topJag}) {
    const int teeth = 22;
    final double tw = w / teeth;
    // Irregular fibre tear: tooth depth varies deterministically so neither
    // edge reads as a perfect machine zigzag.
    double depthAt(int i, int salt) => 1.6 + _rand(i * 7 + salt) * 2.4;
    final Path path = Path()..moveTo(x, y + (topJag ? depthAt(0, 3) : 0));
    if (topJag) {
      for (int i = 1; i <= teeth; i++) {
        path.lineTo(x + tw * i, y + (i.isOdd ? _rand(i * 5 + 1) * 1.1 : depthAt(i, 3)));
      }
    } else {
      path.lineTo(x + w, y);
    }
    path.lineTo(x + w, y + h - depthAt(teeth, 21));
    for (int i = teeth - 1; i >= 0; i--) {
      path.lineTo(
          x + tw * i, y + h - (i.isOdd ? depthAt(i, 21) : _rand(i * 5 + 9) * 1.1));
    }
    return path..close();
  }

  void _dashed(Canvas canvas, double x1, double x2, double y, Color color,
      double alpha, double dash, double gap, double width) {
    for (double x = x1; x < x2; x += dash + gap) {
      _line(canvas, x, y, math.min(x + dash, x2), y, _a(color, alpha), width);
    }
  }

  void _scissors(Canvas canvas, double x, double y, double alpha) {
    // Soft shadow first, then steel blades with orange-ringed handles.
    final Paint shadow = _stroke(_a(_ink, 0.22 * alpha), 1.1)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x - 4, y - 2.6), Offset(x + 4.5, y + 3.4), shadow);
    canvas.drawLine(Offset(x - 4, y + 4.2), Offset(x + 4.5, y - 1.8), shadow);
    final Paint blade = _stroke(_a(_metal, alpha), 1.15)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x - 4, y - 3.4), Offset(x + 4.5, y + 2.6), blade);
    canvas.drawLine(Offset(x - 4, y + 3.4), Offset(x + 4.5, y - 2.6), blade);
    _circ(canvas, x, y, 0.85, _a(_accentDeep, alpha));
    final Paint ring = _stroke(_a(_accentDeep, alpha), 1.15);
    canvas.drawCircle(Offset(x - 5.4, y - 3.8), 1.9, ring);
    canvas.drawCircle(Offset(x - 5.4, y + 3.8), 1.9, ring);
  }

  void _star(Canvas canvas, double cx, double cy, double r, Color color) {
    final Path path = Path();
    for (int i = 0; i < 8; i++) {
      final double rad = i.isEven ? r : r * 0.38;
      final double ang = -math.pi / 2 + i * math.pi / 4;
      final Offset p = Offset(cx + math.cos(ang) * rad, cy + math.sin(ang) * rad);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path..close(), _fill(color));
  }

  void _text(Canvas canvas, String s, double x, double y, double size, Color color,
      {FontWeight weight = FontWeight.w500,
      TextAlign align = TextAlign.left,
      double spacing = 0,
      String? family}) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
            fontSize: size, fontWeight: weight, color: color,
            letterSpacing: spacing, fontFamily: family, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final double dx = align == TextAlign.center
        ? x - painter.width / 2
        : align == TextAlign.right
            ? x - painter.width
            : x;
    painter.paint(canvas, Offset(dx, y));
  }

  static Paint _fill(Color color) => Paint()..color = color;

  static Paint _stroke(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..color = color;

  void _rr(Canvas canvas, Rect rect, double radius, Paint paint) =>
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)), paint);

  void _circ(Canvas canvas, double x, double y, double r, Color color) =>
      canvas.drawCircle(Offset(x, y), r, _fill(color));

  void _line(Canvas canvas, double x1, double y1, double x2, double y2,
          Color color, double width) =>
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), _stroke(color, width));

  static Color _a(Color color, double alpha) => color.withValues(alpha: _clamp01(alpha));

  static double _clamp01(double v) => v.clamp(0.0, 1.0).toDouble();

  static double _seg(double t, double a, double b) => _clamp01((t - a) / (b - a));

  static double _lerp(double a, double b, double p) => a + (b - a) * p;

  /// Deterministic 0..1 hash so texture and particles are stable per frame.
  static double _rand(int seed) {
    final double v = math.sin(seed * 127.1 + 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  /// Column-major 4x4 matrix for a horizontal skew (paper flex while tearing).
  static typed_data.Float64List _skewX(double k) =>
      typed_data.Float64List.fromList(<double>[
        1, 0, 0, 0,
        k, 1, 0, 0,
        0, 0, 1, 0,
        0, 0, 0, 1,
      ]);

  static double _easeOut(double v) => 1 - math.pow(1 - v, 3).toDouble();

  static double _easeOutBack(double v) {
    const double c = 1.70158;
    final double u = v - 1;
    return 1 + (c + 1) * u * u * u + c * u * u;
  }

  static double _easeInOut(double v) =>
      v < 0.5 ? 4 * v * v * v : 1 - math.pow(-2 * v + 2, 3).toDouble() / 2;

  @override
  bool shouldRepaint(covariant MicroReceiptPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.accent != accent ||
      oldDelegate.dark != dark ||
      oldDelegate.lite != lite;
}
