import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/micro.dart';
import '../core/motion_button.dart';

/// 02 One-time code: chaar dabba ek tick bane
/// onVerify false aape to laal thai ne hale ane khali thay.
class OtpBoxes extends StatefulWidget {
  const OtpBoxes(
      {super.key, this.onVerify, this.successText = 'Verified', this.color});

  final Future<bool> Function(String code)? onVerify;
  final String successText;
  final Color? color;

  @override
  State<OtpBoxes> createState() => _OtpState();
}

class _OtpState extends State<OtpBoxes> {
  final _sim = _OtpSim();
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _sim.onTap = _open;
    _focus.addListener(() {
      _sim.focused = _focus.hasFocus;
      _sim.wake?.call();
    });
  }

  void _open() {
    if (_sim.phase == 2) {
      _text.clear();
      _sim.reset();
    }
    _focus.requestFocus();
    SystemChannels.textInput.invokeMethod<void>('TextInput.show');
  }

  Future<void> _changed(String value) async {
    if (_sim.phase != 0) return;
    if (value.length > _sim.code.length) {
      _sim.bounce[value.length - 1].v += 9;
      HapticFeedback.selectionClick();
    }
    _sim.code = value;
    _sim.wake?.call();
    if (value.length < 4) return;
    _sim.setPhase(1);
    final wait = Future<void>.delayed(const Duration(milliseconds: 450));
    var ok = true;
    try {
      ok = await (widget.onVerify?.call(value) ?? Future.value(true));
    } catch (_) {
      ok = false;
    }
    await wait;
    if (!mounted) return;
    _sim.setPhase(ok ? 2 : 3);
    HapticFeedback.mediumImpact();
    if (ok) {
      _focus.unfocus();
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    _text.clear();
    _sim.reset();
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        // keyboard mate chhupayelu field
        Positioned(
          left: 0,
          top: 0,
          width: 1,
          height: 1,
          child: Opacity(
            opacity: 0,
            child: Material(
              type: MaterialType.transparency,
              child: TextField(
                controller: _text,
                focusNode: _focus,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                onChanged: _changed,
              ),
            ),
          ),
        ),
        MicroCanvas(
            sim: _sim..successText = widget.successText,
            size: const Size(300, 96),
            color: widget.color ?? const Color(0xFFFF4A2D),
            label: 'One-time code'),
      ]);
}

class _OtpSim extends MicroSim {
  String code = '';
  int phase = 0; // 0 lakhe che, 1 tapas, 2 sachu, 3 khotu
  double phaseTime = 0;
  bool focused = false;
  VoidCallback? onTap;
  final bounce = List.generate(4, (_) => Spring());
  final merge = Spring(), ring = Spring();
  String successText = 'Verified';

  void setPhase(int p) {
    phase = p;
    phaseTime = 0;
    merge.to = p == 1 || p == 2 ? 1 : 0;
    wake?.call();
  }

  void reset() {
    code = '';
    setPhase(0);
  }

  @override
  void up(Offset p) => onTap?.call();

  @override
  void step(double dt) {
    phaseTime += dt;
    for (final s in bounce) {
      s.step(dt, 420, 20);
    }
    merge.step(dt, 210, 22);
    ring.to = math.min(code.length, 3).toDouble();
    ring.step(dt, 300, 23);
  }

  @override
  bool get busy =>
      focused ||
      phase == 1 ||
      phaseTime < 1 ||
      !merge.still ||
      !ring.still ||
      bounce.any((s) => !s.still);

  @override
  void paint(Canvas c, Size size) {
    const bw = 54.0, bh = 64.0;
    final mid = size.center(Offset.zero);
    final m = merge.x;
    final shake = phase == 3 && phaseTime < .5
        ? math.sin(phaseTime * 38) * 10 * (1 - phaseTime * 2)
        : 0.0;
    const red = Color(0xFFD7263D);
    // sharuat ma dabba bhega hoy, pachi chhuta pade
    final gap = ui.lerpDouble(-18, 14, pop(age, .1))!;

    if (m < .75) {
      for (var i = 0; i < 4; i++) {
        final home = mid.dx + (i - 1.5) * (bw + gap);
        final x = ui.lerpDouble(home, mid.dx, unit(m / .75))! + shake;
        final s = 1 + .08 * bounce[i].x;
        final r = Rect.fromCenter(
            center: Offset(x, mid.dy), width: bw * s, height: bh * s);
        card(c, r, 14, style);
        if (phase == 3) {
          c.drawRRect(rounded(r, 14), stroke(Paint()..color = red, 2));
        }
        if (i < code.length) {
          label(c, code[i], r.center.translate(0, -16 * bounce[i].x), 24,
              style.ink.withOpacity(unit(1 - m * 2.5)),
              weight: FontWeight.w800, font: style.font);
        }
      }
      if (phase == 0 && focused) {
        // ek ring je dabba thi dabba sarke
        final x = mid.dx + (ring.x - 1.5) * (bw + gap);
        final stretch = math.min(14.0, ring.v.abs() * 3);
        c.drawRRect(
            rounded(
                Rect.fromCenter(
                    center: Offset(x, mid.dy),
                    width: bw + stretch,
                    height: bh),
                14),
            stroke(Paint()..color = style.accent, 2));
        if (code.length < 4 && (time * 2).floor().isEven) {
          c.drawRect(Rect.fromCenter(center: Offset(x, mid.dy), width: 2, height: 22),
              Paint()..color = style.accent);
        }
      }
      return;
    }
    final u = unit((m - .75) / .25);
    final w = ui.lerpDouble(96, phase == 2 ? 136 : 48, u)!;
    final shape = rounded(Rect.fromCenter(center: mid, width: w, height: 48), 24);
    outerShadow(c, shape, style.accent.withOpacity(.45), 8, 11);
    c.drawRRect(shape, Paint()..color = style.accent);
    if (phase == 1) {
      c.drawArc(
          Rect.fromCircle(center: mid, radius: 11),
          time * 7,
          4,
          false,
          stroke(Paint()..color = Colors.white, 2.6)
            ..strokeCap = StrokeCap.round);
    } else {
      final tw = measure(successText, 15, FontWeight.w800, style.font);
      final left = mid.dx - (tw + 20) / 2;
      tick(c, Offset(left + 6, mid.dy), 1.1, (phaseTime - .05) / .3,
          Colors.white);
      label(c, successText, Offset(left + 20, mid.dy), 15,
          white(unit((phaseTime - .1) / .25)),
          align: 0, weight: FontWeight.w800, font: style.font);
      final r = unit(phaseTime / .6);
      c.drawRRect(
          rounded(
              Rect.fromCenter(
                  center: mid, width: w + 30 * r, height: 48 + 30 * r),
              40),
          stroke(Paint()..color = style.accent.withOpacity(1 - r), 2));
    }
  }
}
