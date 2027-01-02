import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/micro.dart';
import '../core/motion_button.dart';

/// 10 Promo code: ticket faado, ochha paisa. Code par tap karo to fari.
class PromoTicket extends StatefulWidget {
  const PromoTicket({
    super.key,
    this.total = 80,
    this.percent = 20,
    this.code = 'SAVE20',
    this.currency = '₹',
    this.onApplied,
    this.color,
  });

  final double total;
  final int percent;
  final String code, currency;
  final ValueChanged<double>? onApplied;
  final Color? color;

  @override
  State<PromoTicket> createState() => _PromoState();
}

class _PromoState extends State<PromoTicket> {
  late final _PromoSim _sim = _PromoSim(widget.total);

  @override
  Widget build(BuildContext context) {
    _sim
      ..total = widget.total
      ..percent = widget.percent
      ..code = widget.code
      ..currency = widget.currency
      ..onApplied = widget.onApplied;
    return MicroCanvas(
        sim: _sim,
        size: const Size(300, 210),
        color: widget.color ?? const Color(0xFFF5790A),
        label: 'Promo code');
  }
}

class _PromoSim extends MicroSim {
  _PromoSim(double t) : price = Spring(t);

  double total = 0;
  int percent = 0;
  String code = '', currency = '';
  ValueChanged<double>? onApplied;
  final Spring price;
  final press = Spring(), stamp = Spring();
  bool applied = false;
  double torn = 0;

  static const apply = Rect.fromLTWH(184, 128, 86, 46);
  static const stub = Rect.fromLTWH(30, 128, 154, 46);

  @override
  void down(Offset p) {
    if (!applied && apply.contains(p)) press.to = 1;
  }

  @override
  void cancel() => press.to = 0;

  @override
  void up(Offset p) {
    press.to = 0;
    if (!applied && apply.contains(p)) {
      applied = true;
      torn = 0;
      price.to = total * (100 - percent) / 100;
      stamp.to = 1;
      HapticFeedback.mediumImpact();
      onApplied?.call(price.to);
    } else if (applied && stub.contains(p)) {
      applied = false;
      price.to = total;
      stamp.to = 0;
      HapticFeedback.selectionClick();
    }
  }

  @override
  void step(double dt) {
    if (applied) torn += dt;
    press.step(dt, 500, 24);
    price.step(dt, 70, 17);
    stamp.step(dt, 300, 19);
  }

  @override
  bool get busy =>
      (applied && torn < 1.2) || !press.still || !price.still || !stamp.still;

  @override
  void paint(Canvas c, Size size) {
    card(c, const Rect.fromLTWH(12, 8, 276, 184), 24, style);
    const green = Color(0xFF1FB76A);
    final save = total * percent / 100;
    label(
        c,
        applied ? 'You save $currency${save.toStringAsFixed(0)}' : 'Total',
        const Offset(150, 40),
        12.5,
        applied ? green : style.muted,
        font: style.font);
    // paisa (decimal) sachvay
    final cents = (price.to * 100).round() % 100;
    final paise = cents.toString().padLeft(2, '0');
    rollText(c, math.max(0.0, price.x - cents / 100),
        (n) => '$currency$n.$paise', const Offset(150, 80), 38, style.ink,
        font: style.font);
    final soft = Paint()..color = style.accent.withOpacity(style.dark ? .2 : .14);
    c.drawRRect(rounded(stub, 12), soft);
    final s = unit(stamp.x);
    label(c, code, Offset(stub.center.dx - 10 * s, stub.center.dy), 16, style.ink,
        weight: FontWeight.w800, font: style.font);
    if (s > .02) {
      final at = Offset(stub.center.dx + 38, stub.center.dy);
      c.drawCircle(at, 10 * math.max(0.0, stamp.x), Paint()..color = style.accent);
      tick(c, at, .9, (s - .3) / .7, Colors.white);
    }
    if (applied) {
      confetti(c, const Offset(145, 151), torn / 1.2, style.accent);
    }
    final fall = applied ? torn : 0.0;
    final alpha = unit(1 - (fall - .35) / .45);
    if (alpha <= 0) return;
    c.save();
    c.translate(apply.center.dx + 60 * fall,
        apply.center.dy - 70 * fall + 420 * fall * fall);
    c.rotate(fall * 2.4);
    c.scale(1 - .05 * press.x);
    final r = Rect.fromCenter(
        center: Offset.zero, width: apply.width, height: apply.height);
    final ticket = Path.combine(
        PathOperation.difference,
        Path()..addRRect(rounded(r, 12)),
        Path()
          ..addOval(Rect.fromCircle(center: Offset(r.left, r.top + 8), radius: 3.5))
          ..addOval(Rect.fromCircle(center: Offset(r.left, 0), radius: 3.5))
          ..addOval(
              Rect.fromCircle(center: Offset(r.left, r.bottom - 8), radius: 3.5)));
    c.drawPath(ticket, Paint()..color = style.accent.withOpacity(alpha));
    label(c, 'Apply', Offset.zero, 15, white(alpha),
        weight: FontWeight.w800, font: style.font);
    c.restore();
  }
}
