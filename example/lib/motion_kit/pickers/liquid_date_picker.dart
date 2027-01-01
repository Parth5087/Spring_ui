import 'dart:math' as math;
import 'dart:ui';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

class AppColor {
  static const Color primaryColor = Color(0xFF4584F7);
  static const Color shadeColorTwo = Color(0xFF2862BD);
  static const Color subFontColor = Color(0xFF0B3A5D);
}

class Glass {
  static const LinearGradient flood = LinearGradient(
    colors: [AppColor.primaryColor, AppColor.shadeColorTwo],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Real frosted glass layer (Spring_ui style): BackdropFilter blur 24 with
/// TileMode.mirror, diagonal primary tint, radial inner glow, bright top
/// highlight line, and gradient shine border.
class GlassBox extends StatelessWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding,
    this.borderColor,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: AppColor.primaryColor.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 24,
            sigmaY: 24,
            tileMode: TileMode.mirror,
          ),
          child: CustomPaint(
            foregroundPainter: _ShineBorderPainter(
              radius: radius,
              borderColor: borderColor,
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColor.primaryColor.withValues(alpha: 0.22),
                          Colors.white.withValues(alpha: 0.48),
                          AppColor.primaryColor.withValues(alpha: 0.10),
                        ],
                        stops: const [0, 0.55, 1],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-0.7, -0.9),
                        radius: 1.1,
                        colors: [
                          Colors.white.withValues(alpha: 0.58),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 1,
                  left: radius * 0.6,
                  right: radius * 0.6,
                  child: Container(
                    height: 1.5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: 0.95),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: padding ?? EdgeInsets.zero,
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShineBorderPainter extends CustomPainter {
  const _ShineBorderPainter({
    required this.radius,
    this.borderColor,
  });

  final double radius;
  final Color? borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: borderColor == null
            ? [
                Colors.white.withValues(alpha: 0.95),
                Colors.white.withValues(alpha: 0.35),
              ]
            : [
                borderColor!,
                borderColor!.withValues(alpha: 0.35),
              ],
      ).createShader(rect);
    final innerRadius = radius > 0.75 ? radius - 0.75 : radius;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(0.75),
        Radius.circular(innerRadius),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ShineBorderPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.borderColor != borderColor;
}

class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool haptic;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: (_down && !reduceMotion) ? 0.965 : 1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}
// ─────────────────────────── Liquid date picker ───────────────────────────

const List<String> _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Opens a real frosted Liquid Glass calendar dialog.
/// [dark] null hoy to app ni theme pramane.
Future<DateTime?> showLiquidDatePicker(
  BuildContext context, {
  DateTime? initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
  bool? dark,
}) {
  final today = _day(DateTime.now());
  final minDate = firstDate != null ? _day(firstDate) : today;
  var maxDate =
      lastDate != null ? _day(lastDate) : DateTime(today.year + 3, 12, 31);
  if (maxDate.isBefore(minDate)) maxDate = minDate;
  final seed = initialDate != null ? _day(initialDate) : minDate;
  final initial =
      seed.isBefore(minDate) ? minDate : (seed.isAfter(maxDate) ? maxDate : seed);
  final isDark = dark ?? Theme.of(context).brightness == Brightness.dark;

  return showGeneralDialog<DateTime>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: const Color(0xFF041224).withValues(alpha: isDark ? .45 : .22),
    transitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (ctx, animation, _) => _PickerRoute(
      animation: animation,
      initialDate: initial,
      minDate: minDate,
      maxDate: maxDate,
      dark: isDark,
    ),
    // FadeTransition nathi: e BackdropFilter no blur bagade che
    transitionBuilder: (_, __, ___, child) => child,
  );
}

class _PickerRoute extends StatelessWidget {
  const _PickerRoute({
    required this.animation,
    required this.initialDate,
    required this.minDate,
    required this.maxDate,
    required this.dark,
  });

