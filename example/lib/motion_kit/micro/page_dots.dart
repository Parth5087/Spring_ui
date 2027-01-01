import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/micro.dart';
import '../core/motion_button.dart';

enum PageArt { search, clock, balloon }

class WelcomePage {
  const WelcomePage(this.title, this.subtitle, this.art);
  final String title, subtitle;
  final PageArt art;
}

/// 05 Page dots: ek j gol magnifier, clock ane balloon bane. Swipe ke tap.
class PageDots extends StatefulWidget {
  const PageDots({
    super.key,
    this.pages = const [
      WelcomePage('Find a place', 'Somewhere worth going', PageArt.search),
      WelcomePage('Pick a time', 'Whenever suits you', PageArt.clock),
      WelcomePage('Off you go', "We'll handle the rest", PageArt.balloon),
    ],
    this.onChanged,
    this.color,
  });

  final List<WelcomePage> pages;
  final ValueChanged<int>? onChanged;
  final Color? color;

  @override
  State<PageDots> createState() => _DotsState();
}

class _DotsState extends State<PageDots> {
  final _sim = _DotsSim();

  @override
  Widget build(BuildContext context) {
    _sim
      ..pages = widget.pages
      ..onChanged = widget.onChanged;
    return MicroCanvas(
        sim: _sim,
        size: const Size(260, 270),
        color: widget.color ?? const Color(0xFF7C4DD6),
        drag: true,
        label: 'Welcome pages');
  }
}

class _DotsSim extends MicroSim {
  List<WelcomePage> pages = const [];
  ValueChanged<int>? onChanged;
  int index = 0;
  final pos = Spring();
  Offset? start;

  @override
  void down(Offset p) => start = p;

  @override
  void cancel() => start = null;

  @override
  void up(Offset p) {
    final from = start;
    start = null;
    if (from == null) return;
    final dx = p.dx - from.dx;
    var next = index;
    if (dx < -30) {
      next++;
    } else if (dx > 30) {
      next--;
    } else {
      next = (index + 1) % pages.length;
    }
    next = next.clamp(0, pages.length - 1);
    if (next == index) return;
    index = next;
    pos.to = next.toDouble();
    HapticFeedback.selectionClick();
    onChanged?.call(next);
  }

  @override
  void step(double dt) => pos.step(dt, 150, 21);

  @override
  bool get busy =>
      !pos.still ||
      pages.isNotEmpty && pages[index].art != PageArt.search;

  @override
  void paint(Canvas c, Size size) {
    card(c, Rect.fromLTWH(10, 6, size.width - 20, size.height - 24), 24, style);
    final x = pos.x;
    final i = x.round().clamp(0, pages.length - 1);
    final away = unit((x - i).abs() * 2); // 0 page par, 1 be page ni vache
    final centre = Offset(size.width / 2, 92);
    c.drawCircle(centre, 56 - 8 * away,
        Paint()..color = style.accent.withOpacity(.12));
    _art(c, centre, x);
    final slide = (i - x) * 90;
    label(c, pages[i].title, Offset(size.width / 2 + slide, 170), 17,
        style.ink.withOpacity(unit(1 - away)),
        weight: FontWeight.w800, font: style.font);
    label(c, pages[i].subtitle, Offset(size.width / 2 + slide * 1.3, 194), 12.5,
        style.muted.withOpacity(unit(1 - away)), font: style.font);
    final widths = [
      for (var k = 0; k < pages.length; k++) 7 + 15 * unit(1 - (x - k).abs())
    ];
    var left = size.width / 2 -
        (widths.fold<double>(0, (a, b) => a + b) + 7.0 * (pages.length - 1)) / 2;
    for (var k = 0; k < pages.length; k++) {
      final on = unit(1 - (x - k).abs());
      c.drawRRect(
          rounded(Rect.fromLTWH(left, 218, widths[k], 7), 4),
          Paint()
            ..color = Color.lerp(style.muted.withOpacity(.35), style.accent, on)!);
      left += widths[k] + 7;
    }
  }

  /// ek j gol: pahola, andar nu kanu ane unchai badlay, shanagar fade thay
  void _art(Canvas c, Offset o, double x) {
    double near(PageArt a) {
      var w = 0.0;
      for (var k = 0; k < pages.length; k++) {
        if (pages[k].art == a) w += unit(1 - (x - k).abs());
      }
      return w;
    }

    final s = near(PageArt.search),
        k = near(PageArt.clock),
        b = near(PageArt.balloon);
    final all = math.max(.001, s + k + b);
    final centre = o.translate(-4 * s / all,
        (-4 * s - 8 * b) / all + 2 * math.sin(time * 2) * b);
    final outer = (24 * s + 29 * k + 28 * b) / all;
    final inner = 15 * s / all;
    final tall = 1 + .14 * b / all;
    final ink = style.dark ? Colors.white : const Color(0xFF241B3A);
    Paint line(double a, Color color, double w) =>
        stroke(Paint()..color = color.withOpacity(unit(a)), w)
          ..strokeCap = StrokeCap.round;

    if (s > .01) {
      final from = centre + Offset(outer, outer) * .66;
      c.drawLine(from, from + Offset(15 * s, 15 * s), line(s, ink, 8));
    }
    if (b > .01) {
      final base = centre.translate(0, outer * tall);
      for (final side in const [-1.0, 1.0]) {
        c.drawLine(base.translate(side * 9, -3),
            base.translate(side * 5, 10 * b), line(b, ink, 1.6));
      }
      c.drawRRect(
          rounded(
              Rect.fromCenter(
                  center: base.translate(0, 14 * b),
                  width: 13 * b,
                  height: 9 * b),
              2.5),
          Paint()..color = ink.withOpacity(unit(b)));
    }
    final body = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCenter(
          center: centre, width: outer * 2, height: outer * 2 * tall));
    if (inner > .5) {
      body.addOval(Rect.fromCircle(center: centre, radius: inner));
    }
    c.drawPath(body, Paint()..color = style.accent);
    if (b > .01) {
      c.drawOval(
          Rect.fromCenter(
              center: centre, width: outer * .8, height: outer * 2 * tall),
          Paint()..color = white(.32 * b));
    }
    if (k > .01) {
      c.drawCircle(centre, 22 * k, line(k * .45, Colors.white, 1.5));
      final m = time * 1.5;
      c.drawLine(centre, centre + Offset(math.sin(m), -math.cos(m)) * (17 * k),
          line(k, Colors.white, 3));
      c.drawLine(
          centre, centre + Offset(12 * k, 0), line(k, Colors.white, 3.4));
    }
  }
}
