// 6 live widgets (Brew, Line B, Calm, Fern, Tempo, Tide). Koi package nathi.
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

const double kLoop = 7.5; // aakha scene no loop (seconds)
const double cw = 186, ch = 228; // card size (design units)
const double sceneW = 594, sceneH = 506;
const double pi2 = math.pi * 2;

class LiveWidgets extends StatefulWidget {
  const LiveWidgets({super.key});
  @override
  State<LiveWidgets> createState() => _LiveState();
}

class _LiveState extends State<LiveWidgets>
    with SingleTickerProviderStateMixin {
  final time = ValueNotifier<double>(0);
  late final Ticker ticker;

  @override
  void initState() {
    super.initState();
    ticker = createTicker((e) => time.value = e.inMicroseconds / 1e6)..start();
  }

  @override
  void dispose() {
    ticker.dispose();
    time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
        child: FittedBox(
          child: RepaintBoundary(
            child: CustomPaint(
              size: const Size(sceneW, sceneH),
              painter: ScenePainter(time),
            ),
          ),
        ),
      );
}

/* ================= helpers ================= */

double smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// numbers dar .35s e badlay, jethi vachche saaf vanchay
double step(double s) => (s / .35).floorToDouble() * .35;

double mix(double a, double b, double t) => a + (b - a) * t;

Paint fill(Color c, [double blur = 0]) => Paint()
  ..color = c
  ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;

Paint stroke(Color c, double w, [double blur = 0]) => fill(c, blur)
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Paint grad(Offset a, Offset b, List<Color> colors, [List<double>? stops]) =>
    Paint()..shader = ui.Gradient.linear(a, b, colors, stops);

Paint glow(Offset c, double r, Color color) => Paint()
  ..shader = ui.Gradient.radial(c, r, [color, color.withOpacity(0)]);

Color white(double a) => Colors.white.withOpacity(a.clamp(0.0, 1.0));

TextPainter layout(String s, double size, Color color, FontWeight w) =>
    TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(
              fontSize: size, color: color, fontWeight: w, height: 1)),
      textDirection: ui.TextDirection.ltr,
    )..layout();

/// align: 0 = left, .5 = center, 1 = right. y = vertical center
double text(Canvas c, String s, double x, double y, double size, Color color,
    {double align = 0, FontWeight w = FontWeight.w500}) {
  final t = layout(s, size, color, w);
  t.paint(c, Offset(x - t.width * align, y - t.height / 2));
  return t.width;
}

/// Odometer: badlayela digit j niche thi upar roll thay
double rolling(Canvas c, String Function(double) value, double u, double x,
    double y, double size,
    {double align = 0}) {
  const dur = .18;
  final now = value(u);
  var old = now;
  var p = 1.0;
  for (var back = 1 / 60; back <= dur; back += 1 / 60) {
    final v = value((u - back + kLoop) % kLoop);
    if (v != now) {
      old = v;
      p = Curves.easeOutCubic.transform((back / dur).clamp(0.0, 1.0));
      break;
    }
  }
  const w = FontWeight.w600;
  final total = layout(now, size, Colors.white, w).width;
  var dx = x - total * align;
  for (var i = 0; i < now.length; i++) {
    final j = old.length - now.length + i;
    final prev = j >= 0 ? old[j] : '';
    final width = layout(now[i], size, Colors.white, w).width;
    if (prev == now[i] || p >= 1) {
      text(c, now[i], dx, y, size, Colors.white, w: w);
    } else {
      text(c, prev, dx, y - size * .6 * p, size, white(1 - p), w: w);
      text(c, now[i], dx, y + size * .6 * (1 - p), size, white(p), w: w);
    }
    dx += width;
  }
  return total;
}

/* ================= scene ================= */

class ScenePainter extends CustomPainter {
  ScenePainter(this.time) : super(repaint: time);
  final ValueNotifier<double> time;

  static final stars = () {
    final r = math.Random(7);
    return List.generate(
        70,
        (_) => (
              Offset(r.nextDouble() * sceneW, r.nextDouble() * sceneH),
              .5 + r.nextDouble(),
              r.nextDouble() * pi2
            ));
  }();

  @override
  bool shouldRepaint(ScenePainter old) => false;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final u = t % kLoop;

    for (final s in stars) {
      canvas.drawCircle(
          s.$1, s.$2, fill(white(.18 + .22 * math.sin(t * 1.7 + s.$3))));
    }