  final Animation<double> animation;
  final DateTime initialDate, minDate, maxDate;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final width = math.min(380.0, screen.width - 32);
    final picker = _Picker(
      width: width,
      initialDate: initialDate,
      minDate: minDate,
      maxDate: maxDate,
      dark: dark,
    );
    return AnimatedBuilder(
      animation: animation,
      child: picker,
      builder: (context, child) {
        final closing = animation.status == AnimationStatus.reverse;
        final t = Curves.easeOutCubic.transform(animation.value);
        final pop = closing ? t : Curves.easeOutBack.transform(animation.value);
        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 7 * t, sigmaY: 7 * t),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Transform.translate(
                    offset: Offset(0, 36 * (1 - pop)),
                    child: Transform.scale(
                      scale: .86 + .14 * pop,
                      child: Material(
                        color: Colors.transparent,
                        child: _Shell(
                            width: width, t: t, dark: dark, child: child!),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Liquid glass card: blur + rang vadhare + kinari par chamak + aangli pachal prakash
class _Shell extends StatefulWidget {
  const _Shell(
      {required this.width,
      required this.t,
      required this.dark,
      required this.child});
  final double width, t;
  final bool dark;
  final Widget child;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  Alignment _light = const Alignment(-.7, -.9);

  static const List<double> _saturate = [
    1.45, -.36, -.09, 0, 0, //
    -.21, 1.30, -.09, 0, 0, //
    -.21, -.36, 1.57, 0, 0, //
    0, 0, 0, 1, 0,
  ];

  void _move(Offset p) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    setState(() => _light = Alignment(
        (p.dx / box.size.width) * 2 - 1, (p.dy / box.size.height) * 2 - 1));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t.clamp(0.0, 1.0);
    final dark = widget.dark;
    final radius = BorderRadius.circular(36);
    return Listener(
      onPointerDown: (e) => _move(e.localPosition),
      onPointerMove: (e) => _move(e.localPosition),
      child: SizedBox(
        width: widget.width,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF041A3A)
                    .withValues(alpha: (dark ? .55 : .22) * t),
                blurRadius: 48,
                offset: const Offset(0, 24),
                blurStyle: BlurStyle.outer,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.compose(
                outer: ImageFilter.blur(
                    sigmaX: 30 * t, sigmaY: 30 * t, tileMode: TileMode.mirror),
                inner: const ColorFilter.matrix(_saturate),
              ),
              child: CustomPaint(
                painter: _GlassPainter(dark: dark, t: t, light: _light),
                foregroundPainter: _EdgePainter(dark: dark, t: t),
                child: Opacity(opacity: t, child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassPainter extends CustomPainter {
  const _GlassPainter({required this.dark, required this.t, required this.light});
  final bool dark;
  final double t;
  final Alignment light;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [
                  const Color(0xFF1C3358).withValues(alpha: .70 * t),
                  const Color(0xFF0B1730).withValues(alpha: .74 * t),
                  const Color(0xFF132A52).withValues(alpha: .70 * t),
                ]
              : [
                  const Color(0xFFDCE9FF).withValues(alpha: .66 * t),
                  Colors.white.withValues(alpha: .70 * t),
                  const Color(0xFFE3EDFF).withValues(alpha: .62 * t),
                ],
          stops: const [0, .55, 1],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: light,
          radius: .75,
          colors: [
            Colors.white.withValues(alpha: (dark ? .11 : .60) * t),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassPainter o) =>
      o.t != t || o.light != light || o.dark != dark;
}

class _EdgePainter extends CustomPainter {
  const _EdgePainter({required this.dark, required this.t});
  final bool dark;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(36));
    // jadai: andar vali narm chamak
    canvas.drawRRect(
      rr.deflate(3),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
        ..color = Colors.white.withValues(alpha: (dark ? .07 : .55) * t),
    );
    canvas.drawRRect(
      rr.deflate(.7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: (dark ? .55 : 1) * t),
            Colors.white.withValues(alpha: (dark ? .06 : .30) * t),
            Colors.white.withValues(alpha: (dark ? .05 : .25) * t),
            Colors.white.withValues(alpha: (dark ? .34 : .95) * t),
          ],
          stops: const [0, .35, .65, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_EdgePainter o) => o.t != t || o.dark != dark;
}

// ── calendar ni physics ──

const double _cellH = 44;

class _Spring2 {
  Offset p = Offset.zero, v = Offset.zero;
  void jump(Offset to) {
    p = to;
    v = Offset.zero;
  }

  void step(Offset to, double k, double d, double dt) {
    v += ((to - p) * k - v * d) * dt;
    p += v * dt;
  }
}

class _Cal extends ChangeNotifier {
  _Cal(this.selected, this.minDate, this.maxDate, this.width) {
    month = indexOf(selected);
    pos = month.toDouble();
    head.jump(centerOf(selected));
    tail.jump(head.p);
  }

  DateTime selected;
  final DateTime minDate, maxDate;
  final double width;

  int month = 0;
  double pos = 0, _pv = 0, lift = 0, _lv = 0, ripple = 1, intro = 0;
  bool swiping = false;
  Offset? finger; // droplet pakdyu hoy tyare
  final head = _Spring2(), tail = _Spring2();

  double get cellW => width / 7;
  int get maxMonth => indexOf(maxDate);
  int indexOf(DateTime d) =>
      (d.year - minDate.year) * 12 + d.month - minDate.month;
  DateTime monthAt(int i) => DateTime(minDate.year, minDate.month + i);
  int firstColumn(DateTime m) => DateTime(m.year, m.month).weekday % 7;
  bool enabled(DateTime d) => !d.isBefore(minDate) && !d.isAfter(maxDate);

  Offset centerOf(DateTime d) {
    final i = firstColumn(d) + d.day - 1;
    return Offset((i % 7 + .5) * cellW, (i ~/ 7 + .5) * _cellH);
  }

  DateTime? dateAt(Offset p) {
    if (p.dx < 0 || p.dx >= width || p.dy < 0 || p.dy >= _cellH * 6) return null;
    final m = monthAt(month);
    final n = (p.dy ~/ _cellH) * 7 + (p.dx ~/ cellW) - firstColumn(m) + 1;
    if (n < 1 || n > DateTime(m.year, m.month + 1, 0).day) return null;
    final d = DateTime(m.year, m.month, n);
    return enabled(d) ? d : null;
  }

  bool onDrop(Offset p) =>
      indexOf(selected) == month && (p - centerOf(selected)).distance < 28;

  void select(DateTime d) {
    if (!enabled(d)) return;
    if (d != selected) {
      selected = d;
      ripple = 0;
      HapticFeedback.selectionClick();
    }
    month = indexOf(d);
    notifyListeners();
  }

  void showMonth(int i) {
    final n = i.clamp(0, maxMonth);
    if (n != month) HapticFeedback.selectionClick();
    month = n;
    notifyListeners();
  }

  bool get settled =>
      intro >= 1 &&
      ripple >= 1 &&
      finger == null &&
      !swiping &&
      (pos - month).abs() < .001 &&
      _pv.abs() < .01 &&
      lift.abs() < .003 &&
      _lv.abs() < .03 &&
      (head.p - centerOf(selected)).distance < .1 &&
      (tail.p - head.p).distance < .1 &&
      head.v.distance < 1;

  void advance(double seconds) {
    var left = math.min(seconds, .033);
    while (left > 0) {
      final dt = math.min(left, 1 / 240);
      left -= dt;
      intro = math.min(1, intro + dt / .75);
      ripple = math.min(1, ripple + dt / .5);
      if (!swiping) {
        _pv += ((month - pos) * 210 - _pv * 27) * dt;
        pos += _pv * dt;
      }
      _lv += (((finger != null ? 1 : 0) - lift) * 340 - _lv * 26) * dt;
      lift += _lv * dt;
      final target = finger ?? centerOf(selected);
      head.step(target, finger != null ? 620 : 330, finger != null ? 42 : 27, dt);
      tail.step(head.p, 240, 27, dt);
    }
    notifyListeners();
  }
}

class _Picker extends StatefulWidget {
  const _Picker({
    required this.width,
    required this.initialDate,
    required this.minDate,
    required this.maxDate,
    required this.dark,
  });

  final double width;
  final DateTime initialDate, minDate, maxDate;
  final bool dark;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> with SingleTickerProviderStateMixin {
  static const double _pad = 18;
  late final _Cal cal = _Cal(widget.initialDate, widget.minDate, widget.maxDate,
      widget.width - _pad * 2);
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _monthGrid = false;
  Offset _downAt = Offset.zero;
  double _swipeFrom = 0;
  bool _dropDrag = false;

  Color get ink => widget.dark ? const Color(0xFFEAF2FF) : AppColor.subFontColor;
  Color get chipFill => widget.dark
      ? Colors.white.withValues(alpha: .09)
      : Colors.white.withValues(alpha: .66);
  Color get chipEdge => widget.dark
      ? Colors.white.withValues(alpha: .16)
      : Colors.white.withValues(alpha: .95);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      cal.advance((elapsed - _last).inMicroseconds / 1e6);
      _last = elapsed;
      if (cal.settled) _ticker.stop();
    });
    _wake();
  }

  @override
  void dispose() {
    _ticker.dispose();
    cal.dispose();
    super.dispose();
  }

  void _wake() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  // ── gestures ──
  void _grab(Offset p) {
    _dropDrag = true;
    HapticFeedback.mediumImpact();
    _follow(p);
  }

  void _follow(Offset p) {
    cal.finger = Offset(
        p.dx.clamp(cal.cellW / 2, cal.width - cal.cellW / 2),
        p.dy.clamp(_cellH / 2, _cellH * 5.5));
    final d = cal.dateAt(p);
    if (d != null) cal.select(d);
    _wake();
  }

  void _release() {
    cal.finger = null;
    _dropDrag = false;
    _wake();
  }

  void _panStart() {
    if (cal.onDrop(_downAt)) {
      _grab(_downAt);
    } else {
      cal.swiping = true;
      _swipeFrom = cal.pos;
      _wake();
    }
  }

  void _panUpdate(Offset p) {
    if (_dropDrag) {
      _follow(p);
    } else if (cal.swiping) {
      var next = _swipeFrom - (p.dx - _downAt.dx) / cal.width;
      if (next < 0) next *= .3;
      if (next > cal.maxMonth) next = cal.maxMonth + (next - cal.maxMonth) * .3;
      cal.pos = next;
      _wake();
    }
  }

  void _panEnd(double velocity) {
    if (_dropDrag) {
      _release();
    } else if (cal.swiping) {
      cal.swiping = false;
      var target = cal.pos.round();
      if (velocity < -280) target = cal.pos.floor() + 1;
      if (velocity > 280) target = cal.pos.ceil() - 1;
      cal.showMonth(target);
      _wake();
    }
  }

  void _step(int delta) {
    if (_monthGrid) {
      cal.showMonth(cal.month + delta * 12);
    } else {
      cal.showMonth(cal.month + delta);
    }
    _wake();
  }

  @override
  Widget build(BuildContext context) {
    final today = _day(DateTime.now());
    final quick = <(String, DateTime)>[
      ('Today', today),
      ('Tomorrow', DateTime(today.year, today.month, today.day + 1)),
      (
        'Next Mon',
        DateTime(today.year, today.month, today.day + 8 - today.weekday)
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(_pad, 20, _pad, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(animation: cal, builder: (_, __) => _header()),
          const SizedBox(height: 14),
          SizedBox(
            height: 22 + _cellH * 6,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: ScaleTransition(
                  scale: Tween<double>(begin: .92, end: 1).animate(a),
                  child: child,
                ),
              ),
              child: _monthGrid ? _monthPicker() : _dayGrid(today),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedBuilder(
            animation: cal,
            builder: (_, __) => Row(
              children: [
                for (final (i, q) in quick.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _quickChip(q.$1, q.$2)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _footer(),
        ],
      ),
    );
  }

  Widget _header() {
    final m = cal.monthAt(cal.month);
    final canPrev = cal.month > 0;
    final canNext = cal.month < cal.maxMonth;
    return Row(
      children: [
        Expanded(
          child: PressScale(
            onTap: () => setState(() => _monthGrid = !_monthGrid),
            child: Row(
              children: [
                Flexible(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween<Offset>(
                                begin: const Offset(0, .35), end: Offset.zero)
                            .animate(a),
                        child: child,
                      ),
                    ),
                    child: Text.rich(
                      key: ValueKey('$_monthGrid ${cal.month}'),
                      TextSpan(children: [
                        if (!_monthGrid)
                          TextSpan(text: '${_months[m.month - 1]} '),
                        TextSpan(
                          text: '${m.year}',
                          style: TextStyle(
                            fontWeight:
                                _monthGrid ? FontWeight.w900 : FontWeight.w500,
                            color: ink.withValues(alpha: _monthGrid ? 1 : .5),
                          ),
                        ),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.3,
                        color: ink,
                      ),
                    ),
                  ),
                ),
                AnimatedRotation(
                  turns: _monthGrid ? .5 : 0,
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutBack,
                  child: const Icon(Icons.expand_more_rounded,
                      color: AppColor.primaryColor),
                ),
              ],
            ),
          ),
        ),
        _arrow(Icons.chevron_left_rounded, canPrev ? () => _step(-1) : null),
        const SizedBox(width: 8),
        _arrow(Icons.chevron_right_rounded, canNext ? () => _step(1) : null),
      ],
    );
  }

  Widget _arrow(IconData icon, VoidCallback? onTap) => PressScale(
        onTap: onTap,
        child: AnimatedOpacity(
          opacity: onTap == null ? .3 : 1,
          duration: const Duration(milliseconds: 200),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: chipFill,
              shape: BoxShape.circle,
              border: Border.all(color: chipEdge),
            ),
            child: Icon(icon, size: 21, color: ink),
          ),
        ),
      );

  Widget _dayGrid(DateTime today) => Column(
        key: const ValueKey('days'),
        children: [
          Row(
            children: [
              for (final (i, d)
                  in const ['S', 'M', 'T', 'W', 'T', 'F', 'S'].indexed)
                Expanded(
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: (i == 0 ? AppColor.primaryColor : ink)
                          .withValues(alpha: .65),
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
            ],
          ),
          const Spacer(),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (e) {
              final d = cal.dateAt(e.localPosition);
              if (d != null) {
                cal.select(d);
                _wake();
              }
            },
            onPanDown: (e) => _downAt = e.localPosition,
            onPanStart: (_) => _panStart(),
            onPanUpdate: (e) => _panUpdate(e.localPosition),
            onPanEnd: (e) => _panEnd(e.velocity.pixelsPerSecond.dx),
            onPanCancel: () {
              if (_dropDrag || cal.swiping) _panEnd(0);
            },
            onLongPressStart: (e) => _grab(e.localPosition),
            onLongPressMoveUpdate: (e) => _follow(e.localPosition),
            onLongPressEnd: (_) => _release(),
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size(cal.width, _cellH * 6),
                painter: _GridPainter(cal, today, ink, widget.dark,
                    DefaultTextStyle.of(context).style.fontFamily),
              ),
            ),
          ),
        ],
      );

  Widget _monthPicker() => AnimatedBuilder(
        key: const ValueKey('months'),
        animation: cal,
        builder: (_, __) {
          final year = cal.monthAt(cal.month).year;
          return GridView.count(
            crossAxisCount: 3,
            padding: const EdgeInsets.only(top: 8),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: cal.width / 3 / 62,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < 12; i++) _monthChip(year, i),
            ],
          );
        },
      );

  Widget _monthChip(int year, int i) {
    final index = cal.indexOf(DateTime(year, i + 1));
    final ok = index >= 0 && index <= cal.maxMonth;
    final on = index == cal.month;
    return PressScale(
      onTap: ok
          ? () {
              cal.showMonth(index);
              cal.pos = index.toDouble();
              setState(() => _monthGrid = false);
              _wake();
            }
          : null,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: on ? Glass.flood : null,
          color: on ? null : chipFill,
          border: Border.all(color: chipEdge),
        ),
        child: Text(
          _months[i].substring(0, 3),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: on ? Colors.white : ink.withValues(alpha: ok ? 1 : .25),
          ),
        ),
      ),
    );
  }

  Widget _quickChip(String label, DateTime date) {
    final ok = cal.enabled(date);
    final on = cal.selected == date;
    return PressScale(
      haptic: false,
      onTap: ok
          ? () {
              setState(() => _monthGrid = false);
              cal.select(date);
              _wake();
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: on
              ? AppColor.primaryColor.withValues(alpha: widget.dark ? .32 : .16)
              : chipFill,
          border: Border.all(
              color: on
                  ? AppColor.primaryColor.withValues(alpha: .7)
                  : chipEdge),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: ink.withValues(alpha: ok ? 1 : .3),
          ),
        ),
      ),
    );
  }

  Widget _footer() => Row(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: cal,
              builder: (_, __) {
                final d = cal.selected;
                const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, if (current != null) current],
                  ),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween<Offset>(
                              begin: const Offset(0, .5), end: Offset.zero)
                          .animate(a),
                      child: child,
                    ),
                  ),
                  child: Text(
                    '${names[d.weekday - 1]}, ${_months[d.month - 1].substring(0, 3)} ${d.day}',
                    key: ValueKey(d),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 16),
                  ),
                );
              },
            ),
          ),
          PressScale(
            onTap: () => Navigator.of(context).pop(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text('Cancel',
                  style: TextStyle(
                      color: ink.withValues(alpha: .7),
                      fontWeight: FontWeight.w700,
                      fontSize: 14)),
            ),
          ),
          const SizedBox(width: 6),
          PressScale(
            onTap: () => Navigator.of(context).pop(cal.selected),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 26, vertical: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: Glass.flood,
                border: Border.all(color: Colors.white.withValues(alpha: .45)),
                boxShadow: [
                  BoxShadow(
                    color: AppColor.primaryColor.withValues(alpha: .45),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Text('Select',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14)),
            ),
          ),
        ],
      );
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.cal, this.today, this.ink, this.dark, this.font)
      : super(repaint: cal);

  final _Cal cal;
  final DateTime today;
  final Color ink;
  final bool dark;
  final String? font;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect((Offset.zero & size).inflate(10));
    final first = cal.pos.floor();
    for (var i = first; i <= first + 1; i++) {
      final away = i - cal.pos;
      if (i < 0 || i > cal.maxMonth || away.abs() >= .999) continue;
      canvas.save();
      canvas.translate(away * size.width, 0);
      _page(canvas, i, 1 - away.abs() * .7);
      canvas.restore();
    }
    canvas.restore();
  }

  void _page(Canvas canvas, int index, double alpha) {
    final month = cal.monthAt(index);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final column = cal.firstColumn(month);
    final has = cal.indexOf(cal.selected) == index;
    final lift = cal.lift.clamp(0.0, 1.0);
    final head = cal.head.p, tail = cal.tail.p;

    Rect lens = Rect.zero;
    if (has) {
      // ripple
      if (cal.ripple < 1) {
        canvas.drawCircle(
          cal.centerOf(cal.selected),
          19 + 24 * Curves.easeOutCubic.transform(cal.ripple),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = AppColor.primaryColor
                .withValues(alpha: .5 * (1 - cal.ripple) * alpha),
        );
      }
      _drop(canvas, head, tail, (1 - lift) * alpha);
      if (lift > .01) {
        final stretch = (cal.head.v.distance / 2600).clamp(0.0, .2);
        final r = 19 + 12 * lift;
        lens = Rect.fromCenter(
            center: head,
            width: r * 2 * (1 + stretch),
            height: r * 2 * (1 - stretch * .5));
        _lensBody(canvas, lens, lift * alpha);
      }
    }

    for (var n = 1; n <= days; n++) {
      final date = DateTime(month.year, month.month, n);
      final cell = column + n - 1;
      final c = cal.centerOf(date);
      final appear = Curves.easeOutBack.transform(
          ((cal.intro * .75 - (cell % 7 + cell ~/ 7) * .028) / .3)
              .clamp(0.0, 1.0));
      if (appear <= 0) continue;
      final ok = cal.enabled(date);
      final dist = has ? (c - head).distance : 999.0;
      final cover = (1 - (dist - 8) / 14).clamp(0.0, 1.0) * (1 - lift);
      final zoom = 1 + .5 * lift * (1 - dist / 32).clamp(0.0, 1.0);
      final base = ok
          ? (cell % 7 == 0 ? Color.lerp(ink, AppColor.primaryColor, .65)! : ink)
          : ink.withValues(alpha: .22);
      final color = Color.lerp(base, Colors.white, cover)!;
      final text = TextPainter(
        textDirection: ui.TextDirection.ltr,
        text: TextSpan(
          text: '$n',
          style: TextStyle(
            fontFamily: font,
            fontSize: 15,
            fontWeight: cover > .5 ? FontWeight.w900 : FontWeight.w600,
            color: color.withValues(
                alpha: color.a * alpha * appear.clamp(0.0, 1.0)),
          ),
        ),
      )..layout();
      canvas.save();
      canvas.translate(c.dx, c.dy + 8 * (1 - appear));
      canvas.scale(zoom * (.6 + .4 * appear));
      text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
      canvas.restore();
      text.dispose();
      if (date == today) {
        canvas.drawCircle(
          c + const Offset(0, 13),
          2.2,
          Paint()
            ..color = Color.lerp(AppColor.primaryColor, Colors.white, cover)!
                .withValues(alpha: alpha),
        );
      }
    }

    if (has && lift > .01) _lensRim(canvas, lens, lift * alpha);
  }

  // pani nu tipu: aagal motu golu, pachal poonchdi
  void _drop(Canvas canvas, Offset head, Offset tail, double alpha) {
    if (alpha <= .01) return;
    const r = 19.0;
    final delta = tail - head;
    final dist = delta.distance;
    final tailR = r * (1 - math.min(.6, dist / 150));
    var shape = Path()..addOval(Rect.fromCircle(center: head, radius: r));
    if (dist > 1.5) {
      final n = Offset(-delta.dy, delta.dx) / dist;
      final mid = head + delta * .5;
      final waist = math.max(2.0, math.min(r, tailR) - dist * .14);
      final neck = Path()
        ..moveTo(head.dx + n.dx * r, head.dy + n.dy * r)
        ..quadraticBezierTo(mid.dx + n.dx * waist, mid.dy + n.dy * waist,
            tail.dx + n.dx * tailR, tail.dy + n.dy * tailR)
        ..lineTo(tail.dx - n.dx * tailR, tail.dy - n.dy * tailR)
        ..quadraticBezierTo(mid.dx - n.dx * waist, mid.dy - n.dy * waist,
            head.dx - n.dx * r, head.dy - n.dy * r)
        ..close();
      shape = Path.combine(PathOperation.union, shape, neck);
      shape = Path.combine(PathOperation.union, shape,
          Path()..addOval(Rect.fromCircle(center: tail, radius: tailR)));
    }
    canvas.drawPath(
      shape.shift(const Offset(0, 6)),
      Paint()
        ..color = AppColor.primaryColor.withValues(alpha: .45 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..shader = ui.Gradient.linear(
          head - const Offset(r, r),
          head + const Offset(r, r),
          [
            const Color(0xFF6AA6FF).withValues(alpha: alpha),
            AppColor.shadeColorTwo.withValues(alpha: alpha),
          ],
        ),
    );
    canvas.drawCircle(
      head,
      r - .8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = ui.Gradient.linear(
          head - const Offset(0, r),
          head + const Offset(0, r),
          [
            Colors.white.withValues(alpha: .95 * alpha),
            Colors.white.withValues(alpha: .08 * alpha),
            Colors.white.withValues(alpha: .55 * alpha),
          ],
          const [0, .55, 1],
        ),
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: head + const Offset(0, -12.5), width: 18, height: 6),
      Paint()..color = Colors.white.withValues(alpha: .34 * alpha),
    );
  }

  void _lensBody(Canvas canvas, Rect rect, double a) {
    final shape =
        RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
    canvas.drawRRect(
      shape.shift(const Offset(0, 8)),
      Paint()
        ..color = const Color(0xFF0A2C66).withValues(alpha: .28 * a)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          dark
              ? [
                  const Color(0xFF2B4670).withValues(alpha: .96 * a),
                  const Color(0xFF1B3157).withValues(alpha: .96 * a),
                ]
              : [
                  Colors.white.withValues(alpha: .97 * a),
                  const Color(0xFFEAF2FF).withValues(alpha: .97 * a),
                ],
        ),
    );
  }

  void _lensRim(Canvas canvas, Rect rect, double a) {
    final shape =
        RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
    canvas.drawRRect(
      shape.deflate(2.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2)
        ..shader = ui.Gradient.sweep(
          rect.center,
          [
            const Color(0xFF00C8FF).withValues(alpha: 0),
            const Color(0xFFB46CFF).withValues(alpha: .75 * a),
            const Color(0xFFFF6B8A).withValues(alpha: .35 * a),
            const Color(0xFFFFC53D).withValues(alpha: .70 * a),
            const Color(0xFF52E08A).withValues(alpha: .70 * a),
            const Color(0xFF00C8FF).withValues(alpha: 0),
          ],
          const [0, .25, .45, .65, .8, 1],
        ),
    );
    canvas.drawRRect(
      shape.deflate(.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          [
            Colors.white.withValues(alpha: (dark ? .7 : 1) * a),
            AppColor.primaryColor.withValues(alpha: .25 * a),
            Colors.white.withValues(alpha: (dark ? .4 : .9) * a),
          ],
          const [0, .5, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.ink != ink || old.dark != dark || old.today != today;
}
