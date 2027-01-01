import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/micro.dart';
import '../core/motion_button.dart';

/// 03 Typing dots: tapka pote jawab ban jay
/// reply null hoy to tapka, text aapo to bubble phelai ne shabd aave.
class TypingBubble extends StatefulWidget {
  const TypingBubble({
    super.key,
    this.message = 'Dinner at 8?',
    this.reply,
    this.seenText = 'Seen',
    this.onTap,
    this.color,
  });

  final String message, seenText;
  final String? reply;
  final VoidCallback? onTap;
  final Color? color;

  @override
  State<TypingBubble> createState() => _TypingState();
}

class _TypingState extends State<TypingBubble> {
  final _sim = _TypingSim();

  @override
  Widget build(BuildContext context) {
    _sim
      ..message = widget.message
      ..seenText = widget.seenText
      ..reply = widget.reply
      ..onTap = widget.onTap;
    return MicroCanvas(
        sim: _sim,
        size: const Size(300, 134),
        color: widget.color ??
            (Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF17A277)
                : const Color(0xFF046C4E)),
        label: widget.reply ?? 'Typing');
  }
}

class _TypingSim extends MicroSim {
  String message = '', seenText = '';
  String? reply, _last;
  VoidCallback? onTap;
  final width = Spring(62);
  double since = 0;

  @override
  void up(Offset p) => onTap?.call();

  @override
  void step(double dt) {
    if (reply != _last) {
      _last = reply;
      since = 0;
    }
    since += dt;
    width.to = reply == null
        ? 62
        : math.min(236.0, measure(reply!, 14, FontWeight.w600, style.font) + 34);
    width.step(dt, 260, 21);
  }

  @override
  bool get busy => reply == null || reply != _last || since < 1 || !width.still;

  @override
  void paint(Canvas c, Size size) {
    // aapno message
    final mine = measure(message, 14, FontWeight.w600, style.font) + 32;
    final sent = Rect.fromLTWH(size.width - 12 - mine, 10, mine, 42);
    final s = math.max(0.0, pop(age, .05));
    c.save();
    scaleAt(c, sent.bottomRight, s);
    outerShadow(c, rounded(sent, 21), style.accent.withOpacity(.35), 6, 8);
    c.drawRRect(rounded(sent, 21), Paint()..color = style.accent);
    label(c, message, sent.center, 14, Colors.white, font: style.font);
    c.restore();
    label(c, seenText, Offset(size.width - 16, 66), 11,
        style.muted.withOpacity(unit((age - .45) / .2)),
        align: 1, font: style.font);

    const mid = 100.0;
    final a = math.max(0.0, pop(age, .35));
    if (a <= 0) return;
    c.drawCircle(const Offset(22, mid + 6), 13 * a,
        Paint()..color = style.accent.withOpacity(.55));
    icon(c, Icons.person, const Offset(22, mid + 6), 17 * a, Colors.white);
    final r = Rect.fromLTWH(44, mid - 20, width.x, 40);
    c.save();
    scaleAt(c, r.bottomLeft, a);
    card(c, r, 20, style);
    if (reply == null) {
      for (var i = 0; i < 3; i++) {
        final wave = math.max(0.0, math.sin(time * 7 - i * .9));
        c.drawCircle(
            Offset(r.left + 19 + i * 12, mid - 5 * wave),
            3.4 + .8 * wave,
            Paint()..color = style.accent.withOpacity(.4 + .6 * wave));
      }
    } else {
      // ek ek shabd dekhay
      final words = reply!.split(' ');
      var x = r.left + 17;
      c.clipRect(r);
      for (var i = 0; i < words.length; i++) {
        final u = unit((since - .1 - .09 * i) / .2);
        label(c, words[i], Offset(x, mid + 5 * (1 - u)), 14,
            style.ink.withOpacity(u),
            align: 0, font: style.font);
        x += measure('${words[i]} ', 14, FontWeight.w600, style.font);
      }
    }
    c.restore();
  }
}

/// gallery mate: tapka -> jawab; tap karo to fari
class TypingDemo extends StatefulWidget {
  const TypingDemo({super.key});

  @override
  State<TypingDemo> createState() => _DemoState();
}

class _DemoState extends State<TypingDemo> {
  String? reply;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    setState(() => reply = null);
    _timer = Timer(const Duration(milliseconds: 2400),
        () => setState(() => reply = 'Already on my way!'));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      TypingBubble(reply: reply, onTap: _start);
}