    final beat = math.exp(-((t % .5) * 7));
    final breath = breathAt(u);
    final brew = fillAt(u);

    card(canvas, const Offset(6, 20), const Color(0xFF4A2715),
        const Color(0xFF1C0F0A), const Color(0xFFFF9A3D), .15 + .45 * brew,
        () => paintBrew(canvas, t, u));
    card(canvas, const Offset(204, 18), const Color(0xFF0A3A44),
        const Color(0xFF06171C), const Color(0xFF2FD3DA), .2,
        () => paintLine(canvas, t, u));
    card(canvas, const Offset(402, 16), const Color(0xFF322678),
        const Color(0xFF170F38), const Color(0xFF8B6BFF), .15 + .45 * breath,
        () => paintCalm(canvas, t, u));
    card(canvas, const Offset(6, 256), const Color(0xFF1F5232),
        const Color(0xFF0B2115), const Color(0xFF5BE37D),
        .15 + .3 * growthAt(u), () => paintFern(canvas, t, u));
    card(canvas, const Offset(204, 258), const Color(0xFF7A2229),
        const Color(0xFF2E0C10), const Color(0xFFFF4A55), .2 + .4 * beat,
        () => paintTempo(canvas, t, u, beat));
    card(canvas, const Offset(402, 260), const Color(0xFF12356F),
        const Color(0xFF081638), const Color(0xFF3D8BFF), .25,
        () => paintTide(canvas, t, u));
  }

  void card(Canvas c, Offset o, Color top, Color bottom, Color accent,
      double power, VoidCallback content) {
    c.save();
    c.translate(o.dx, o.dy);
    const rect = Rect.fromLTWH(0, 0, cw, ch);
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(44));
    c.drawRRect(rr, fill(accent.withOpacity(power), 22));
    c.drawRRect(rr, grad(Offset.zero, const Offset(40, ch), [top, bottom]));
    c.save();
    c.clipRRect(rr);
    content();
    // glass shine
    c.drawRect(
        rect,
        grad(Offset.zero, const Offset(cw * .7, ch * .5),
            [white(.09), white(0)]));
    c.restore();
    c.drawRRect(
        rr.deflate(.6),
        grad(Offset.zero, const Offset(cw, ch),
            [white(.45), white(.07), white(.14)], [0, .5, 1])
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
    c.restore();
  }

  void header(Canvas c, String name, Color color) {
    text(c, name, 22, 27, 13.5, color);
    text(c, '7:42', cw - 22, 27, 13.5, white(.92), align: 1);
  }

  /* ---------- Brew ---------- */

  double fillAt(double u) => smooth(.6, 4.3, u) * (1 - smooth(5.9, 7.35, u));

  void paintBrew(Canvas c, double t, double u) {
    header(c, 'Brew', const Color(0xFFF0A468));
    final level = fillAt(u);
    const cx = 81.0, top = 87.0, bottom = 151.0;

    c.drawCircle(const Offset(cx, 120), 88,
        glow(const Offset(cx, 120), 88, Color.fromRGBO(255, 140, 40, .5 * level)));

    final cup = Path()
      ..moveTo(46, top)
      ..lineTo(46, 124)
      ..quadraticBezierTo(46, bottom, 72, bottom)
      ..lineTo(91, bottom)
      ..quadraticBezierTo(117, bottom, 117, 124)
      ..lineTo(117, top);

    final surface = bottom - (bottom - 98) * level;
    c.save();
    c.clipPath(Path.from(cup)..close());
    c.drawRect(const Rect.fromLTRB(46, top, 117, bottom),
        fill(const Color(0x66120703)));
    if (level > .005) {
      final amp = 2.6 * (1 - .4 * smooth(4.3, 5.2, u));
      final liquid = Path()..moveTo(40, bottom + 5);
      for (var x = 40.0; x <= 124; x += 3) {
        liquid.lineTo(x, surface + math.sin(x * .11 + t * 4.2) * amp);
      }
      liquid
        ..lineTo(124, bottom + 5)
        ..close();
      c.drawPath(
          liquid,
          grad(Offset(cx, surface), const Offset(cx, bottom),
              const [Color(0xFFF0A040), Color(0xFF6E2F0C)]));
    }
    c.restore();

    // spout ane pour
    final pour = smooth(.15, .5, u) * (1 - smooth(4.1, 4.5, u));
    if (pour > 0) {
      final head = mix(48, surface + 3, smooth(.3, .75, u));
      final tail = mix(48, surface, smooth(4.0, 4.4, u));
      if (head > tail) {
        final x = cx + math.sin(t * 23) * .35;
        c.drawLine(Offset(x, tail), Offset(x, head),
            stroke(const Color(0x88FFA040), 7, 4));
        c.drawLine(Offset(x, tail), Offset(x, head),
            stroke(const Color(0xFFF5A24A), 4));
      }
      c.drawRRect(
          RRect.fromLTRBR(74, 32, 89, 40, const Radius.circular(2)),
          fill(white(.92 * pour)));
      c.drawPath(
          Path()
            ..moveTo(76, 40)
            ..lineTo(87, 40)
            ..lineTo(83.5, 48)
            ..lineTo(79.5, 48)
            ..close(),
          fill(const Color(0xFFF3D9C0).withOpacity(pour)));
    }

    const china = Color(0xFFF6DCC4);
    c.drawPath(cup, stroke(china, 5.5));
    c.drawPath(
        Path()
          ..moveTo(119, 100)
          ..cubicTo(150, 96, 150, 137, 115, 133),
        stroke(china, 5.5));

    // steam
    final steam = smooth(.2, .5, level);
    for (var i = 0; i < 3; i++) {
      final life = (t * .55 + i / 3) % 1;
      final x0 = 66.0 + i * 15, y0 = 82 - life * 20;
      final p = Path()..moveTo(x0, y0);
      for (var k = 1; k <= 10; k++) {
        p.lineTo(x0 + math.sin(k * .7 + t * 3 + i) * 3, y0 - k * 2.3);
      }
      c.drawPath(
          p, stroke(white(.35 * steam * math.sin(life * math.pi)), 2.4, 1.2));
    }

    String grams(double s) => '${(fillAt(step(s)) * 48).round() * 5}';
    final total = layout(grams(u), 36, Colors.white, FontWeight.w600).width;
    final left = 92 - (total + 14) / 2;
    rolling(c, grams, u, left, 188, 36);
    text(c, 'g', left + total + 4, 194, 17, const Color(0xFFF0A050),
        w: FontWeight.w700);
  }

  /* ---------- Line B ---------- */

  /// train kaya station par che (0..3)
  double trainAt(double u) {
    const keys = [
      (0.0, 0.0),
      (.75, 0.0),
      (1.45, 1.0),
      (2.45, 1.0),
      (3.15, 2.0),
      (4.3, 2.0),
      (5.0, 3.0),
      (6.2, 3.0),
      (7.3, 0.0),
      (kLoop, 0.0),
    ];
    for (var i = 1; i < keys.length; i++) {
      if (u <= keys[i].$1) {
        final a = keys[i - 1], b = keys[i];
        return mix(a.$2, b.$2, smooth(a.$1, b.$1, u));
      }
    }
    return 0;
  }

  void paintLine(Canvas c, double t, double u) {
    header(c, 'Line B', const Color(0xFF5FDDE0));

    // shaher
    final r = math.Random(3);
    for (var x = 8.0; x < cw - 8; x += 17) {
      final h = 25 + r.nextDouble() * 55;
      c.drawRect(Rect.fromLTWH(x, ch - h, 14, h), fill(const Color(0x14A0F0FF)));
      for (var y = ch - h + 6; y < ch - 6; y += 9) {
        final on = math.sin(x * 7 + y * 3 + t * .8) > .5;
        c.drawRect(Rect.fromLTWH(x + 4, y, 2.5, 2.5),
            fill(const Color(0xFF9FEFF5).withOpacity(on ? .25 : .07)));
      }
    }

    double sy(double i) => 66 + i * 41.7;
    const x = 36.0;
    final pos = trainAt(u);
    final y = sy(pos);

    c.drawLine(Offset(x, sy(0)), Offset(x, sy(3)), stroke(white(.16), 6));
    c.drawLine(Offset(x, sy(0)), Offset(x, y),
        stroke(const Color(0x9930E0E8), 9, 5));
    c.drawLine(
        Offset(x, sy(0)), Offset(x, y), stroke(const Color(0xFF3CCFD3), 6));

    final box = RRect.fromLTRBR(
        18, y - 16, cw - 20, y + 16, const Radius.circular(10));
    c.drawRRect(box, fill(const Color(0x1F8FF5FF)));
    c.drawRRect(box, stroke(const Color(0x408FF5FF), 1));

    const names = ['Lakeside', 'Old Town', 'Museum', 'Harbour'];
    for (var i = 0; i < 4; i++) {
      final near = (1 - (pos - i).abs() * 2).clamp(0.0, 1.0);
      c.drawCircle(Offset(x, sy(i * 1.0)), 5.5, fill(white(.95)));
      c.drawCircle(
          Offset(x, sy(i * 1.0)), 2.6, fill(const Color(0xFF07323B)));
      text(c, names[i], 60, sy(i * 1.0), 16.5, white(mix(.38, 1, near)),
          w: near > .5 ? FontWeight.w600 : FontWeight.w400);
    }

    // train
    c.drawCircle(
        Offset(x, y), 26, glow(Offset(x, y), 26, const Color(0x8840F0FF)));
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, y), width: 21, height: 25),
            const Radius.circular(7)),
        fill(Colors.white));
    c.drawRRect(
        RRect.fromLTRBR(
            x - 6.5, y - 7, x + 6.5, y + 1, const Radius.circular(2.5)),
        fill(const Color(0xFF0B3B45)));
    for (final dx in const [-5.0, 5.0]) {
      c.drawCircle(Offset(x + dx, y + 7), 2, fill(const Color(0xFFFFB02E)));
    }
  }

  /* ---------- Calm ---------- */

  double breathAt(double u) => smooth(.4, 3.4, u) * (1 - smooth(4.45, 7.2, u));

  void paintCalm(Canvas c, double t, double u) {
    header(c, 'Calm', const Color(0xFFB8A6FF));
    const o = Offset(93, 127);
    final b = breathAt(u);

    for (var i = 0; i < 26; i++) {
      final a = i * 2.4 + t * (.1 + (i % 3) * .05);
      final d = 36 + (i * 13 % 50) + 14 * b;
      c.drawCircle(
          o + Offset(math.cos(a), math.sin(a)) * d,
          i % 3 == 0 ? 1.5 : .9,
          fill(white(.25 + .3 * math.sin(t * 2 + i))));
    }

    c.drawCircle(o, 45 + 55 * b,
        glow(o, 45 + 55 * b, const Color(0xAA8A63FF)));
    const radii = [72.0, 59.0, 45.0];
    const colors = [
      Color(0x555B4BE0),
      Color(0x885A6CF5),
      Color(0xCC8B6CF8),
    ];
    for (var i = 0; i < 3; i++) {
      c.drawCircle(o, mix(31, radii[i], b), fill(colors[i], 1.5));
    }

    final arcR = mix(34, 72, b);
    final start = t * 1.35;
    final rect = Rect.fromCircle(center: o, radius: arcR);
    for (var i = 0; i < 24; i++) {
      c.drawArc(rect, start + i * .17, .175, false,
          stroke(white(i / 26), 1.6));
    }

    c.drawCircle(o, 31, fill(white(.6), 10));
    c.drawCircle(
        o,
        31,
        grad(o - const Offset(0, 31), o + const Offset(0, 31),
            const [Color(0xFFF4F0FF), Color(0xFFC9B8FF)]));

    // word cross fade
    const words = ['Inhale', 'Hold', 'Exhale'];
    int phase(double s) => s < 3.4 ? 0 : (s < 4.5 ? 1 : 2);
    final now = phase(u);
    var alpha = 1.0;
    for (var back = 0.0; back <= .25; back += 1 / 60) {
      if (phase((u - back + kLoop) % kLoop) != now) {
        alpha = back / .25;
        break;
      }
    }
    text(c, words[now], o.dx, o.dy, 13.5,
        const Color(0xFF2A1C66).withOpacity(alpha.clamp(0.0, 1.0)),
        align: .5, w: FontWeight.w700);
  }

  /* ---------- Fern ---------- */

  double growthAt(double u) => smooth(1.2, 4.2, u) * (1 - smooth(5.9, 7.35, u));

  void paintFern(Canvas c, double t, double u) {
    header(c, 'Fern', const Color(0xFF8FE28A));
    final g = growthAt(u);

    // suraj na kiran
    for (var i = 0; i < 4; i++) {
      final sway = math.sin(t * .6 + i) * 7;
      final x = 88.0 + i * 28 + sway;
      c.drawPath(
          Path()
            ..moveTo(x + 36, -10)
            ..lineTo(x + 50, -10)
            ..lineTo(x - 16, 200)
            ..lineTo(x - 42, 200)
            ..close(),
          fill(Color.fromRGBO(220, 255, 170, .05 + .07 * g), 6));
    }
    c.drawPath(
        Path()
          ..moveTo(0, 196)
          ..quadraticBezierTo(50, 178, 100, 200)
          ..quadraticBezierTo(145, 216, cw, 190)
          ..lineTo(cw, ch)
          ..lineTo(0, ch),
        fill(const Color(0x55041A0C)));

    // stem ane pan
    const px = 132.0, soil = 167.0;
    final height = mix(46, 90, g);
    final sway = math.sin(t * 1.8) * 2.2;
    final tip = Offset(px + sway, soil - height);
    c.drawPath(
        Path()
          ..moveTo(px, soil)
          ..quadraticBezierTo(px - sway, soil - height * .5, tip.dx, tip.dy),
        stroke(const Color(0xFF5CBF52), 4.5));

    void leaf(double frac, double dir, double grow) {
      if (grow <= 0) return;
      final base = Offset(px + sway * frac * .5, soil - height * frac);
      final len = mix(20, 34, g) * grow;
      c.save();
      c.translate(base.dx, base.dy);
      c.scale(dir, 1);
      c.rotate(-.35 + math.sin(t * 2 + frac * 6) * .06);
      c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(len * .5, -len * .55, len, -len * .08)
            ..quadraticBezierTo(len * .55, len * .38, 0, 0),
          grad(Offset.zero, Offset(len, 0),
              const [Color(0xFF3E9E45), Color(0xFF8BE06A)]));
      c.restore();
    }

    leaf(.34, -1, 1);
    leaf(.46, 1, 1);
    leaf(.66, -1, mix(.7, 1, smooth(.2, .5, g)));
    leaf(.78, 1, mix(.6, 1, smooth(.35, .65, g)));
    leaf(.98, -1, mix(.5, 1, smooth(.6, .85, g)));
    leaf(.98, 1, mix(.5, 1, smooth(.6, .85, g)));

    // phool
    final bloom = smooth(4.0, 4.6, u) * (1 - smooth(5.8, 6.3, u));
    if (bloom > 0) {
      final s = Curves.easeOutBack.transform(bloom.clamp(0.0, 1.0));
      for (var i = 0; i < 6; i++) {
        final a = i * pi2 / 6 + t * .3;
        c.drawCircle(tip + Offset(math.cos(a), math.sin(a)) * 8.5 * s, 7 * s,
            fill(const Color(0xFFFF9EC4)));
      }
      c.drawCircle(tip, 5 * s, fill(const Color(0xFFFFD447)));
    }

    // kundu
    c.drawPath(
        Path()
          ..moveTo(110, 173)
          ..lineTo(154, 173)
          ..lineTo(148, 200)
          ..quadraticBezierTo(147, 204, 142, 204)
          ..lineTo(122, 204)
          ..quadraticBezierTo(117, 204, 116, 200)
          ..close(),
        grad(const Offset(132, 172), const Offset(132, 204),
            const [Color(0xFFF08A4E), Color(0xFFC4562A)]));
    c.drawRRect(
        RRect.fromLTRBR(107, 165, 157, 175, const Radius.circular(3)),
        fill(const Color(0xFFFF9C62)));

    // pani na tipa
    if (u < 2.6) {
      for (var i = 0; i < 6; i++) {
        final life = (u - .15 - i * .28) / .75;
        if (life <= 0 || life >= 1) continue;
        final p =
            Offset(px - 12 + (i * 37 % 25), mix(52, 162, life * life));
        c.drawPath(
            Path()
              ..moveTo(p.dx, p.dy - 7)
              ..quadraticBezierTo(p.dx + 4.5, p.dy, p.dx, p.dy + 2.5)
              ..quadraticBezierTo(p.dx - 4.5, p.dy, p.dx, p.dy - 7),
            fill(const Color(0xFF8FD4FF)));
      }
    }

    // patangiyu
    final fly = smooth(2.4, 3.1, u) * (1 - smooth(6.1, 6.6, u));
    if (fly > 0) {
      final p = Offset(
        mix(-12, 122, smooth(2.4, 4.6, u)) + math.sin(t * 2.3) * 17,
        100 + math.sin(t * 3.1) * 20 - 25 * smooth(4.8, 6.4, u),
      );
      final flap = .25 + .75 * math.sin(t * 18).abs();
      final paint = fill(const Color(0xFFFFB02E).withOpacity(fly));
      for (final d in const [-1.0, 1.0]) {
        c.drawOval(
            Rect.fromCenter(
                center: p + Offset(d * 4 * flap, -2),
                width: 8 * flap,
                height: 9),
            paint);
        c.drawOval(
            Rect.fromCenter(
                center: p + Offset(d * 3 * flap, 4),
                width: 6 * flap,
                height: 6),
            paint);
      }
      c.drawLine(p + const Offset(0, -4), p + const Offset(0, 6),
          stroke(const Color(0xFF4A2A10).withOpacity(fly), 1.6));
    }

    String moist(double s) => '${(28 + 54 * growthAt(step(s))).round()}';
    final w = rolling(c, moist, u, 20, 160, 34);
    text(c, '%', 22 + w, 165, 16, const Color(0xFF9BE870), w: FontWeight.w700);
    text(c, 'Moisture', 22, 188, 12.5, const Color(0xFFA6D8AE),
        w: FontWeight.w400);
  }

  /* ---------- Tempo ---------- */

  void paintTempo(Canvas c, double t, double u, double beat) {
    header(c, 'Tempo', const Color(0xFFFF9BA0));
    const pivot = Offset(94, 181);

    c.drawCircle(pivot, 100 + 18 * beat,
        glow(pivot, 100 + 18 * beat, Color.fromRGBO(255, 60, 75, .35 + .35 * beat)));

    final lit = (t / .5).floor() % 4;
    for (var i = 0; i < 4; i++) {
      final p = Offset(61 + i * 22.0, 55);
      if (i == lit) {
        c.drawCircle(p, 8, fill(white(.5 * beat), 4));
      }
      c.drawCircle(p, 4.8, fill(white(i == lit ? .45 + .5 * beat : .18)));
    }

    for (var i = -7; i <= 7; i++) {
      final a = -math.pi / 2 + i * .087;
      final d = Offset(math.cos(a), math.sin(a));
      final long = i % 7 == 0 ? 13.0 : 8.0;
      c.drawLine(pivot + d * (114 - long), pivot + d * 114,
          stroke(white(.3), 1.3));
    }

    c.drawCircle(pivot, 92, fill(const Color(0x22FF6A72)));
    c.drawCircle(pivot, 92, stroke(white(.22), 5));
    final wave = (t % .5) / .5;
    c.drawCircle(pivot, mix(40, 92, Curves.easeOut.transform(wave)),
        stroke(Color.fromRGBO(255, 170, 175, .55 * (1 - wave)), 3));

    double angle(double s) => .52 * math.cos(s * math.pi / .5);
    Offset dir(double a) => Offset(math.sin(a), -math.cos(a));

    // motion trail
    for (var i = 4; i >= 1; i--) {
      final d = dir(angle(t - i * .022));
      c.drawLine(pivot + d * 38, pivot + d * 108,
          stroke(white(.16 - i * .03), 3));
    }
    final a = angle(t);
    final d = dir(a);
    c.drawLine(pivot, pivot + d * 108, stroke(const Color(0xFFFFE3E5), 3.6));

    c.save();
    final weight = pivot + d * 84;
    c.translate(weight.dx, weight.dy);
    c.rotate(a);
    final block = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 28, height: 23),
        const Radius.circular(6));
    c.drawRRect(block, fill(const Color(0xCCFF5A66), 9));
    c.drawRRect(
        block,
        grad(const Offset(0, -12), const Offset(0, 12),
            const [Color(0xFFFF9AA0), Color(0xFFF0414F)]));
    c.restore();

    c.drawCircle(pivot, 38, fill(const Color(0xFF2B090D)));
    c.drawCircle(pivot, 38, stroke(white(.14), 1.2));
    text(c, '120', pivot.dx, pivot.dy - 5, 26, Colors.white,
        align: .5, w: FontWeight.w600);
    text(c, 'BPM', pivot.dx, pivot.dy + 17, 10.5, const Color(0xFFFF9BA0),
        align: .5, w: FontWeight.w700);
  }

  /* ---------- Tide ---------- */

  void paintTide(Canvas c, double t, double u) {
    header(c, 'Tide', const Color(0xFF79B8FF));
    const period = kLoop / 2;
    final theta = pi2 * (u - .1) / period;

    for (var i = 0; i < 18; i++) {
      c.drawCircle(Offset((i * 47 % 170) + 8.0, 42 + (i * 29 % 60)),
          i % 4 == 0 ? 1.3 : .7, fill(white(.3 + .3 * math.sin(t * 2.4 + i))));
    }
    const moon = Offset(147, 66);
    c.drawCircle(moon, 36, glow(moon, 36, const Color(0x99CFE4FF)));
    c.drawCircle(moon, 14, fill(const Color(0xFFE8F1FF)));
    for (final s in const [(-4.0, -3.0, 3.0), (5.0, 3.0, 2.2), (-2.0, 6.0, 1.6)]) {
      c.drawCircle(
          moon + Offset(s.$1, s.$2), s.$3, fill(const Color(0x555E7FB8)));
    }

    // wave aagal khase; boat ni niche pani tide pramane upar-niche thay
    double wave(double x) =>
        137 - 23 * math.cos(pi2 * (x - 94) / 160 - theta);

    Path water(double Function(double) f) {
      final p = Path()..moveTo(0, ch);
      for (var x = 0.0; x <= cw + 3; x += 3) {
        p.lineTo(x, f(x));
      }
      return p
        ..lineTo(cw, ch)
        ..close();
    }

    c.drawPath(
        water((x) => 138 + 11 * math.sin(x * .045 - t * 1.3)),
        fill(const Color(0x66356FD6)));
    final front = water(wave);
    c.drawPath(
        front,
        grad(const Offset(0, 112), const Offset(0, ch),
            const [Color(0xFF2F86F5), Color(0xFF0F3A99)]));

    final edge = Path()..moveTo(0, wave(0));
    for (var x = 3.0; x <= cw; x += 3) {
      edge.lineTo(x, wave(x));
    }
    c.drawPath(edge, stroke(const Color(0x9960B8FF), 7, 5));
    c.drawPath(edge, stroke(const Color(0xFF8FD0FF), 2.4));

    // chandra nu reflection
    for (var i = 0; i < 5; i++) {
      final w = 24.0 - i * 3 + math.sin(t * 3 + i) * 5;
      final y = 148.0 + i * 7;
      c.drawLine(Offset(147 - w / 2, y), Offset(147 + w / 2, y),
          stroke(white(.22 - i * .03), 1.6));
    }

    // boat
    const bx = 94.0;
    final slope = math.atan2(wave(bx + 9) - wave(bx - 9), 18);
    c.save();
    c.translate(bx, wave(bx) + math.sin(t * 3.4) * 1.2 - 5);
    c.rotate(slope * .8 + math.sin(t * 2.2) * .04);
    c.drawLine(const Offset(0, 0), const Offset(0, -34), stroke(white(.8), 1.4));
    c.drawPath(
        Path()
          ..moveTo(2, -33)
          ..quadraticBezierTo(17, -18, 15, -5)
          ..lineTo(2, -5)
          ..close(),
        fill(const Color(0xFFF4F7FF)));
    c.drawPath(
        Path()
          ..moveTo(-2, -28)
          ..lineTo(-2, -5)
          ..lineTo(-15, -5)
          ..close(),
        fill(const Color(0xFFFF8A4C)));
    c.drawPath(
        Path()
          ..moveTo(-19, -2)
          ..lineTo(19, -2)
          ..quadraticBezierTo(14, 9, 8, 9)
          ..lineTo(-9, 9)
          ..quadraticBezierTo(-16, 8, -19, -2),
        fill(const Color(0xFFE8953C)));
    c.restore();

    double level(double s) => 1.5 + .9 * math.cos(pi2 * (step(s) - .1) / period);
    final w =
        rolling(c, (s) => level(s).toStringAsFixed(1), u, 22, 190, 34);
    text(c, 'm', 25 + w, 195, 16, const Color(0xFF8CC4FF), w: FontWeight.w700);
    text(c, math.sin(theta) > 0 ? 'Falling' : 'Rising', cw - 20, 195, 12.5,
        const Color(0xFFB7D8FF),
        align: 1);
  }
}
