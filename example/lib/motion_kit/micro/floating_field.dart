import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/micro.dart';

/// 01 Text field: label khasi ne upar jay, border rang pakde
class FloatingField extends StatefulWidget {
  const FloatingField({
    super.key,
    this.label = 'Username',
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.obscure = false,
    this.check = _demoCheck,
    this.keyboardType,
    this.color,
    this.width = 270,
  });

  final String label;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged, onSubmitted;
  final bool obscure;

  /// value barabar hoy to success line aapo, nahi to null
  final String? Function(String value) check;

  static String? _demoCheck(String v) =>
      v.length >= 4 ? 'Nice, that one is free' : null;
  final TextInputType? keyboardType;
  final Color? color;
  final double width;

  @override
  State<FloatingField> createState() => _FloatingFieldState();
}

class _FloatingFieldState extends State<FloatingField>
    with SingleTickerProviderStateMixin {
  late final _trace = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520));
  Timer? _wait;
  String? _ok;

  late final TextEditingController _text =
      widget.controller ?? TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _text.addListener(_refresh);
    _focus.addListener(_onFocus);
  }

  void _refresh() {
    _wait?.cancel();
    setState(() => _ok = null);
    _wait = Timer(const Duration(milliseconds: 650), () {
      final message = widget.check(_text.text);
      if (!mounted || message == null) return;
      HapticFeedback.lightImpact();
      setState(() => _ok = message);
    });
  }

  void _onFocus() {
    if (_focus.hasFocus) {
      HapticFeedback.selectionClick();
      _trace.forward(from: 0);
    } else {
      _trace.reverse();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _text.removeListener(_refresh);
    if (widget.controller == null) _text.dispose();
    _focus.dispose();
    _wait?.cancel();
    _trace.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = MicroStyle()
      ..dark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.color ??
        (style.dark ? const Color(0xFF5B8CFF) : const Color(0xFF1D55D6));
    final on = _focus.hasFocus;
    final up = on || _text.text.isNotEmpty;
    const time = Duration(milliseconds: 260);
    const curve = Curves.easeOutBack;
    final field = GestureDetector(
      onTap: _focus.requestFocus,
      child: AnimatedContainer(
        duration: time,
        width: widget.width,
        height: 60,
        decoration: BoxDecoration(
          color: style.card,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: on
                    ? accent.withOpacity(.28)
                    : Colors.black.withOpacity(style.dark ? .45 : .12),
                blurRadius: on ? 22 : 18,
                offset: const Offset(0, 8)),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Stack(children: [
            AnimatedPositioned(
              duration: time,
              curve: curve,
              left: 16,
              top: up ? 8 : 19,
              child: AnimatedDefaultTextStyle(
                duration: time,
                style: DefaultTextStyle.of(context).style.copyWith(
                    fontSize: up ? 11.5 : 16,
                    fontWeight: FontWeight.w600,
                    color: on ? accent : style.muted),
                child: Text(widget.label),
              ),
            ),
            Positioned(
              left: 16,
              right: 46,
              bottom: 8,
              child: TextField(
                controller: _text,
                focusNode: _focus,
                obscureText: widget.obscure,
                keyboardType: widget.keyboardType,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                cursorColor: accent,
                cursorWidth: 2,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: style.ink),
                decoration: const InputDecoration.collapsed(hintText: ''),
              ),
            ),
            Positioned(
              right: 14,
              top: 19,
              child: AnimatedScale(
                scale: _ok == null ? 0 : 1,
                duration: const Duration(milliseconds: 380),
                curve: Curves.elasticOut,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration:
                      BoxDecoration(color: accent, shape: BoxShape.circle),
                  child:
                      const Icon(Icons.check, size: 15, color: Colors.white),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
    return SizedBox(
      width: widget.width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomPaint(
            foregroundPainter: _TracePainter(_trace, accent),
            child: field,
          ),
          SizedBox(
            height: 26,
            child: AnimatedSlide(
              offset: _ok == null ? const Offset(0, -.4) : Offset.zero,
              duration: time,
              curve: curve,
              child: AnimatedOpacity(
                opacity: _ok == null ? 0 : 1,
                duration: time,
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, top: 8),
                  child: Text(_ok ?? '',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: style.ink)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// focus thay tyare border niche thi banne baju dorai
class _TracePainter extends CustomPainter {
  _TracePainter(this.value, this.color) : super(repaint: value);
  final Animation<double> value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = Curves.easeInOutCubic.transform(value.value);
    if (u <= 0) return;
    const r = 16.0;
    final w = size.width, h = size.height;
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (final side in const [1.0, -1.0]) {
      final edge = side > 0 ? w - .9 : .9;
      final path = Path()
        ..moveTo(w / 2, h - .9)
        ..lineTo(edge - side * r, h - .9)
        ..quadraticBezierTo(edge, h - .9, edge, h - r)
        ..lineTo(edge, r)
        ..quadraticBezierTo(edge, .9, edge - side * r, .9)
        ..lineTo(w / 2, .9);
      final m = path.computeMetrics().first;
      canvas.drawPath(m.extractPath(0, m.length * u), pen);
    }
  }

  @override
  bool shouldRepaint(_TracePainter old) => old.color != color;
}
