import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/motion_theme.dart';
import '../core/motion_widgets.dart';

const _accent = Color(0xFF5A5BD0);
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];
const _fullMonths = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December'
];

class BloomDateRangePicker extends StatefulWidget {
  const BloomDateRangePicker({super.key, this.weekStart, this.onSelected});

  /// Koi pan Monday pass karo
  final DateTime? weekStart;
  final void Function(DateTime start, DateTime end)? onSelected;

  @override
  State<BloomDateRangePicker> createState() => _PickerState();
}

class _PickerState extends State<BloomDateRangePicker>
    with TickerProviderStateMixin {
  late final _open = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 550));
  late final _badge = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 400));
  late final DateTime _week = widget.weekStart ?? DateTime(2026, 12, 14);

  int? _start, _end;
  int _anchor = 0;
  bool _waitingEnd = false;
  Timer? _timer;

  DateTime _day(int i) => DateTime(_week.year, _week.month, _week.day + i);
  int get _nights => _start == null ? 0 : _end! - _start!;
  String _short(int i) => '${_months[_day(i).month - 1]} ${_day(i).day}';
  String get _range => _start == null
      ? 'Select dates'
      : '${_short(_start!)} – ${_day(_end!).month == _day(_start!).month ? _day(_end!).day : _short(_end!)}';

  @override
  void dispose() {
    _timer?.cancel();
    _open.dispose();
    _badge.dispose();
    super.dispose();
  }

  void _select(int a, int b) {
    final s = a < b ? a : b, e = a < b ? b : a;
    if (s == _start && e == _end) return;
    HapticFeedback.selectionClick();
    setState(() {
      _start = s;
      _end = e;
    });
    e > s ? _badge.forward() : _badge.reverse();
  }

  void _finish() {
    if (_nights == 0) return;
    _waitingEnd = false;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      _badge.reverse();
      _open.reverse();
      widget.onSelected?.call(_day(_start!), _day(_end!));
    });
  }

  void _tap(int i) {
    _timer?.cancel();
    if (_waitingEnd && i != _anchor) {
      _select(_anchor, i);
      _finish();
    } else {
      _anchor = i;
      _waitingEnd = true;
      _select(i, i);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final full = c.maxWidth.clamp(0.0, 360.0);
        return AnimatedBuilder(
          animation: Listenable.merge([_open, _badge]),
          builder: (context, _) {
            final t = Curves.easeInOutCubic.transform(_open.value);
            final b = Curves.easeOutBack.transform(_badge.value) * t;
            final w = lerpDouble(230, full, t)!;
            final h = lerpDouble(56, 180, t)!;
            return SizedBox(
              width: full,
              height: h + 48,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: w,
                  height: h,
                  child: CustomPaint(
                    painter: _BlobPainter(t, b, context.motion.dark),
                    child: Stack(clipBehavior: Clip.none, children: [
                      if (b > .05)
                        Positioned(
                          top: -34 * b,
                          left: 0,
                          right: 0,
                          child: Opacity(
                            opacity: b.clamp(0.0, 1.0),
                            child: Text(
                              '$_nights night${_nights == 1 ? '' : 's'}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: context.motion.ink,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      if (t < .4) _pill(1 - t / .4),
                      if (t > .5)
                        Positioned.fill(
                          child: ClipRect(
                            child: OverflowBox(
                              minWidth: full,
                              maxWidth: full,
                              minHeight: 180,
                              maxHeight: 180,
                              child: Opacity(
                                  opacity: (t - .5) * 2,
                                  child: _calendar()),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
            );
          },
        );
      });

  Widget _pill(double opacity) => Positioned.fill(
        child: Press(
          onTap: () {
            _waitingEnd = false;
            _open.forward();
            if (_nights > 0) _badge.forward();
          },
          child: Opacity(
            opacity: opacity,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(_nights > 0 ? Icons.check : Icons.calendar_today,
                  color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  _nights > 0 ? '$_range · ${_nights}n' : 'Select dates',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ]),
          ),
        ),
      );

  Widget _calendar() {
    final head = TextStyle(
        color: context.motion.ink, fontSize: 16, fontWeight: FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Row(children: [
          Text('${_fullMonths[_week.month - 1]} ${_week.year}', style: head),
          const Spacer(),
          Text(_range,
              style: head.copyWith(
                  color: context.motion.dark
                      ? const Color(0xFFA9AEFF)
                      : _accent, fontSize: 14)),
        ]),
        Divider(color: context.motion.line, height: 22),
        Row(children: [
          for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
            Expanded(
              child: Text(d,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.motion.muted)),
            ),
        ]),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, c) {
          final cell = c.maxWidth / 7;
          int at(double x) => (x / cell).floor().clamp(0, 6);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tap(at(d.localPosition.dx)),
            onHorizontalDragStart: (d) {
              _timer?.cancel();
              _anchor = at(d.localPosition.dx);
              _select(_anchor, _anchor);
            },
            onHorizontalDragUpdate: (d) =>
                _select(_anchor, at(d.localPosition.dx)),
            onHorizontalDragEnd: (_) => _finish(),
            child: SizedBox(
              height: 44,
              child: Stack(children: [
                if (_start != null)
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    left: _start! * cell,
                    width: (_nights + 1) * cell,
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                        decoration: context.motion.box(color: _accent, r: 22)),
                  ),
                Row(children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Center(
                        child: Text('${_day(i).day}',
                            style: TextStyle(
                                color: _start != null &&
                                        i >= _start! &&
                                        i <= _end!
                                    ? Colors.white
                                    : context.motion.ink,
                                fontSize: 16,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                ]),
              ]),
            ),
          );
        }),
      ]),
    );
  }
}

/// Glass card + upar thi nikalto nights badge
class _BlobPainter extends CustomPainter {
  _BlobPainter(this.t, this.badge, this.dark);
  final double t, badge;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    var path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, Radius.circular(lerpDouble(28, 34, t)!)));
    if (badge > .02) {
      final cx = size.width / 2, h = 40 * badge;
      const half = 56.0, neck = 16.0;
      final r = h.clamp(0.0, 20.0);
      final bud = Path()
        ..moveTo(cx - half - neck, 1)
        ..quadraticBezierTo(cx - half, 0, cx - half, -neck * badge)
        ..lineTo(cx - half, -h + r)
        ..quadraticBezierTo(cx - half, -h, cx - half + r, -h)
        ..lineTo(cx + half - r, -h)
        ..quadraticBezierTo(cx + half, -h, cx + half, -h + r)
        ..lineTo(cx + half, -neck * badge)
        ..quadraticBezierTo(cx + half, 0, cx + half + neck, 1)
        ..close();
      path = Path.combine(PathOperation.union, path, bud);
    }
    canvas.drawShadow(path, Colors.black, 12, false);
    final rect = Offset.zero & size;
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(const Color(0xFF5657B8), dark ? const Color(0xFF222436) : Colors.white, t)!,
            Color.lerp(const Color(0xFF4748BC), dark ? const Color(0xFF181622) : const Color(0xFFF1F2FA), t)!,
          ],
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = dark
            ? Colors.white.withValues(alpha: .25)
            : _accent.withValues(alpha: .22),
    );
  }

  @override
  bool shouldRepaint(_BlobPainter old) => old.t != t || old.badge != badge || old.dark != dark;
}
