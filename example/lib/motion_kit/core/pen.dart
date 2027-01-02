// Drawing na nana helpers (HTML preview ma pan aa j naam che).
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class Pen {
  late Canvas canvas;
  double p = 0, t = 0;
  bool on = false, dark = false;

  // tabs ane quantity pickers ni state
  double xl = 0, xr = 1, np = 1, pos = 0, open = 0, pp = 1;
  int idx = 0, val = 0, old = 0, dir = 1, hit = 0;
  String entry = '';
  List<double> w = [0, 0, 0, 0];
  String str(num v) => '$v';
  String fix1(num v) => v.toStringAsFixed(1);

  double hyp(num a, num b) => math.sqrt(a * a + b * b);

  TextPainter _measure(String s, num size, int col, num a, num bold) =>
      TextPainter(
          textDirection: ui.TextDirection.ltr,
          text: TextSpan(
              text: s,
              style: TextStyle(
                  fontSize: size.toDouble(),
                  fontWeight: bold > 0 ? FontWeight.w700 : FontWeight.w500,
                  color: _color(col, a))))
        ..layout();

  double wid(String s, num size, num bold) {
    final painter = _measure(s, size, 0, 1, bold);
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// dabi baju thi sharu thato text (y = vachche)
  void left(String s, num x, num y, num size, int col, num a, num bold) {
    final painter = _measure(s, size, col, a, bold);
    painter.paint(canvas, _o(x, y) - Offset(0, painter.height / 2));
    painter.dispose();
  }

  /// Indian comma valo rupiyo
  String money(num v) {
    var digits = '${v.round()}';
    if (digits.length > 3) {
      var head = digits.substring(0, digits.length - 3);
      final parts = <String>[];
      while (head.length > 2) {
        parts.insert(0, head.substring(head.length - 2));
        head = head.substring(0, head.length - 2);
      }
      parts.insert(0, head);
      digits = '${parts.join(',')},${digits.substring(digits.length - 3)}';
    }
    return '₹$digits';
  }

  void sans(String s, num x, num y, num size, int col, num a, num bold) =>
      _write(
          s,
          x,
          y,
          TextStyle(
              fontSize: size.toDouble(),
              fontWeight: bold > 0 ? FontWeight.w700 : FontWeight.w500,
              color: _color(col, a)));
  double _blur = 0;
  ui.Gradient? _gradient;

  double get pi => math.pi;
  double sin(num v) => math.sin(v);
  double cos(num v) => math.cos(v);
  double abs(num v) => v.abs().toDouble();
  int floor(num v) => v.floor();
  double min(num a, num b) => math.min(a, b).toDouble();
  double max(num a, num b) => math.max(a, b).toDouble();
  double cl(num v, num a, num b) => v.clamp(a, b).toDouble();
  double lerp(num a, num b, num u) => a + (b - a) * cl(u, 0, 1);
  double mod(num a, num b) => (a % b).toDouble();
  double pow2(num a, num b) => math.pow(a, b).toDouble();
  double ease(num v) {
    final u = cl(v, 0, 1);
    return u * u * (3 - 2 * u);
  }

  double easeBack(num v) {
    final u = cl(v, 0, 1) - 1;
    return 1 + 2.2 * u * u * u + 1.2 * u * u;
  }

  double rnd(num i) {
    final v = math.sin(i * 12.9898 + 4.1414) * 43758.5453;
    return v - v.floorToDouble();
  }

  int mix(int a, int b, num u) {
    final f = cl(u, 0, 1);
    int ch(int s) =>
        (((a >> s) & 255) + (((b >> s) & 255) - ((a >> s) & 255)) * f).round();
    return (ch(16) << 16) | (ch(8) << 8) | ch(0);
  }

  void push(List<dynamic> list, num v) => list.add(v);
  String join(String a, num b) => '$a$b%';

  Color _color(int col, num a) =>
      Color(0xFF000000 | col).withOpacity(cl(a, 0, 1));

  Paint _paint(int col, num a) {
    final paint = Paint();
    if (col < 0) {
      paint
        ..shader = _gradient
        ..color = Colors.black.withOpacity(cl(a, 0, 1));
    } else {
      paint.color = _color(col, a);
    }
    if (_blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, _blur);
    return paint;
  }

  Paint _line(int col, num a, num width) => _paint(col, a)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width.toDouble()
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void blur(num sigma) => _blur = sigma.toDouble();

  List<Color> _stops(List<int> cols, List<num> alphas) =>
      [for (var i = 0; i < cols.length; i++) _color(cols[i], alphas[i])];

  void lg(num x1, num y1, num x2, num y2, List<int> cols, List<num> alphas,
          List<num> stops) =>
      _gradient = ui.Gradient.linear(
          Offset(x1.toDouble(), y1.toDouble()),
          Offset(x2.toDouble(), y2.toDouble()),
          _stops(cols, alphas),
          [for (final s in stops) s.toDouble()]);

  void rg(num x, num y, num r, List<int> cols, List<num> alphas,
          List<num> stops) =>
      _gradient = ui.Gradient.radial(
          Offset(x.toDouble(), y.toDouble()),
          r.toDouble(),
          _stops(cols, alphas),
          [for (final s in stops) s.toDouble()]);

  Offset _o(num x, num y) => Offset(x.toDouble(), y.toDouble());
  Rect _r(num x, num y, num w, num h) => Rect.fromLTWH(
      x.toDouble(), y.toDouble(), math.max(0, w).toDouble(), h.toDouble());
  RRect _rr(num x, num y, num w, num h, num r) =>
      RRect.fromRectAndRadius(_r(x, y, w, h), Radius.circular(r.toDouble()));

  void save() => canvas.save();
  void restore() => canvas.restore();
  void move(num x, num y) => canvas.translate(x.toDouble(), y.toDouble());
  void turn(num a) => canvas.rotate(a.toDouble());
  void zoom(num x, num y) => canvas.scale(x.toDouble(), y.toDouble());
  void clipBox(num x, num y, num w, num h, num r) =>
      canvas.clipRRect(_rr(x, y, w, h, r));
  void clipCircle(num x, num y, num r) => canvas.clipPath(Path()
    ..addOval(Rect.fromCircle(center: _o(x, y), radius: r.toDouble())));

  void rect(num x, num y, num w, num h, int col, num a) =>
      canvas.drawRect(_r(x, y, w, h), _paint(col, a));
  void box(num x, num y, num w, num h, num r, int col, num a) =>
      canvas.drawRRect(_rr(x, y, w, h, r), _paint(col, a));
  void boxLine(num x, num y, num w, num h, num r, int col, num a, num lw) =>
      canvas.drawRRect(_rr(x, y, w, h, r), _line(col, a, lw));
  void circle(num x, num y, num r, int col, num a) {
    if (r > 0) canvas.drawCircle(_o(x, y), r.toDouble(), _paint(col, a));
  }

  void ring(num x, num y, num r, int col, num a, num lw) {
    if (r > 0) canvas.drawCircle(_o(x, y), r.toDouble(), _line(col, a, lw));
  }

  void oval(num x, num y, num rx, num ry, int col, num a) {
    if (rx <= 0 || ry <= 0) return;
    canvas.drawOval(
        Rect.fromCenter(
            center: _o(x, y), width: rx * 2.0, height: ry * 2.0),
        _paint(col, a));
  }

  void arc(num x, num y, num r, num start, num sweep, int col, num a, num lw) {
    if (r <= 0 || sweep == 0) return;
    canvas.drawArc(Rect.fromCircle(center: _o(x, y), radius: r.toDouble()),
        start.toDouble(), sweep.toDouble(), false, _line(col, a, lw));
  }

  void line(num x1, num y1, num x2, num y2, int col, num a, num lw) =>
      canvas.drawLine(_o(x1, y1), _o(x2, y2), _line(col, a, lw));

  Path _path(List<dynamic> v) {
    final path = Path()..moveTo((v[0] as num).toDouble(), (v[1] as num).toDouble());
    for (var i = 2; i + 1 < v.length; i += 2) {
      path.lineTo((v[i] as num).toDouble(), (v[i + 1] as num).toDouble());
    }
    return path;
  }

  void poly(List<dynamic> v, int col, num a) =>
      canvas.drawPath(_path(v)..close(), _paint(col, a));
  void poly2(List<dynamic> v, int col, num a, num lw) =>
      canvas.drawPath(_path(v), _line(col, a, lw));

  /// gol vanank valo band aakar
  void smooth(List<dynamic> v, int col, num a) {
    final n = v.length ~/ 2;
    Offset at(int i) => _o(v[(i % n) * 2] as num, v[(i % n) * 2 + 1] as num);
    final start = (at(0) + at(n - 1)) / 2;
    final path = Path()..moveTo(start.dx, start.dy);
    for (var i = 0; i < n; i++) {
      final mid = (at(i) + at(i + 1)) / 2;
      path.quadraticBezierTo(at(i).dx, at(i).dy, mid.dx, mid.dy);
    }
    canvas.drawPath(path..close(), _paint(col, a));
  }

  void curve(num x0, num y0, num x1, num y1, num x2, num y2, num x3, num y3,
      int col, num a, num lw) {
    canvas.drawPath(
        Path()
          ..moveTo(x0.toDouble(), y0.toDouble())
          ..cubicTo(x1.toDouble(), y1.toDouble(), x2.toDouble(), y2.toDouble(),
              x3.toDouble(), y3.toDouble()),
        _line(col, a, lw));
  }

  /// mercury ni vachche ni dok
  void neckShape(num x1, num x2, num y, num r, num neck, num m) {
    final path = Path()
      ..moveTo(x1.toDouble(), y - r.toDouble())
      ..quadraticBezierTo(
          m.toDouble(), y - neck * 2 + r.toDouble(), x2.toDouble(), y - r.toDouble())
      ..lineTo(x2.toDouble(), y + r.toDouble())
      ..quadraticBezierTo(
          m.toDouble(), y + neck * 2 - r.toDouble(), x1.toDouble(), y + r.toDouble())
      ..close();
    canvas.drawPath(path, _paint(-1, 1));
  }

  void sparkle(num x, num y, num r, int col, num a) => poly([
        x, y - r, x + r * .25, y - r * .25, x + r, y, x + r * .25, y + r * .25,
        x, y + r, x - r * .25, y + r * .25, x - r, y, x - r * .25, y - r * .25
      ], col, a);

  void _write(String s, num x, num y, TextStyle style) {
    final painter = TextPainter(
        textDirection: ui.TextDirection.ltr,
        text: TextSpan(text: s, style: style))
      ..layout();
    painter.paint(canvas,
        _o(x, y) - Offset(painter.width / 2, painter.height / 2));
    painter.dispose();
  }

  void text(String s, num x, num y, num size, int col, num a, num bold) =>
      _write(
          s,
          x,
          y,
          TextStyle(
              fontFamily: 'monospace',
              fontSize: size.toDouble(),
              letterSpacing: 1,
              fontWeight: bold > 0 ? FontWeight.w800 : FontWeight.w500,
              color: _color(col, a)));

  void script(String s, num x, num y, num size, int col, num a) => _write(
      s,
      x,
      y,
      TextStyle(
          fontFamily: 'serif',
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w700,
          fontSize: size.toDouble(),
          foreground: _paint(col, a)));
}
