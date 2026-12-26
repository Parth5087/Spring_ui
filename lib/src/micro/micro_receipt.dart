import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Looping thermal-receipt micro scene for a 340 x 168 canvas (t loops 0..1).
/// 0.00-0.06 idle, Print hint pulses; 0.06-0.46 paper feeds out of the dark
/// slot, printing as it goes; 0.46-0.60 full receipt holds with a slight
/// sway while the perforation appears; 0.60-0.86 tear — the stub stays in
/// the slot and the receipt falls, rotates and fades; 0.86-1.00 stub
/// retracts and the scene resets. The bottom 34px stay blank (and clipped)
/// for the host's status pill.
class MicroReceiptPainter extends CustomPainter {
  MicroReceiptPainter(this.t);

  final double t;

  static const double _w = 340, _h = 168, _reserved = 34;
  static const double _paperX = 93, _paperW = 154;
  static const double _paperTop = 22, _paperH = 109, _tearOffset = 8;

  static const Color _ink = Color(0xFF20242B), _gray = Color(0xFF8A929E);
  static const Color _faint = Color(0xFFD8DDE3), _halo = Color(0xFFF2F6FC);
  static const Color _paper = Color(0xFFFFFEF9), _shade = Color(0xFFF6F1E6);
  static const Color _dark = Color(0xFF2B2F36), _darker = Color(0xFF111318);
  static const Color _orange = Color(0xFFFF7A1A), _deep = Color(0xFFF25C05);
  static const Color _green = Color(0xFF2FBF71);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _w, size.height / _h);
    final double tt = t % 1.0;
    final double feedP = _seg(tt, 0.06, 0.46);
    final double tearP = _seg(tt, 0.60, 0.86);
    canvas.drawRect(const Rect.fromLTWH(0, 0, _w, _h), _fill(Colors.white));
    canvas.clipRect(const Rect.fromLTWH(0, 0, _w, _h - _reserved));
    _background(canvas);
    _sideUi(canvas, tt, feedP, tearP);
    _receipt(canvas, tt, feedP, tearP);
    _printer(canvas, tt, feedP, tearP);
    canvas.restore();
  }

  // ------------------------------------------------------------------ scene

  void _background(Canvas canvas) {
    _circ(canvas, 170, 80, 60, _halo);
    canvas.drawCircle(const Offset(170, 80), 60, _stroke(_a(_faint, 0.55), 1));
    for (double x = 14; x < _w; x += 16) {
      for (double y = 12; y < _h - _reserved - 4; y += 16) {
        _circ(canvas, x, y, 0.8, _a(_gray, 0.16));
      }
    }
  }

  void _sideUi(Canvas canvas, double tt, double feedP, double tearP) {
    // Left step rail: FEED -> TEAR -> DONE.
    final int active = feedP < 1 ? 0 : (tearP < 1 ? 1 : 2);
    const List<String> steps = <String>['FEED', 'TEAR', 'DONE'];
    _line(canvas, 30, 52, 30, 104, _a(_faint, 0.9), 1);
    for (int i = 0; i < steps.length; i++) {
      final double y = 52 + i * 26.0;
      final bool on = i == active;
      if (on) _circ(canvas, 30, y, 7, _a(_orange, 0.16));
      _circ(canvas, 30, y, on ? 3.4 : 2.4, on ? _orange : _faint);
      _text(canvas, '0${i + 1}', 42, y - 7, 5, _gray, spacing: 0.8);
      _text(canvas, steps[i], 42, y - 1, 6.5, on ? _ink : _gray,
          weight: on ? FontWeight.w800 : FontWeight.w600, spacing: 1.1);
    }

    // Right orange Print / Tear hint button, pulsing when it wants a tap.
    final String label = (tt >= 0.46 && tt < 0.86) ? 'TEAR' : 'PRINT';
    const Rect btn = Rect.fromLTWH(272, 86, 56, 24);
    if (tt < 0.06 || (tt >= 0.46 && tt < 0.60)) {
      final double pulse = (tt * 5) % 1.0;
      _rr(canvas, btn.inflate(2 + pulse * 5), 16,
          _stroke(_a(_orange, 0.45 * (1 - pulse)), 1.4));
    }
    _rr(canvas, btn.translate(0, 2.5), 12,
        _fill(_a(_deep, 0.28))..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    _rr(canvas, btn, 12, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[_orange, _deep],
      ).createShader(btn));
    final Path glyph = Path()
      ..moveTo(283, 93)
      ..lineTo(289, 98)
      ..lineTo(283, 103)
      ..close();
    canvas.drawPath(glyph, _fill(Colors.white));
    _text(canvas, label, 308, 94.5, 7.5, Colors.white,
        weight: FontWeight.w800, align: TextAlign.center, spacing: 1.2);
    _text(canvas, 'tap', 300, 114, 5.5, _gray,
        align: TextAlign.center, spacing: 1.4);

    // Dashed hint arrow from the button up to the perforation while holding.
    final double hint = _seg(tt, 0.46, 0.54) * (1 - _seg(tt, 0.58, 0.64));
    if (hint > 0.01) {
      final Path curve = Path()
        ..moveTo(270, 90)
        ..quadraticBezierTo(262, 58, 252, 38);
      for (final metric in curve.computeMetrics()) {
        for (double d = 0; d < metric.length; d += 6.5) {
          canvas.drawPath(metric.extractPath(d, math.min(d + 3.5, metric.length)),
              _stroke(_a(_orange, 0.75 * hint), 1.2));
        }
      }
      final Path head = Path()
        ..moveTo(252, 36)
        ..lineTo(246, 41)
        ..lineTo(254, 44)
        ..close();
      canvas.drawPath(head, _fill(_a(_orange, 0.85 * hint)));
    }
  }

  void _receipt(Canvas canvas, double tt, double feedP, double tearP) {
    // Thermal feed: eased, with tiny stepped pauses like a real print head.
    double feed = _easeInOut(feedP) + math.sin(feedP * math.pi * 10) * 0.004 * (1 - feedP);
    final double length = _paperH * _clamp01(feed);
    final double sway = math.sin(tt * math.pi * 6) * 0.007 * feedP * (1 - tearP);
    final double jitterX = feedP > 0 && feedP < 1 ? math.sin(tt * math.pi * 40) * 0.35 : 0;

    if (tearP <= 0) {
      if (length > 1) {
        _piece(canvas, x: _paperX + jitterX, y: _paperTop, h: length,
            contentDy: 0, alpha: 1, topJag: false, rotation: sway);
      }
    } else {
      // Two pieces: the stub left in the slot and the torn-off receipt.
      final double stubH = _tearOffset * (1 - _seg(tt, 0.72, 0.88));
      if (stubH > 0.6) {
        _piece(canvas, x: _paperX, y: _paperTop, h: stubH, contentDy: 0,
            alpha: 1, topJag: false, rotation: 0);
      }
      final double gap = 8 * _easeOut(_seg(tearP, 0, 0.25));
      final double fallP = _seg(tearP, 0.08, 1);
      final double alpha = 1 - _seg(tearP, 0.42, 1);
      if (alpha > 0.01) {
        _piece(canvas,
            x: _paperX + 12 * _easeOut(_seg(tearP, 0, 0.8)),
            y: _paperTop + _tearOffset + gap + 30 * fallP * fallP,
            h: _paperH - _tearOffset,
            contentDy: -_tearOffset,
            alpha: alpha,
            topJag: true,
            rotation: sway + 0.13 * _easeOut(_seg(tearP, 0, 0.7)));
      }
    }

    // Perforation line + travelling scissors just before the tear.
    final double perf = _seg(tt, 0.48, 0.56) * (1 - _seg(tt, 0.60, 0.64));
    if (perf > 0.01) {
      final double y = _paperTop + _tearOffset;
      _dashed(canvas, _paperX + 3, _paperX + _paperW - 3, y, _orange, perf, 4, 3, 1.1);
      _scissors(canvas, _lerp(_paperX + 8, _paperX + _paperW - 10, _seg(tt, 0.50, 0.60)), y, perf);
    }
  }

  void _piece(Canvas canvas,
      {required double x,
      required double y,
      required double h,
      required double contentDy,
      required double alpha,
      required bool topJag,
      required double rotation}) {
    canvas.save();
    if (rotation != 0) {
      final Offset pivot = Offset(x + _paperW / 2, y);
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate(rotation);
      canvas.translate(-pivot.dx, -pivot.dy);
    }
    final Path path = _paperPath(x, y, _paperW, h, topJag: topJag);
    canvas.drawPath(path.shift(const Offset(2.5, 4.5)),
        _fill(_a(_ink, 0.15 * alpha))..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.save();
    canvas.clipPath(path);
    final Rect body = Rect.fromLTWH(x, y, _paperW, h);
    canvas.drawRect(body, Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[_a(_paper, alpha), _a(_shade, alpha)],
      ).createShader(body));
    // Faint thermal print bands and edge shading.
    for (double by = y + 12; by < y + h; by += 12) {
      canvas.drawRect(Rect.fromLTWH(x, by, _paperW, 1), _fill(_a(_gray, 0.05 * alpha)));
    }
    canvas.drawRect(Rect.fromLTWH(x, y, 5, h), _fill(_a(_gray, 0.07 * alpha)));
    canvas.drawRect(Rect.fromLTWH(x + _paperW - 5, y, 5, h), _fill(_a(_gray, 0.07 * alpha)));
    _receiptContent(canvas, x, y + contentDy, alpha);
    canvas.restore();
    canvas.drawPath(path, _stroke(_a(_faint, alpha), 0.8));
    canvas.restore();
  }

  void _receiptContent(Canvas canvas, double x, double y, double alpha) {
    final double cx = x + _paperW / 2, left = x + 11, right = x + _paperW - 11;
    Color c(Color base) => _a(base, alpha);

    // Studio mark: dark tile with an orange spring coil.
    final Rect tile = Rect.fromLTWH(cx - 56, y + 9, 13, 13);
    _rr(canvas, tile, 3.5, _fill(c(_ink)));
    final Path coil = Path()..moveTo(tile.left + 3, tile.top + 3.5);
    for (int i = 1; i <= 4; i++) {
      coil.lineTo(tile.left + 3 + i * 1.75, tile.top + (i.isOdd ? 9.5 : 3.5));
    }
    canvas.drawPath(coil, _stroke(c(_orange), 1.3)..strokeCap = StrokeCap.round);
    _text(canvas, 'SPRING STUDIO', cx + 9, y + 10, 9.5, c(_ink),
        weight: FontWeight.w900, align: TextAlign.center, spacing: 1.1);
    _text(canvas, 'ORDER #0482', cx, y + 21, 5.8, c(_gray),
        weight: FontWeight.w700, align: TextAlign.center, spacing: 1.6);
    _dashed(canvas, left, right, y + 27, _gray, 0.55 * alpha, 3, 2.5, 0.8);
    _text(canvas, 'ITEM', left, y + 30, 4.8, c(_gray),
        weight: FontWeight.w700, spacing: 1);
    _text(canvas, 'AMOUNT', right, y + 30, 4.8, c(_gray),
        weight: FontWeight.w700, align: TextAlign.right, spacing: 1);

    const List<(String, String)> items = <(String, String)>[
      ('Iced Spanish Latte', '\$5.50'),
      ('Matcha Oat Cortado', '\$6.00'),
      ('2x Almond Croissant', '\$7.00'),
    ];
    for (int i = 0; i < items.length; i++) {
      final double ry = y + 36 + i * 7.0;
      _text(canvas, items[i].$1, left, ry, 6.3, c(_ink),
          weight: FontWeight.w600, family: 'monospace');
      _text(canvas, items[i].$2, right, ry, 6.3, c(_ink),
          weight: FontWeight.w600, align: TextAlign.right, family: 'monospace');
      for (double dx = left + 86; dx < right - 30; dx += 4) {
        _circ(canvas, dx, ry + 5.4, 0.7, c(_faint)); // dotted leader
      }
    }

    _dashed(canvas, left, right, y + 55, _gray, 0.55 * alpha, 3, 2.5, 0.8);
    _moneyRow(canvas, 'Subtotal', '\$17.62', left, right, y + 58, alpha);
    _moneyRow(canvas, 'Tax', '\$0.88', left, right, y + 64, alpha);
    _rr(canvas, Rect.fromLTWH(left - 3, y + 70, right - left + 6, 11.5), 3,
        _fill(_a(_orange, 0.13 * alpha)));
    _text(canvas, 'TOTAL', left, y + 72, 7.5, c(_ink),
        weight: FontWeight.w900, spacing: 1.2);
    _text(canvas, '\$18.50', right, y + 71.4, 8.6, c(_ink),
        weight: FontWeight.w900, align: TextAlign.right, family: 'monospace');

    _star(canvas, cx - 52, y + 87, 3, _a(_orange, alpha));
    _star(canvas, cx + 52, y + 87, 3, _a(_orange, alpha));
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
    for (final int b in bars) {
      canvas.drawRect(Rect.fromLTWH(bx, y, b.toDouble(), 9), _fill(_a(_ink, alpha)));
      bx += b + 1.4;
    }
  }

  void _printer(Canvas canvas, double tt, double feedP, double tearP) {
    const Rect housing = Rect.fromLTWH(76, 5, 188, 20);
    _rr(canvas, housing.translate(0, 3), 7,
        _fill(_a(_ink, 0.22))..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    _rr(canvas, housing, 7, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[_dark, _darker],
      ).createShader(housing));
    _line(canvas, 84, 6.4, 256, 6.4, _a(Colors.white, 0.22), 1); // top highlight
    for (final double capX in <double>[76, 258]) {
      _rr(canvas, Rect.fromLTWH(capX, 5, 6, 20), 3, _fill(_orange)); // end caps
    }
    _text(canvas, 'SPRING - THERMAL 80MM', 170, 8.5, 5, _a(Colors.white, 0.55),
        weight: FontWeight.w700, align: TextAlign.center, spacing: 1.6);

    // Status LED: amber while feeding / tearing, green when ready.
    final bool busy = (feedP > 0 && feedP < 1) || (tearP > 0 && tearP < 1);
    final Color led = busy ? _orange : _green;
    final double glow = 0.55 + 0.45 * math.sin(tt * math.pi * 8).abs();
    _circ(canvas, 248, 11, 4.5, _a(led, 0.22 * glow));
    _circ(canvas, 248, 11, 2.1, led);
    for (final double screwX in <double>[88, 232]) {
      _circ(canvas, screwX, 11, 1.7, _a(Colors.white, 0.28));
      _line(canvas, screwX - 1.1, 11, screwX + 1.1, 11, _a(_darker, 0.8), 0.7);
    }

    // The dark slot the paper feeds from, with cutter teeth below it.
    _rr(canvas, const Rect.fromLTWH(90, 17, 160, 5.5), 2.75, _fill(Colors.black));
    _line(canvas, 94, 17.8, 246, 17.8, _a(Colors.white, 0.16), 0.8);
    if (feedP > 0 && feedP < 1) {
      // Warm print-head glow inside the slot while feeding.
      canvas.drawRect(Rect.fromLTWH(94, 20.6, 152 * feedP, 1.1), _fill(_a(_orange, 0.75)));
    }
    for (double tx = 96; tx < 246; tx += 6) {
      final Path tri = Path()
        ..moveTo(tx, 22.6)
        ..lineTo(tx + 3, 22.6)
        ..lineTo(tx + 1.5, 24.4)
        ..close();
      canvas.drawPath(tri, _fill(_a(Colors.white, 0.35)));
    }
  }

  // -------------------------------------------------------------- helpers

  Path _paperPath(double x, double y, double w, double h, {required bool topJag}) {
    const int teeth = 22;
    const double depth = 3;
    final double tw = w / teeth;
    final Path path = Path()..moveTo(x, y + (topJag ? depth : 0));
    if (topJag) {
      for (int i = 1; i <= teeth; i++) {
        path.lineTo(x + tw * i, y + (i.isOdd ? 0 : depth)); // torn top edge
      }
    } else {
      path.lineTo(x + w, y);
    }
    path.lineTo(x + w, y + h - depth);
    for (int i = teeth - 1; i >= 0; i--) {
      path.lineTo(x + tw * i, y + h - (i.isOdd ? depth : 0)); // jagged cut edge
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
    final Paint paint = _stroke(_a(_deep, alpha), 1.1)..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x - 4, y - 3.4), Offset(x + 4.5, y + 2.6), paint);
    canvas.drawLine(Offset(x - 4, y + 3.4), Offset(x + 4.5, y - 2.6), paint);
    canvas.drawCircle(Offset(x - 5.4, y - 3.8), 1.9, paint);
    canvas.drawCircle(Offset(x - 5.4, y + 3.8), 1.9, paint);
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

  static double _easeOut(double v) => 1 - math.pow(1 - v, 3).toDouble();

  static double _easeInOut(double v) =>
      v < 0.5 ? 4 * v * v * v : 1 - math.pow(-2 * v + 2, 3).toDouble() / 2;

  @override
  bool shouldRepaint(covariant MicroReceiptPainter oldDelegate) => oldDelegate.t != t;
}
