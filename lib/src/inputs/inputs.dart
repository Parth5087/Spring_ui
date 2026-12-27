import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/glass.dart';
import '../effects/effects.dart';
import '../theme/spring_colors.dart';
import '../theme/spring_palettes.dart';

// ===========================================================================
// 2) OTP FUSION
// ===========================================================================
/// OTP entry boxes that flood blue and verify when complete.
class OtpFusion extends StatefulWidget {
  const OtpFusion({super.key, this.length = 4, this.onCompleted});

  final int length;
  final ValueChanged<String>? onCompleted;

  @override
  State<OtpFusion> createState() => _OtpFusionState();
}

class _OtpFusionState extends State<OtpFusion> {
  late final List<TextEditingController> _controllers =
      List.generate(widget.length, (_) => TextEditingController());
  late final List<FocusNode> _nodes =
      List.generate(widget.length, (_) => FocusNode());
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    for (final node in _nodes) {
      node.addListener(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();

  void _onChanged(int i, String value) {
    if (value.length > 1) {
      final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
      for (var j = 0; j < widget.length; j++) {
        _controllers[j].text = j < digits.length ? digits[j] : '';
      }
      _nodes[math.min(digits.length, widget.length - 1)].requestFocus();
    } else if (value.isNotEmpty && i < widget.length - 1) {
      _nodes[i + 1].requestFocus();
    }
    final done = _code.length == widget.length;
    setState(() => _verified = done);
    if (done) {
      HapticFeedback.mediumImpact();
      widget.onCompleted?.call(_code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              AnimatedContainer(
                duration: Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                width: 62,
                height: 72,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: _verified ? context.springFlood : null,
                  color: _verified ? null : Colors.white.withValues(alpha: 0.75),
                  border: Border.all(
                    color: _verified
                        ? Colors.white
                        : (_nodes[i].hasFocus
                            ? SpringColors.primaryColor
                            : SpringColors.primaryColor.withValues(alpha: 0.25)),
                    width: _nodes[i].hasFocus || _verified ? 2 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: SpringColors.shadeColorTwo
                          .withValues(alpha: _verified ? 0.35 : 0.10),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _controllers[i],
                  focusNode: _nodes[i],
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: _verified ? Colors.white : context.springSubInk,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    counterText: '',
                  ),
                  onChanged: (v) => _onChanged(i, v),
                  onTap: () => setState(() {}),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _verified
              ? const Row(
                  key: ValueKey('ok'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_rounded, color: SpringColors.successGreen, size: 20),
                    SizedBox(width: 6),
                    Text('OTP verified',
                        style: TextStyle(
                            color: SpringColors.successGreen, fontWeight: FontWeight.w800)),
                  ],
                )
              : Text(
                  'Enter the code sent to your phone',
                  key: ValueKey('hint'),
                  style: TextStyle(color: context.springSubInk),
                ),
        ),
      ],
    );
  }
}

// ===========================================================================
// 3) LIQUID GLASS CALENDAR
// ===========================================================================
/// A date-range calendar supporting tap-tap and slide selection.
class LiquidGlassCalendar extends StatefulWidget {
  const LiquidGlassCalendar({super.key, this.onRangeChanged});

  final void Function(DateTime start, DateTime end)? onRangeChanged;

  @override
  State<LiquidGlassCalendar> createState() => _LiquidGlassCalendarState();
}

class _LiquidGlassCalendarState extends State<LiquidGlassCalendar> {
  DateTime _month = DateTime(2026, 12);
  int _flipDir = 1;
  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  int? _start = 12;
  int? _end = 17;
  int? _dragAnchor;
  bool _collapsed = false;

  int get _daysInMonth => DateTime(_month.year, _month.month + 1, 0).day;
  int get _firstWeekday => DateTime(_month.year, _month.month, 1).weekday % 7;

  int? get _lo =>
      (_start == null || _end == null) ? _start : math.min(_start!, _end!);
  int? get _hi =>
      (_start == null || _end == null) ? _end : math.max(_start!, _end!);
  int get _count => (_lo == null || _hi == null) ? 0 : _hi! - _lo! + 1;

  void _emit() {
    if (_lo != null && _hi != null) {
      widget.onRangeChanged?.call(
        DateTime(_month.year, _month.month, _lo!),
        DateTime(_month.year, _month.month, _hi!),
      );
    }
  }

  /// Page-flip to the neighbouring month; selection days clamp into
  /// shorter months so the range never points past the last day.
  void _shiftMonth(int dir) {
    HapticFeedback.selectionClick();
    setState(() {
      _flipDir = dir;
      _month = DateTime(_month.year, _month.month + dir);
      final last = _daysInMonth;
      if (_start != null && _start! > last) _start = last;
      if (_end != null && _end! > last) _end = last;
    });
    _emit();
  }

  void _tapDay(int day) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_start == null || (_start != null && _end != null)) {
        _start = day;
        _end = null;
      } else {
        _end = day;
      }
    });
    _emit();
  }

  int? _dayAt(Offset pos, double width) {
    final cellW = width / 7;
    const cellH = 46.0;
    final col = (pos.dx / cellW).floor();
    final row = (pos.dy / cellH).floor();
    if (col < 0 || col > 6 || row < 0) return null;
    final day = row * 7 + col - _firstWeekday + 1;
    if (day < 1 || day > _daysInMonth) return null;
    return day;
  }

  @override
  Widget build(BuildContext context) {
    // Done collapses the calendar into its pill with a spring morph;
    // tapping the pill grows it back. Nothing jumps or disappears.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 480),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, a) => ScaleTransition(
        scale: Tween(begin: 0.86, end: 1.0).animate(a),
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.08), end: Offset.zero)
              .animate(a),
          child: child,
        ),
      ),
      child: (_collapsed && _lo != null && _hi != null)
          ? KeyedSubtree(
              key: const ValueKey('cal-collapsed'),
              child: _collapsedPill(context))
          : KeyedSubtree(
              key: const ValueKey('cal-open'), child: _openCalendar(context)),
    );
  }

  Widget _collapsedPill(BuildContext context) {
      return PressScale(
        onTap: () => setState(() => _collapsed = false),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: context.springFlood,
            boxShadow: [
              BoxShadow(
                color: context.springDeep.withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text('${_monthNames[_month.month - 1].substring(0, 3)} $_lo–$_hi · $_count days',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(width: 8),
              const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
            ],
          ),
        ),
      );
    }

  Widget _openCalendar(BuildContext context) {
    return GlassBox(
      radius: 30,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        children: [
          Row(
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                transitionBuilder: (child, a) => SlideTransition(
                  position: Tween(
                          begin: Offset(0.35 * _flipDir, 0), end: Offset.zero)
                      .animate(a),
                  child: child,
                ),
                child: Row(
                  key: ValueKey(_month),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_monthNames[_month.month - 1],
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: context.springInk)),
                    const SizedBox(width: 6),
                    Text('${_month.year}',
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color:
                                context.springSubInk.withValues(alpha: 0.55))),
                  ],
                ),
                  ),
                ),
              ),
              const Spacer(),
              for (final dir in const [-1, 1])
                PressScale(
                  onTap: () => _shiftMonth(dir),
                  child: Container(
                    width: 32,
                    height: 32,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.springSurface,
                      border: Border.all(
                          color:
                              context.springSubInk.withValues(alpha: 0.12),
                          width: 0.8),
                    ),
                    child: Icon(
                        dir < 0
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                        size: 20,
                        color: context.springPrimary),
                  ),
                ),
              if (_count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: context.springPrimary.withValues(alpha: context.springIsDark ? 0.22 : 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    transitionBuilder: (child, a) => ScaleTransition(
                        scale: Tween(begin: 0.7, end: 1.0).animate(a),
                        child: child),
                    child: Text('$_count days',
                        key: ValueKey(_count),
                        style: TextStyle(
                            color: context.springPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12)),
                  ),
                ),
              const SizedBox(width: 8),
              PressScale(
                onTap: () {
                  if (_lo != null && _hi != null) {
                    setState(() => _collapsed = true);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: context.springFlood,
                  ),
                  child: const Text('Done',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final d in const ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                Expanded(
                  child: Center(
                    child: Text(d,
                        style: TextStyle(
                            color: context.springSubInk,
                            fontWeight: FontWeight.w700,
                            fontSize: 12)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 520),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (current, previous) =>
                Stack(children: [...previous, if (current != null) current]),
            transitionBuilder: (child, a) => AnimatedBuilder(
              animation: a,
              builder: (context, c) {
                final t = a.value;
                final incoming =
                    (child.key as ValueKey<DateTime>?)?.value == _month;
                final angle =
                    (incoming ? (1 - t) : t) * 0.85 * _flipDir *
                        (incoming ? 1 : -1);
                return Transform(
                  alignment: _flipDir > 0
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0014)
                    ..rotateY(angle),
                  child: c,
                );
              },
              child: child,
            ),
            child: LayoutBuilder(
            key: ValueKey(_month),
            builder: (context, c) {
              final rows = ((_firstWeekday + _daysInMonth) / 7).ceil();
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) {
                  final day = _dayAt(d.localPosition, c.maxWidth);
                  if (day != null) _tapDay(day);
                },
                onHorizontalDragStart: (d) {
                  final day = _dayAt(d.localPosition, c.maxWidth);
                  if (day == null) return;
                  _dragAnchor = day;
                  setState(() {
                    _start = day;
                    _end = day;
                  });
                },
                onHorizontalDragUpdate: (d) {
                  final day = _dayAt(d.localPosition, c.maxWidth);
                  if (day == null || _dragAnchor == null) return;
                  if (day != _end) HapticFeedback.selectionClick();
                  setState(() {
                    _start = _dragAnchor;
                    _end = day;
                  });
                },
                onHorizontalDragEnd: (_) {
                  _dragAnchor = null;
                  _emit();
                },
                child: SizedBox(
                  height: rows * 46.0,
                  child: Column(
                    children: [
                      for (var r = 0; r < rows; r++)
                        SizedBox(
                          height: 46,
                          child: Row(
                            children: [
                              for (var col = 0; col < 7; col++)
                                Expanded(child: _dayCell(r * 7 + col - _firstWeekday + 1, col)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, a) => SlideTransition(
                position:
                    Tween(begin: const Offset(0, 0.5), end: Offset.zero)
                        .animate(a),
                child: child),
            child: Text(
              _end == null
                  ? 'Now tap the end date.'
                  : 'Tap a start date, then an end date — or slide your finger to select a range.',
              key: ValueKey(_end == null),
              textAlign: TextAlign.center,
              style: TextStyle(color: context.springSubInk, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayCell(int day, int col) {
    if (day < 1 || day > _daysInMonth) return const SizedBox.shrink();
    final inRange = _lo != null && _hi != null && day >= _lo! && day <= _hi!;
    final isStart = day == _lo;
    final isEnd = day == _hi;
    final isEndpoint = isStart || isEnd;
    final bandLeftRound = isStart || col == 0;
    final bandRightRound = isEnd || col == 6;
    final isToday =
        _month.year == 2026 && _month.month == 12 && day == 27;
    // Days rise in with a stagger whenever the month page flips.
    return TweenAnimationBuilder<double>(
      key: ValueKey('cal-$_month-$day'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 480 + math.min(day, 24) * 16),
      curve: Interval(
          (math.min(day, 24) * 16) / (480 + math.min(day, 24) * 16), 1,
          curve: Curves.easeOutBack),
      builder: (context, t, child) => Transform.translate(
        offset: Offset(0, (1 - t) * 12),
        child: Transform.scale(scale: 0.86 + 0.14 * t, child: child),
      ),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (inRange)
            Positioned(
              left: isStart ? 4 : 0,
              right: isEnd ? 4 : 0,
              top: 4,
              bottom: 4,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: context.springPrimary
                      .withValues(alpha: context.springIsDark ? 0.28 : 0.16),
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(bandLeftRound ? 999 : 0),
                    right: Radius.circular(bandRightRound ? 999 : 0),
                  ),
                ),
              ),
            ),
          // Pulse ring settles around a freshly picked endpoint.
          if (isEndpoint)
            TweenAnimationBuilder<double>(
              key: ValueKey('cal-pulse-$day-$_lo-$_hi'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 640),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) => Container(
                width: 42 + 14 * t,
                height: 42 + 14 * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.springPrimary
                        .withValues(alpha: 0.55 * (1 - t) + 0.10),
                    width: 2 - 1.2 * t,
                  ),
                ),
              ),
            ),
          AnimatedScale(
            scale: isEndpoint ? 1 : 0.16,
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutBack,
            child: AnimatedOpacity(
              opacity: isEndpoint ? 1 : 0.30,
              duration: const Duration(milliseconds: 260),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: context.springFlood,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: context.springDeep.withValues(alpha: 0.40),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$day',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight:
                      isEndpoint || inRange ? FontWeight.w900 : FontWeight.w600,
                  color: isEndpoint
                      ? Colors.white
                      : (inRange ? context.springPrimary : context.springInk),
                ),
              ),
              // Today marker dot under the number.
              AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                width: isToday ? 5 : 0,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isEndpoint ? Colors.white : context.springAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A toggle switch with an elastic knob and gradient track.
class ElasticToggle extends StatelessWidget {
  const ElasticToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.icon,
    this.color,
    this.height,
    this.iconSize,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;

  /// Recolors the on-state gradient; null uses the active palette.
  final Color? color;

  /// Overall height; null keeps the designed height.
  final double? height;

  /// Icon size; null keeps the designed size.
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: color, height: height, iconSize: iconSize, child: PressScale(
      onTap: () => onChanged(!value),
      child: SizedBox(
        width: 64,
        height: 36,
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: context.springSubInk.withValues(alpha: 0.14),
                ),
              ),
            ),
            Positioned.fill(
              child: AnimatedOpacity(
                opacity: value ? 1 : 0,
                duration: Duration(milliseconds: 300),
                curve: Curves.easeOut,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: context.springFlood,
                    boxShadow: [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedAlign(
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black12,
                          blurRadius: 6,
                          offset: Offset(0, 2)),
                    ],
                  ),
                  child: icon == null
                      ? null
                      : Icon(icon,
                          size: iconSize ?? 15,
                          color: value
                              ? SpringColors.shadeColorTwo
                              : context.springSubInk),
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }
}

// ===========================================================================
// 6) SEAT STEPPER
// ===========================================================================
/// A quantity stepper with a rolling number, for seats or counts.
class SeatStepper extends StatelessWidget {
  const SeatStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 4,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 999,
      padding: const EdgeInsets.all(6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _stepButton(
            context,
            icon: Icons.remove_rounded,
            filled: false,
            onTap: value > min ? () => onChanged(value - 1) : null,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RollingNumber(
                  value: value,
                  style: TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w900),
                ),
                Text('seats protected',
                    style: TextStyle(color: context.springSubInk, fontSize: 11)),
              ],
            ),
          ),
          _stepButton(
            context,
            icon: Icons.add_rounded,
            filled: true,
            onTap: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }

  Widget _stepButton(
    BuildContext context, {
    required IconData icon,
    required bool filled,
    required VoidCallback? onTap,
  }) {
    return PressScale(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.35 : 1,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: filled ? context.springFlood : null,
            color: filled ? null : context.springSurface,
            boxShadow: filled
                ? [
                    BoxShadow(
                      color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Icon(icon, color: filled ? Colors.white : context.springSubInk),
        ),
      ),
    );
  }
}

// ===========================================================================
// 10) PASSWORD STRENGTH
// ===========================================================================
/// A password field with a live strength meter.
class PasswordStrengthField extends StatefulWidget {
  const PasswordStrengthField({super.key, this.onChanged});

  final ValueChanged<String>? onChanged;

  @override
  State<PasswordStrengthField> createState() => _PasswordStrengthFieldState();
}

class _PasswordStrengthFieldState extends State<PasswordStrengthField> {
  final TextEditingController _controller = TextEditingController();
  bool _visible = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _strength {
    final v = _controller.text;
    var score = 0.0;
    if (v.length >= 8) score += 0.4;
    if (RegExp(r'[0-9]').hasMatch(v)) score += 0.3;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(v)) score += 0.3;
    return score;
  }

  Color get _barColor {
    if (_strength < 0.4) return SpringColors.dangerRed;
    if (_strength < 1) return SpringColors.accentYellow;
    return SpringColors.primaryColor;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassBox(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _controller,
            obscureText: !_visible,
            onChanged: (v) {
              setState(() {});
              widget.onChanged?.call(v);
            },
            decoration: InputDecoration(
              border: InputBorder.none,
              icon: Icon(Icons.lock_rounded, color: SpringColors.shadeColorTwo),
              hintText: 'Password',
              hintStyle:
                  TextStyle(color: context.springSubInk.withValues(alpha: 0.5)),
              suffixIcon: IconButton(
                icon: Icon(
                  _visible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: context.springSubInk,
                ),
                onPressed: () => setState(() => _visible = !_visible),
              ),
            ),
          ),
        ),
        SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Stack(
            children: [
              Container(height: 8, color: context.springSurface),
              AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                widthFactor: _strength.clamp(0.04, 1.0),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 8,
                  decoration: BoxDecoration(
                    color: _barColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _strength >= 1
              ? 'Strong password ✓'
              : 'Use at least 8 characters, one number and one symbol',
          style: TextStyle(
            color: _strength >= 1
                ? SpringColors.successGreen
                : context.springSubInk,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A liquid-glass star rating you slide across: the stars fill with the
/// active palette gradient, pop in sequence and sparkle as they land.
class LiquidRating extends StatefulWidget {
  const LiquidRating({super.key, this.value, this.onChanged, this.color});

  /// Current rating 0..5; null lets it manage its own state.
  final int? value;

  /// Called with the picked rating.
  final ValueChanged<int>? onChanged;

  /// Recolors filled stars; null uses the active palette.
  final Color? color;

  @override
  State<LiquidRating> createState() => _LiquidRatingState();
}

class _LiquidRatingState extends State<LiquidRating> {
  int _rating = 0;
  int get _value => widget.value ?? _rating;

  void _pickAt(double dx, double width) {
    final value = (dx / (width / 5)).ceil().clamp(1, 5);
    if (value != _value) {
      HapticFeedback.selectionClick();
      setState(() => _rating = value);
      widget.onChanged?.call(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _pickAt(d.localPosition.dx, 286),
          onHorizontalDragUpdate: (d) => _pickAt(d.localPosition.dx, 286),
          child: Container(
            width: 286, height: 68,
            decoration: BoxDecoration(
              color: context.springCard,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.primary.withValues(alpha: 0.28)),
              boxShadow: [BoxShadow(color: palette.primary.withValues(alpha: 0.16), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: Row(children: [
              for (var i = 1; i <= 5; i++)
                Expanded(child: _RatingStep(
                  active: i <= _value, index: i - 1, palette: palette,
                  icon: i <= _value ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 40,
                )),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        RollingNumber(value: _value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: palette.primary)),
        Text('/5', style: TextStyle(color: context.springSubInk, fontSize: 16)),
      ]),
      const SizedBox(height: 10),
      SizedBox(width: 286, child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Stack(children: [
          Container(height: 6, color: context.springSurface),
          AnimatedFractionallySizedBox(
            duration: const Duration(milliseconds: 520), curve: Curves.easeOutCubic,
            widthFactor: _value / 5,
            child: Container(height: 6, decoration: BoxDecoration(gradient: palette.flood, borderRadius: BorderRadius.circular(999))),
          ),
        ]),
      )),
    ]);
  }
}

/// One animated rating step: gradient icon on a glass disc, staggered
/// pop/tilt and a sparkle burst when it becomes active. Shared by the
/// rating widgets in this file so every style feels alive.
class _RatingStep extends StatelessWidget {
  const _RatingStep({required this.active, required this.index, required this.palette, required this.icon, this.size = 38, this.disc = true});
  final bool active;
  final int index;
  final SpringPalette palette;
  final IconData icon;
  final double size;
  final bool disc;

  @override
  Widget build(BuildContext context) {
    final delay = index * 55;
    return TweenAnimationBuilder<double>(
      key: ValueKey<bool>(active),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 520 + delay),
      curve: Curves.easeOutBack,
      builder: (context, t, child) {
        final pop = active ? 0.78 + 0.22 * t + math.sin(t * math.pi) * 0.05 : 1.0;
        return Transform.translate(
          offset: Offset(0, active ? -6 * math.sin(t * math.pi) - 2 * t : 0),
          child: Transform.rotate(
            angle: active ? (1 - t) * 0.35 : 0,
            child: Transform.scale(scale: pop, child: child),
          ),
        );
      },
      child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
        if (disc)
          AnimatedContainer(
            duration: Duration(milliseconds: 380 + delay), curve: Curves.easeOutCubic,
            width: size + 6, height: size + 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? palette.primary.withValues(alpha: 0.13) : context.springCard,
              border: Border.all(color: active ? palette.primary.withValues(alpha: 0.45) : context.springSubInk.withValues(alpha: 0.14)),
              boxShadow: active ? [BoxShadow(color: palette.primary.withValues(alpha: 0.28), blurRadius: 16, offset: const Offset(0, 6))] : null,
            ),
          ),
        if (active)
          for (var k = 0; k < 6; k++)
            TweenAnimationBuilder<double>(
              key: ValueKey<String>('burst-$index-$k'),
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 620 + delay),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) {
                final a = k * math.pi / 3 + index * 0.4;
                final r = 14 + 18 * t;
                return Transform.translate(
                  offset: Offset(math.cos(a) * r, math.sin(a) * r),
                  child: Opacity(opacity: (1 - t) * 0.9, child: Container(
                    width: 5, height: 5,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: k.isEven ? palette.primary : palette.deep),
                  )),
                );
              },
            ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          child: active
              ? ShaderMask(
                  key: const ValueKey<bool>(true),
                  shaderCallback: (bounds) => palette.flood.createShader(bounds),
                  child: Icon(icon, size: size, color: Colors.white),
                )
              : Icon(icon, key: const ValueKey<bool>(false), size: size, color: context.springSubInk.withValues(alpha: 0.38)),
        ),
      ]),
    );
  }
}

/// A toggle whose knob squashes and stretches in flight.
class ToggleSquash extends StatefulWidget {
  const ToggleSquash({super.key, this.value, this.onChanged, this.color});

  /// Whether the toggle is on; null lets it manage its own state.
  final bool? value;

  /// Called with the new value when tapped.
  final ValueChanged<bool>? onChanged;

  /// Recolors the on-state gradient; null uses the active palette.
  final Color? color;

  @override
  State<ToggleSquash> createState() => _ToggleSquashState();
}

class _ToggleSquashState extends State<ToggleSquash> {
  bool _on = true;
  bool _moving = false;

  bool get _value => widget.value ?? _on;

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: (_value ? SpringColors.successGreen : SpringColors.dangerRed)
                .withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(_value ? '● ENABLED' : '● DISABLED',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: _value ? SpringColors.successGreen : SpringColors.dangerRed)),
        ),
        const SizedBox(height: 16),
        PressScale(
          onTap: () {
            setState(() {
              _on = !_value;
              _moving = true;
            });
            widget.onChanged?.call(_on);
            Future.delayed(const Duration(milliseconds: 380), () {
              if (mounted) setState(() => _moving = false);
            });
          },
          child: AnimatedContainer(
            duration: Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            width: 76,
            height: 42,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: _value ? context.springFlood : null,
              color: _value ? null : context.springSubInk.withValues(alpha: 0.16),
              boxShadow: _value
                  ? [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.40),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ]
                  : null,
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 460),
              curve: Curves.easeOutBack,
              alignment: _value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                width: _moving ? 44 : 34,
                height: 34,
                decoration: BoxDecoration(
color: Colors.white,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black26,
                        blurRadius: 12,
                        offset: Offset(0, 5)),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: 10),
        Text(_value ? 'On · Active' : 'Off · Inactive',
            style: TextStyle(color: context.springSubInk, fontSize: 12)),
      ],
    ));
  }
}

// ===========================================================================
// 35) VELOCITY TILT + DETENT SCRUBBER
// ===========================================================================
/// A slider whose value bubble tilts with drag velocity.
class VelocityTiltSlider extends StatefulWidget {
  const VelocityTiltSlider({super.key});

  @override
  State<VelocityTiltSlider> createState() => _VelocityTiltSliderState();
}

class _VelocityTiltSliderState extends State<VelocityTiltSlider> {
  double _value = 0.55;
  double _tilt = 0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final x = 14 + (c.maxWidth - 28) * _value;
        return SizedBox(
          height: 104,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: (x - 38).clamp(0.0, c.maxWidth - 76),
                top: 0,
                child: AnimatedRotation(
                  turns: _tilt / 360,
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutBack,
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: 76,
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      gradient: context.springFlood,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: context.springPrimary.withValues(alpha: 0.45),
                          blurRadius: 16,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text('${(_value * 100).round()}%',
                            style: const TextStyle(color: Colors.white,
                                fontWeight: FontWeight.w900, fontSize: 17)),
                        const Text('VOLUME',
                            style: TextStyle(color: Colors.white70,
                                fontSize: 9,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 72,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (d) {
                    setState(() {
                      _value = (_value + d.delta.dx / (c.maxWidth - 28))
                          .clamp(0.0, 1.0);
                      _tilt = (d.delta.dx * 1.6).clamp(-16.0, 16.0);
                    });
                  },
                  onHorizontalDragEnd: (_) => setState(() => _tilt = 0),
                  child: SizedBox(
                    height: 32,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: context.springSurface,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: _value,
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(
                              gradient: context.springFlood,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        Positioned(
                          left: x - 14,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                  color: context.springPrimary, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 10,
                                    offset: Offset(0, 4)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A scrubber that snaps to chapters with haptic detents.
class DetentScrubber extends StatefulWidget {
  const DetentScrubber({super.key});

  @override
  State<DetentScrubber> createState() => _DetentScrubberState();
}

class _DetentScrubberState extends State<DetentScrubber> {
  double _value = 0.33;
  int _chapter = 1;
  bool _dragging = false;
  bool _nearStop = false;
  static const _chapters = ['Intro', 'Hook', 'Demo', 'Outro'];
  static const _stops = [0.0, 0.33, 0.66, 1.0];

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      child: Column(
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: _nearStop ? context.springFlood : null,
                  color: _nearStop
                      ? null
                      : context.springPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                              begin: const Offset(0, 0.35), end: Offset.zero)
                          .animate(anim),
                      child: child,
                    ),
                  ),
                  child: Text(
                      'Ch. ${_chapter + 1} · ${_chapters[_chapter]}',
                      key: ValueKey(_chapter),
                      style: TextStyle(
                          color:
                              _nearStop ? Colors.white : context.springDeep,
                          fontWeight: FontWeight.w900,
                          fontSize: 12)),
                ),
              ),
              const Spacer(),
              Text('2:${(58 - (_value * 40).round()).toString().padLeft(2, '0')}',
                  style: const TextStyle(fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, c) {
              final trackW = c.maxWidth - 36;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (d) {
                  setState(() => _dragging = true);
                },
                onHorizontalDragUpdate: (d) {
                  var v = (_value + d.delta.dx / trackW).clamp(0.0, 1.0);
                  var near = false;
                  for (var i = 0; i < _stops.length; i++) {
                    final dist = (v - _stops[i]).abs();
                    if (dist < 0.09) {
                      near = true;
                      // Magnetic pull: ease toward the stop instead of
                      // jumping straight onto it, so motion stays smooth.
                      final pull = 1 - dist / 0.09;
                      v = v + (_stops[i] - v) * pull * 0.55;
                      if (dist < 0.03) {
                        if (_chapter != i) HapticFeedback.selectionClick();
                        _chapter = i;
                      }
                    }
                  }
                  setState(() {
                    _value = v;
                    _nearStop = near;
                  });
                },
                onHorizontalDragEnd: (_) {
                  // Glide onto the nearest chapter when released close to it.
                  var best = _stops.first;
                  var bestDist = 1.0;
                  for (var i = 0; i < _stops.length; i++) {
                    final dist = (_value - _stops[i]).abs();
                    if (dist < bestDist) {
                      bestDist = dist;
                      best = _stops[i];
                      _chapter = i;
                    }
                  }
                  setState(() {
                    _dragging = false;
                    if (bestDist < 0.14) _value = best;
                    _nearStop = bestDist < 0.14;
                  });
                },
                onHorizontalDragCancel: () =>
                    setState(() => _dragging = false),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: _value),
                  duration: Duration(milliseconds: _dragging ? 90 : 420),
                  curve: Curves.easeOutCubic,
                  builder: (context, shown, _) {
                    final x = trackW * shown;
                    final thumb = _dragging ? 36.0 : 30.0;
                    return SizedBox(
                      height: 44,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.centerLeft,
                        children: [
                          Positioned(
                            left: 18,
                            right: 18,
                            child: Container(
                              height: 8,
                              decoration: BoxDecoration(
                                color: context.springSurface,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 18,
                            width: trackW * shown,
                            child: Container(
                              height: 8,
                              decoration: BoxDecoration(
                                gradient: context.springFlood,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          for (var i = 0; i < _stops.length; i++)
                            Positioned(
                              left: 18 + trackW * _stops[i] - 2,
                              child: AnimatedContainer(
                                duration:
                                    const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                width: 4,
                                height: _chapter == i && _nearStop ? 20 : 14,
                                decoration: BoxDecoration(
                                  color: _chapter == i
                                      ? context.springPrimary
                                      : context.springSubInk
                                          .withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          Positioned(
                            left: 18 + x - thumb / 2,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              width: thumb,
                              height: thumb,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: context.springFlood,
                                border: Border.all(
                                    color: Colors.white, width: 3),
                              ),
                              child: Center(
                                child: AnimatedScale(
                                  scale: _nearStop ? 1.25 : 1,
                                  duration:
                                      const Duration(milliseconds: 220),
                                  curve: Curves.easeOutBack,
                                  child: Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Intro', style: TextStyle(fontSize: 11, color: context.springSubInk)),
              Text('Hook', style: TextStyle(fontSize: 11, color: context.springSubInk)),
              Text('Demo', style: TextStyle(fontSize: 11, color: context.springSubInk)),
              Text('Outro', style: TextStyle(fontSize: 11, color: context.springSubInk)),
            ],
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A spending-limit slider that gets heavier near the limit.
class HeavyLimitCard extends StatefulWidget {
  const HeavyLimitCard({super.key});

  @override
  State<HeavyLimitCard> createState() => _HeavyLimitCardState();
}

class _HeavyLimitCardState extends State<HeavyLimitCard> {
  double _limit = 0.5; // \$10,000 .. \$50,000
  bool _set = false;

  int get _amount => 10000 + (_limit * 40000).round();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.springCard,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: SpringColors.primaryColor.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: SpringColors.shadeColorTwo.withValues(alpha: 0.10),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How heavy can today get?',
              style: TextStyle(color: context.springSubInk, fontSize: 12)),
          Text('\$${_amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}',
              style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedContainer(
                duration: Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                width: 54 + _limit * 34,
                height: 54 + _limit * 34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: context.springFlood,
                ),
                child: const Icon(Icons.directions_bus_rounded,
                    color: Colors.white, size: 34),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _limit < 0.4
                          ? 'Light and easy — no worries'
                          : (_limit < 0.75
                              ? 'Shop till it gets heavy.'
                              : 'Very heavy! Close to your limit'),
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                    Text('The closer to the limit, the harder it pushes back',
                        style: TextStyle(
                            color: context.springSubInk, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 18),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 9,
              activeTrackColor: SpringColors.accentYellow,
              inactiveTrackColor: context.springSurface,
              thumbColor: Colors.white,
              overlayColor: SpringColors.accentYellow.withValues(alpha: 0.2),
            ),
            child: Slider(
              value: _limit,
              onChanged: (v) => setState(() {
                _limit = v;
                _set = false;
              }),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF3E7D7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _shelfItem('🧺', '60 days'),
                _shelfItem('🍚', '8 days'),
                _shelfItem('🫙', '35 days'),
                _shelfItem('🍾', '3 nearly gone'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          PressScale(
            onTap: () {
              HapticFeedback.mediumImpact();
              setState(() => _set = true);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 420),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: _set ? SpringColors.successGreen : SpringColors.accentYellow,
              ),
              child: Text(
                _set ? '✓ Limit set' : 'Slide to set my limit →',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: _set ? Colors.white : context.springSubInk,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shelfItem(String emoji, String label) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 27)),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(label,
              style: const TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}


// ===========================================================================
// ===========================================================================

// 48) APP TEXT FIELD
/// A production text field: floating label, focus glow, error shake.
class SpringTextField extends StatefulWidget {
  const SpringTextField({
    super.key,
    required this.label,
    this.hint,
    this.icon,
    this.obscure = false,
    this.keyboardType,
    this.errorText,
    this.onChanged,
    this.controller,
  });

  final String label;
  final String? hint;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;

  @override
  State<SpringTextField> createState() => _SpringTextFieldState();
}

class _SpringTextFieldState extends State<SpringTextField>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _focused = false;
  bool _show = false;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
    _controller.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(SpringTextField old) {
    super.didUpdateWidget(old);
    if (widget.errorText != null && old.errorText != widget.errorText) {
      _shake.forward(from: 0);
      HapticFeedback.heavyImpact();
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _shake.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;
    final floated = _focused || _controller.text.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedBuilder(
          animation: _shake,
          builder: (context, child) {
            final dx = math.sin(_shake.value * math.pi * 5) *
                9 *
                (1 - _shake.value);
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: AnimatedContainer(
            duration: Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: context.springCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: hasError
                    ? SpringColors.dangerRed
                    : (_focused
                        ? SpringColors.shadeColorTwo
                        : SpringColors.primaryColor.withValues(alpha: 0.18)),
                width: _focused || hasError ? 1.8 : 1.2,
              ),
              boxShadow: _focused
                  ? [
                      BoxShadow(
                        color: SpringColors.primaryColor.withValues(alpha: 0.22),
                        blurRadius: 18,
                        offset: const Offset(0, 7),
                      ),
                    ]
                  : null,
            ),
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      widget.icon == null ? 18 : 52, 24, 52, 10),
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    obscureText: widget.obscure && !_show,
                    keyboardType: widget.keyboardType,
                    onChanged: widget.onChanged,
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      hintText: floated ? widget.hint : null,
                      hintStyle: TextStyle(
                          color: context.springSubInk.withValues(alpha: 0.45)),
                    ),
                  ),
                ),
                if (widget.icon != null)
                  Positioned(
                    left: 16,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: AnimatedScale(
                        scale: _focused ? 1.18 : 1,
                        duration: Duration(milliseconds: 300),
                        curve: Curves.easeOutBack,
                        child: Icon(widget.icon,
                            color: hasError
                                ? SpringColors.dangerRed
                                : (_focused
                                    ? SpringColors.shadeColorTwo
                                    : context.springSubInk
                                        .withValues(alpha: 0.55))),
                      ),
                    ),
                  ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  left: widget.icon == null ? 18 : 52,
                  top: floated ? 8 : 22,
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 280),
                    style: TextStyle(
                      fontSize: floated ? 11 : 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: floated ? 0.8 : 0,
                      color: hasError
                          ? SpringColors.dangerRed
                          : (_focused
                              ? SpringColors.shadeColorTwo
                              : context.springSubInk.withValues(alpha: 0.6)),
                    ),
                    child: Text(widget.label),
                  ),
                ),
                if (widget.obscure)
                  Positioned(
                    right: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: PressScale(
                        onTap: () => setState(() => _show = !_show),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 280),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(scale: animation, child: child),
                          child: Icon(
                            _show
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            key: ValueKey<bool>(_show),
                            color: context.springSubInk.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 300),
          crossFadeState:
              hasError ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          firstChild: const SizedBox(height: 6),
          secondChild: Padding(
            padding: const EdgeInsets.fromLTRB(6, 7, 0, 2),
            child: Row(
              children: [
                const Icon(Icons.error_rounded,
                    size: 15, color: SpringColors.dangerRed),
                const SizedBox(width: 6),
                Text(widget.errorText ?? '',
                    style: const TextStyle(
                        color: SpringColors.dangerRed,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// 51) CHILD SELECTOR
/// Selectable profile cards with gradient and check badge.
class ChildSelector extends StatefulWidget {
  const ChildSelector({super.key, this.onChanged});

  final ValueChanged<int>? onChanged;

  @override
  State<ChildSelector> createState() => _ChildSelectorState();
}

class _ChildSelectorState extends State<ChildSelector> {
  int _index = 0;
  static const _children = [
    ('Emma', 'Seat 3 · Route 4', '🧒'),
    ('Liam', 'Seat 5 · Route 4', '👧'),
    ('Noah', 'Seat 2 · Route 7', '👦'),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _children.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == 2 ? 0 : 10),
              child: PressScale(
                onTap: () {
                  setState(() => _index = i);
                  widget.onChanged?.call(i);
                },
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: i == _index ? context.springFlood : null,
                    color: i == _index ? null : Colors.white,
                    border: Border.all(
                        color: SpringColors.primaryColor.withValues(alpha: 0.16)),
                    boxShadow: i == _index
                        ? [
                            BoxShadow(
                              color: SpringColors.shadeColorTwo
                                  .withValues(alpha: 0.35),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AnimatedScale(
                            scale: i == _index ? 1.16 : 1,
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutBack,
                            child: Text(_children[i].$3,
                                style: const TextStyle(fontSize: 34)),
                          ),
                          if (i == _index)
                            Positioned(
                              top: -7,
                              right: -12,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: SpringColors.successGreen,
                                  border:
                                      Border.all(color: Colors.white, width: 2),
                                ),
                                child: const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 14),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 9),
                      Text(_children[i].$1,
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: i == _index
                                  ? Colors.white
                                  : context.springInk)),
                      Text(_children[i].$2,
                          style: TextStyle(
                              fontSize: 10,
                              color: i == _index
                                  ? Colors.white70
                                  : context.springSubInk)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// An interactive seat map with booked, available and selected seats.
class SeatMap extends StatefulWidget {
  const SeatMap({super.key, this.onChanged});

  final ValueChanged<Set<int>>? onChanged;

  @override
  State<SeatMap> createState() => _SeatMapState();
}

class _SeatMapState extends State<SeatMap> {
  final Set<int> _selected = {3};
  static const _booked = {1, 6, 9};

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.directions_bus_rounded,
                  color: SpringColors.shadeColorTwo),
              const SizedBox(width: 9),
              const Text('Choose your seats',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const Spacer(),
              Text('${_selected.length} seat',
                  style: const TextStyle(
                      color: SpringColors.shadeColorTwo,
                      fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 18),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 12,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.15,
            ),
            itemBuilder: (context, i) {
              final seat = i + 1;
              final booked = _booked.contains(seat);
              final selected = _selected.contains(seat);
              return PressScale(
                onTap: booked
                    ? null
                    : () {
                        setState(() {
                          selected
                              ? _selected.remove(seat)
                              : _selected.add(seat);
                        });
                        widget.onChanged?.call(_selected);
                      },
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 360),
                  curve: Curves.easeOutBack,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: selected ? context.springFlood : null,
                    color: selected
                        ? null
                        : (booked
                            ? context.springSubInk.withValues(alpha: 0.12)
                            : context.springSurface),
                  ),
                  child: Center(
                    child: booked
                        ? Icon(Icons.close_rounded,
                            color: context.springSubInk.withValues(alpha: 0.45))
                        : Text('$seat',
                            style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: selected
                                    ? Colors.white
                                    : context.springSubInk)),
                  ),
                ),
              );
            },
          ),
          SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _Legend(SpringColors.primaryColor, 'Yours'),
              _Legend(context.springSurface, 'Available'),
              _Legend(Color(0xFFD8DEE6), 'Booked'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(5)),
        ),
        SizedBox(width: 6),
        Text(label,
            style: TextStyle(
                fontSize: 11, color: context.springSubInk)),
      ],
    );
  }
}

// 53) WEEK DAY PICKER + TIME SLOTS
/// A day strip plus time-slot chips for scheduling.
class SchedulePicker extends StatefulWidget {
  const SchedulePicker({super.key});

  @override
  State<SchedulePicker> createState() => _SchedulePickerState();
}

class _SchedulePickerState extends State<SchedulePicker> {
  int _day = 2;
  int _slot = 1;
  static const _days = [
    ('Mon', '22'), ('Tue', '23'), ('Wed', '24'), ('Thu', '25'),
    ('Fri', '26'), ('Sat', '27'), ('Sun', '28'),
  ];
  static const _slots = ['7:00 AM', '7:40 AM', '8:15 AM', '3:15 PM', '4:00 PM'];

  /// Staggered entrance: rise + grow, no fading.
  Widget _rise(int index, Widget child) {
    final delay = index * 45;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 520 + delay),
      curve: Interval(delay / (520 + delay), 1, curve: Curves.easeOutBack),
      builder: (context, t, c) => Transform.translate(
        offset: Offset(0, (1 - t) * 16),
        child: Transform.scale(scale: 0.88 + 0.12 * t, child: c),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Live summary rolls whenever the day or slot changes.
        Row(
          children: [
            Icon(Icons.event_available_rounded,
                size: 19, color: context.springPrimary),
            const SizedBox(width: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 360),
              transitionBuilder: (child, a) => SlideTransition(
                position:
                    Tween(begin: const Offset(0, 0.55), end: Offset.zero)
                        .animate(a),
                child: child,
              ),
              child: Text(
                '${_days[_day].$1} ${_days[_day].$2} Dec · ${_slots[_slot]}',
                key: ValueKey('$_day-$_slot'),
                style: TextStyle(
                    color: context.springInk,
                    fontWeight: FontWeight.w900,
                    fontSize: 15),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (var i = 0; i < _days.length; i++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == 6 ? 0 : 7),
                  child: _rise(
                    i,
                    PressScale(
                      onTap: () => setState(() => _day = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutBack,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        // Selected card lifts and tilts toward the viewer
                        // inside its slot; height never changes.
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0012)
                          ..multiply(Matrix4.translationValues(
                              0, i == _day ? -5 : 0, 0))
                          ..multiply(
                              Matrix4.rotationX(i == _day ? -0.10 : 0)),
                        transformAlignment: Alignment.bottomCenter,
                        // Always a gradient (flood when selected, theme
                        // surface pair otherwise) so the card follows
                        // dark/light theme and never stays white in dark.
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: i == _day
                              ? context.springFlood
                              : LinearGradient(colors: [
                                  context.springSurface,
                                  context.springSurface,
                                ]),
                          border: Border.all(
                              color: i == _day
                                  ? Colors.white.withValues(alpha: 0.35)
                                  : context.springSubInk
                                      .withValues(alpha: 0.10),
                              width: 0.8),
                          boxShadow: i == _day
                              ? [
                                  BoxShadow(
                                      color: context.springDeep
                                          .withValues(alpha: 0.35),
                                      blurRadius: 14,
                                      offset: const Offset(0, 7))
                                ]
                              : const [],
                        ),
                        child: Column(
                          children: [
                            Text(_days[i].$1,
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: i == _day
                                        ? Colors.white70
                                        : context.springSubInk)),
                            const SizedBox(height: 3),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 300),
                              style: TextStyle(
                                  fontSize: i == _day ? 19 : 17,
                                  fontWeight: FontWeight.w900,
                                  color: i == _day
                                      ? Colors.white
                                      : context.springInk),
                              child: Text(_days[i].$2),
                            ),
                            const SizedBox(height: 5),
                            // Dot stretches into a bar on the chosen day.
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 380),
                              curve: Curves.easeOutBack,
                              width: i == _day ? 18 : 5,
                              height: 5,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                color: i == _day
                                    ? Colors.white
                                    : context.springPrimary
                                        .withValues(alpha: 0.35),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (var i = 0; i < _slots.length; i++)
              _rise(
                i + 3,
                PressScale(
                  onTap: () => setState(() => _slot = i),
                  child: AnimatedScale(
                    scale: i == _slot ? 1.05 : 1,
                    duration: const Duration(milliseconds: 360),
                    curve: Curves.easeOutBack,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 340),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 15, vertical: 11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: i == _slot
                            ? context.springFlood
                            : LinearGradient(colors: [
                                context.springSurface,
                                context.springSurface,
                              ]),
                        border: Border.all(
                            color: i == _slot
                                ? Colors.white.withValues(alpha: 0.35)
                                : context.springSubInk
                                    .withValues(alpha: 0.10),
                            width: 0.8),
                        boxShadow: i == _slot
                            ? [
                                BoxShadow(
                                    color: context.springDeep
                                        .withValues(alpha: 0.35),
                                    blurRadius: 12,
                                    offset: const Offset(0, 5))
                              ]
                            : const [],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Check pops in on the chosen slot; the slot
                          // keeps its size either way.
                          AnimatedScale(
                            scale: i == _slot ? 1 : 0.4,
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutBack,
                            child: Icon(Icons.check_rounded,
                                size: 16,
                                color: i == _slot
                                    ? Colors.white
                                    : context.springPrimary
                                        .withValues(alpha: 0.30)),
                          ),
                          const SizedBox(width: 5),
                          Text(_slots[i],
                              style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: i == _slot
                                      ? Colors.white
                                      : context.springSubInk)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// 55) PIN PAD
/// An app-lock PIN pad with dots and wrong-PIN shake.
class PinPad extends StatefulWidget {
  const PinPad({super.key, this.onCompleted});

  final ValueChanged<String>? onCompleted;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
  );

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _tap(String key) {
    if (key == '⌫') {
      if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
      return;
    }
    if (_pin.length >= 4) return;
    setState(() => _pin += key);
    if (_pin.length == 4) {
      if (_pin == '1234') {
        HapticFeedback.mediumImpact();
        widget.onCompleted?.call(_pin);
      } else {
        _shake.forward(from: 0);
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 480), () {
          if (mounted) setState(() => _pin = '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final correct = _pin == '1234';
    return Column(
      children: [
        AnimatedBuilder(
          animation: _shake,
          builder: (context, child) => Transform.translate(
            offset: Offset(
                math.sin(_shake.value * math.pi * 5) * 10 * (1 - _shake.value),
                0),
            child: child,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 4; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutBack,
                  width: i < _pin.length ? 19 : 15,
                  height: i < _pin.length ? 19 : 15,
                  margin: const EdgeInsets.symmetric(horizontal: 9),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length
                        ? (correct
                            ? SpringColors.successGreen
                            : SpringColors.shadeColorTwo)
                        : Colors.transparent,
                    border: Border.all(
                      color: i < _pin.length
                          ? Colors.transparent
                          : context.springSubInk.withValues(alpha: 0.35),
                      width: 1.8,
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 8),
        Text(correct ? '✓ Unlocked' : 'Demo PIN: 1234',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: correct
                    ? SpringColors.successGreen
                    : context.springSubInk)),
        const SizedBox(height: 18),
        for (final row in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['👆', '0', '⌫'],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final key in row)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    child: PressScale(
                      onTap: () => _tap(key == '👆' ? '1234' : key),
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(
                              color: SpringColors.primaryColor
                                  .withValues(alpha: 0.16)),
                          boxShadow: [
                            BoxShadow(
                              color: SpringColors.shadeColorTwo
                                  .withValues(alpha: 0.08),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(key,
                              style: const TextStyle(
                                  fontSize: 24, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// 59) CHAT COMPOSER
/// A chat composer with bubbles, typing dots and auto-reply demo.
class ChatComposer extends StatefulWidget {
  const ChatComposer({super.key});

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final TextEditingController _controller = TextEditingController();
  final List<(String, bool)> _messages = [
    ('Your ride has arrived at the gate', false),
    ('Thank you! Emma is on her way down', true),
  ];
  bool _typing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add((text, true));
      _controller.clear();
      _typing = true;
    });
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() {
        _typing = false;
        _messages.add(('Perfect, I will wait here 👍', false));
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (final message in _messages)
            Align(
              alignment:
                  message.$2 ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
                constraints: const BoxConstraints(maxWidth: 260),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(20),
                    topRight: const Radius.circular(20),
                    bottomLeft: Radius.circular(message.$2 ? 20 : 6),
                    bottomRight: Radius.circular(message.$2 ? 6 : 20),
                  ),
                  gradient: message.$2 ? context.springFlood : null,
                  color: message.$2 ? null : context.springSurface,
                ),
                child: Text(message.$1,
                    style: TextStyle(
                        color: message.$2 ? Colors.white : context.springInk,
                        fontWeight: FontWeight.w600,
                        height: 1.35)),
              ),
            ),
          if (_typing)
            const Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(bottom: 9),
                child: TypingDots(),
              ),
            ),
          SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 17),
                  decoration: BoxDecoration(
                    color: context.springSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: TextField(
                    controller: _controller,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Message your driver…',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              PressScale(
                onTap: _send,
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 340),
                  curve: Curves.easeOutBack,
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient:
                        _controller.text.trim().isEmpty ? null : context.springFlood,
                    color: _controller.text.trim().isEmpty
                        ? context.springSubInk.withValues(alpha: 0.16)
                        : null,
                  ),
                  child: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Radio options with a blooming dot and ripple.
class RadioBloom extends StatefulWidget {
  const RadioBloom({super.key});

  @override
  State<RadioBloom> createState() => _RadioBloomState();
}

class _RadioBloomState extends State<RadioBloom> {
  int _index = 1;
  static const _options = ['Cash', 'PayPal', 'Card', 'Wallet'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < _options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PressScale(
              onTap: () => setState(() => _index = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 380),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: i == _index
                      ? context.springPrimary.withValues(alpha: 0.14)
                      : context.springOpaqueCard,
                  border: Border.all(
                    color: i == _index
                        ? context.springPrimary
                        : context.springSubInk.withValues(alpha: 0.22),
                    width: i == _index ? 1.8 : 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30,
                      height: 30,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutBack,
                            width: i == _index ? 30 : 24,
                            height: i == _index ? 30 : 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: i == _index
                                    ? context.springPrimary
                                    : context.springSubInk
                                        .withValues(alpha: 0.35),
                                width: 2.2,
                              ),
                            ),
                          ),
                          AnimatedScale(
                            scale: i == _index ? 1 : 0,
                            duration: Duration(milliseconds: 460),
                            curve: Curves.easeOutBack,
                            child: Container(
                              width: 15,
                              height: 15,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: context.springFlood,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 15),
                    Text(_options[i],
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: i == _index
                                ? FontWeight.w900
                                : FontWeight.w600,
                            color: i == _index
                                ? context.springInk
                                : context.springSubInk)),
                    const Spacer(),
                    AnimatedScale(
                      scale: i == _index ? 1 : 0,
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      child: const Icon(Icons.check_circle_rounded,
                          color: SpringColors.successGreen),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// An equalizer whose bars scale with volume.
class EqualizerVolume extends StatefulWidget {
  const EqualizerVolume({super.key});

  @override
  State<EqualizerVolume> createState() => _EqualizerVolumeState();
}

class _EqualizerVolumeState extends State<EqualizerVolume>
    with SingleTickerProviderStateMixin {
  double _value = 0.62;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 13; i++)
                  Container(
                    width: 9,
                    height: 14 +
                        54 *
                            _value *
                            (0.35 +
                                0.65 *
                                    math
                                        .sin(_c.value * math.pi + i * 0.75)
                                        .abs()),
                    margin: const EdgeInsets.symmetric(horizontal: 3.4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          SpringColors.shadeColorTwo,
                          i.isEven
                              ? SpringColors.primaryColor
                              : SpringColors.accentYellow,
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 18),
          Row(
            children: [
              Icon(Icons.volume_down_rounded,
                  color: context.springSubInk),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: SpringColors.primaryColor,
                    thumbColor: SpringColors.shadeColorTwo,
                  ),
                  child: Slider(
                    value: _value,
                    onChanged: (v) => setState(() => _value = v),
                  ),
                ),
              ),
              Icon(Icons.volume_up_rounded,
                  color: context.springSubInk),
              const SizedBox(width: 10),
              Text('${(_value * 100).round()}',
                  style: const TextStyle(fontWeight: FontWeight.w900)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Stars that lift, tilt and fill with the palette gradient in cascade,
/// with a sparkle burst and an animated caption pill.
class StarCascade extends StatefulWidget {
  const StarCascade({super.key, this.value, this.onChanged, this.color});

  /// Current rating 0..5; null lets it manage its own state.
  final int? value;

  /// Called with the picked rating.
  final ValueChanged<int>? onChanged;

  /// Recolors filled stars; null uses the active palette.
  final Color? color;

  @override
  State<StarCascade> createState() => _StarCascadeState();
}

class _StarCascadeState extends State<StarCascade> {
  int _rating = 4;
  int get _value => widget.value ?? _rating;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final caption = switch (_value) {
      0 => 'Tap to rate', 1 => 'Very poor', 2 => 'Fair',
      3 => 'Good', 4 => 'Great', _ => 'Excellent!',
    };
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 1; i <= 5; i++)
          PressScale(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _rating = i);
              widget.onChanged?.call(i);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: _RatingStep(
                active: i <= _value, index: i - 1, palette: palette,
                icon: i <= _value ? Icons.star_rounded : Icons.star_border_rounded,
                size: 46,
              ),
            ),
          ),
      ]),
      const SizedBox(height: 14),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.45), end: Offset.zero).animate(animation),
            child: ScaleTransition(scale: animation, child: child),
          ),
        ),
        child: Container(
          key: ValueKey<int>(_value),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            gradient: _value == 0 ? null : palette.flood,
            color: _value == 0 ? context.springSurface : null,
            borderRadius: BorderRadius.circular(999),
            boxShadow: _value == 0 ? null : [BoxShadow(color: palette.primary.withValues(alpha: 0.32), blurRadius: 16, offset: const Offset(0, 7))],
          ),
          child: Text(caption, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _value == 0 ? context.springSubInk : Colors.white)),
        ),
      ),
    ]);
  }
}

/// Backwards-compatible alias for [SpringTextField].
typedef AppTextField = SpringTextField;

// ===========================================================================
// Checkbox, quantity and toggle variants (FAROS-style type sets)
// ===========================================================================

/// Visual style for [SpringCheckbox].
enum SpringCheckboxStyle {
  /// Gradient floods up inside the box.
  liquidFill,

  /// Check pops in with an elastic overshoot.
  elasticSnap,

  /// A ripple ring expands on check.
  rippleSelect,

  /// A bright border chases around the box.
  borderChase,

  /// The whole row tints and the label strikes through.
  taskComplete,

  /// Corner dots are pulled in magnetically as the check snaps home.
  magnetic,

  /// The box flips in 3D, revealing a filled back face.
  flip3d,

  /// The square rotates and rounds into a diamond.
  shapeShift,

  /// A droplet merges into a squashing blob box.
  gooey,

  /// A neon stroke traces the border, then draws the check.
  neonTrace,

  /// The filled box slams down like a rubber stamp.
  stamp,

  /// Colourful confetti pieces burst out as the check lands.
  confettiCheck,

  /// The check is drawn as a single pen stroke, segment by segment.
  drawPathCheck,

  /// A star pops behind the box with radiating burst rays.
  starBurstCheck,
}

/// A creative checkbox with fourteen selectable animation styles.
///
/// Real-use API: pass [value], [onChanged] and an optional [label].
class SpringCheckbox extends StatefulWidget {
  const SpringCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.style = SpringCheckboxStyle.liquidFill,
    this.color,
  });

  /// Whether the box is checked.
  final bool value;

  /// Called with the new value when tapped.
  final ValueChanged<bool> onChanged;

  /// Optional label shown beside the box.
  final String? label;

  /// Animation style.
  final SpringCheckboxStyle style;

  /// Recolors the checked state; null uses the active palette.
  final Color? color;

  @override
  State<SpringCheckbox> createState() => _SpringCheckboxState();
}

class _SpringCheckboxState extends State<SpringCheckbox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 640),
    value: widget.value ? 1 : 0,
  );

  @override
  void didUpdateWidget(SpringCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      widget.value ? _anim.forward() : _anim.reverse();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.value;
    final palette = _paletteOf(context, widget.color);
    return PressScale(
      onTap: () => widget.onChanged(!on),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: widget.style == SpringCheckboxStyle.taskComplete && on
              ? palette.primary.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _anim,
              builder: (context, _) {
                final t = _anim.value;
                if (widget.style.index >=
                    SpringCheckboxStyle.magnetic.index) {
                  return _premiumCheckboxBox(
                      context, widget.style, t, palette);
                }
                final e = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
                final pop = Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
                return SizedBox(
                  width: 48,
                  height: 48,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.hardEdge,
                    children: [
                      // Ripple: two contained rings, box never fades.
                      if (widget.style == SpringCheckboxStyle.rippleSelect)
                        for (var i = 0; i < 2; i++)
                          Container(
                            width: 30 + 16 * ((e + i * 0.35) % 1),
                            height: 30 + 16 * ((e + i * 0.35) % 1),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: palette.primary.withValues(
                                    alpha: e == 0 || e == 1
                                        ? 0
                                        : 0.5 *
                                            (1 - ((e + i * 0.35) % 1))),
                                width: 2,
                              ),
                            ),
                          ),
                      Transform.scale(
                        // Elastic squash: wide then tall, never gone.
                        scaleX: widget.style ==
                                SpringCheckboxStyle.elasticSnap
                            ? 1 + 0.22 * math.sin(e * math.pi)
                            : 1,
                        scaleY: widget.style ==
                                SpringCheckboxStyle.elasticSnap
                            ? 1 - 0.16 * math.sin(e * math.pi)
                            : 1,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: context.springOpaqueCard,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Color.lerp(
                                  context.springSubInk
                                      .withValues(alpha: 0.45),
                                  palette.primary,
                                  e)!,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                  color: palette.deep
                                      .withValues(alpha: 0.30 * e),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5)),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Solid gradient fill driven by t (never
                                // gradient<->colour, so no fade-out).
                                if (widget.style !=
                                    SpringCheckboxStyle.liquidFill)
                                  Positioned.fill(
                                    child: Opacity(
                                      opacity: e,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                            gradient: palette.flood),
                                      ),
                                    ),
                                  ),
                                // Liquid fill: rising wave surface.
                                if (widget.style ==
                                    SpringCheckboxStyle.liquidFill)
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: _CheckWavePainter(
                                          e, palette.primary, palette.deep),
                                    ),
                                  ),
                                // Border chase: bright arc sweeps round.
                                if (widget.style ==
                                    SpringCheckboxStyle.borderChase)
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: _BorderChasePainter(
                                          e, palette.accent),
                                    ),
                                  ),
                                Transform.scale(
                                  scale: pop.clamp(0.0, 1.25),
                                  child: Icon(
                                    Icons.check_rounded,
                                    size: 19,
                                    color: Colors.white
                                        .withValues(alpha: t.clamp(0.0, 1.0)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (widget.label != null) ...[
              SizedBox(width: 12),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 320),
                style: TextStyle(
                  fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                  color: on ? context.springInk : context.springSubInk,
                  decoration:
                      widget.style == SpringCheckboxStyle.taskComplete && on
                          ? TextDecoration.lineThrough
                          : null,
                ),
                child: Text(widget.label!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Visual style for [QuantityStepper].
enum QuantityStepperStyle {
  /// Compact pill with minus / value / plus.
  pill,

  /// Value rolls like an odometer between round buttons.
  rolling,

  /// Collapsed button expands into a stepper when tapped.
  expand,

  /// An arc gauge sweeps around the value between round buttons.
  dial,

  /// Drag horizontally across the pill to change the value.
  swipe,

  /// Two split halves with the value in an overlapping centre badge.
  split,

  /// Big value with stacked chevron buttons and an optional unit.
  ticker,

  /// Pill stretches toward the tapped end like mercury, droplet pops off.
  elasticMercury,

  /// Gold coins stack above the pill, one per step.
  coinStack,

  /// Drag the grip across the track to scrub the value.
  stretchDrag,

  /// Value rolls in blurred, then sharpens as it lands.
  blurRoll,

  /// Liquid wave rises inside the pill as the quantity grows.
  liquidFillStepper,

  /// Minus and plus buttons orbit the value disc on a dashed ring.
  orbitStepper,

  /// Press and hold a button: steps repeat faster and faster.
  holdRepeat,

  /// The Add button morphs open into a stepper pill, and back at zero.
  morphAdd,

  /// Digits hop in a staggered wave whenever the value changes.
  waveNumber,

  /// The value sits magnified inside a glass lens between the buttons.
  glassLens,

  /// Swipe vertically through a drum of numbers to pick the quantity.
  scrollPicker,

  /// Tap a pack-size preset chip (1, 3, 6, 12) or step by one.
  quickPresets,

  /// Tap stock dots to fill them; the remainder shows what is left.
  stockSelector,

  /// Switch between pieces and cases; stepping moves by 1 or by 12.
  caseUnit,
}

/// A quantity selector with twenty-one selectable styles.
///
/// Real-use API: [value], [onChanged], [min], [max].
class QuantityStepper extends StatefulWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 99,
    this.style = QuantityStepperStyle.pill,
    this.label = 'Add',
    this.color,
    this.unit,
  });

  /// Current quantity.
  final int value;

  /// Called with the new quantity.
  final ValueChanged<int> onChanged;

  /// Minimum quantity.
  final int min;

  /// Maximum quantity.
  final int max;

  /// Visual style.
  final QuantityStepperStyle style;

  /// Label for the collapsed expand / morph-add button.
  final String label;

  /// Recolors buttons and accents; null uses the active palette.
  final Color? color;

  /// Optional unit shown by [QuantityStepperStyle.ticker], e.g. `kg`.
  final String? unit;

  @override
  State<QuantityStepper> createState() => _QuantityStepperState();
}

class _QuantityStepperState extends State<QuantityStepper> {
  bool _open = false;

  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }

  Widget _roundButton(IconData icon, VoidCallback? onTap) {
    final palette = _paletteOf(context, widget.color);
    return PressScale(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.3 : 1,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: palette.flood,
            boxShadow: [
              BoxShadow(
                color: palette.deep.withValues(alpha: 0.30),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final valueText = widget.style == QuantityStepperStyle.rolling
        ? RollingNumber(
            value: widget.value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: context.springInk,
            ),
          )
        : Text(
            '${widget.value}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: context.springInk,
            ),
          );
    final stepper = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _roundButton(Icons.remove_rounded,
            widget.value > widget.min ? () => _bump(-1) : null),
        SizedBox(width: 52, child: Center(child: valueText)),
        _roundButton(Icons.add_rounded,
            widget.value < widget.max ? () => _bump(1) : null),
      ],
    );
    switch (widget.style) {
      case QuantityStepperStyle.pill:
        return Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: context.springCard,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
                color: _paletteOf(context, widget.color)
                        .primary
                        .withValues(alpha: 0.20)),
          ),
          child: stepper,
        );
      case QuantityStepperStyle.rolling:
        return stepper;
      case QuantityStepperStyle.expand:
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 380),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => ScaleTransition(
            scale: animation,
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: (_open && widget.value > widget.min)
              ? Container(
                  key: const ValueKey<String>('stepper'),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: context.springCard,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: _paletteOf(context, widget.color)
                        .primary
                        .withValues(alpha: 0.20)),
                  ),
                  child: stepper,
                )
              : PressScale(
                  key: const ValueKey<String>('add'),
                  onTap: () {
                    setState(() => _open = true);
                    if (widget.value < widget.min + 1) _bump(1);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 26, vertical: 13),
                    decoration: BoxDecoration(
                      gradient: _paletteOf(context, widget.color).flood,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      widget.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
        );
      case QuantityStepperStyle.dial:
        return _QuantityDial(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onMinus: widget.value > widget.min ? () => _bump(-1) : null,
          onPlus: widget.value < widget.max ? () => _bump(1) : null,
        );
      case QuantityStepperStyle.swipe:
        return _QuantitySwipe(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.split:
        return _QuantitySplit(
          value: widget.value,
          color: widget.color,
          onMinus: widget.value > widget.min ? () => _bump(-1) : null,
          onPlus: widget.value < widget.max ? () => _bump(1) : null,
        );
      case QuantityStepperStyle.ticker:
        return _QuantityTicker(
          value: widget.value,
          unit: widget.unit,
          color: widget.color,
          onMinus: widget.value > widget.min ? () => _bump(-1) : null,
          onPlus: widget.value < widget.max ? () => _bump(1) : null,
        );
      case QuantityStepperStyle.elasticMercury:
        return _QuantityElasticMercury(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.coinStack:
        return _QuantityCoinStack(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.stretchDrag:
        return _QuantityStretchDrag(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.blurRoll:
        return _QuantityBlurRoll(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.liquidFillStepper:
        return _QuantityLiquidFill(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.orbitStepper:
        return _QuantityOrbit(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.holdRepeat:
        return _QuantityHoldRepeat(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.morphAdd:
        return _QuantityMorphAdd(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          label: widget.label,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.waveNumber:
        return _QuantityWaveNumber(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.glassLens:
        return _QuantityGlassLens(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.scrollPicker:
        return _QuantityScrollPicker(
          value: widget.value, min: widget.min, max: widget.max,
          color: widget.color, onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.quickPresets:
        return _QuantityQuickPresets(
          value: widget.value, min: widget.min, max: widget.max,
          color: widget.color, onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.stockSelector:
        return _QuantityStock(
          value: widget.value, min: widget.min, max: widget.max,
          color: widget.color, onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.caseUnit:
        return _QuantityCaseUnit(
          value: widget.value, min: widget.min, max: widget.max,
          color: widget.color, onChanged: widget.onChanged,
        );
    }
  }
}

/// Visual style for [SpringToggle].
enum SpringToggleStyle {
  /// Knob stretches like liquid while travelling.
  liquidMorph,

  /// Knob carries a power icon and the track glows when on.
  powerDial,

  /// Sun/moon icons swap inside the knob.
  dayNight,

  /// A wave of liquid rises to fill the track; droplet knob.
  liquidFill,

  /// Knob flips like a page between close and check.
  pageFlip,

  /// Bell knob hops in an arc across the track.
  bouncyHop,

  /// Dotted matrix track lights up behind the knob.
  dotMatrix,

  /// Gold coin knob rolls across the track.
  coinRoll,

  /// A satellite dot orbits the knob while it travels.
  orbitKnob,

  /// Neon tube track that lights up with a glow when on.
  neonGlow,

  /// Brushed-metal track and knob with a rotating slot.
  skeuMetal,

  /// Face knob that wakes from sleepy to happy.
  emojiFace,

  /// Knob stretches into a long pill mid-flight, then contracts.
  stretchPill,

  /// A check stroke draws itself inside the knob.
  checkMorph,

  /// Aurora gradient ring rotates around the knob.
  auroraRing,

  /// Heart knob with an ECG line drawing across the track.
  heartbeatPulse,

  /// Knob is pulled to the end magnet and snaps with a bounce.
  magnetSnap,

  /// Knob splits into two liquid blobs that merge at the far end.
  liquidBlobSplit,

  /// Sun/moon knob arcs across a sky that changes colour.
  dayArc,

  /// Padlock knob: shackle closes (locked) when on, opens when off.
  lockUnlock,

  /// Volume bars rise one by one behind a speaker knob.
  volumeBars,

  /// Confetti pieces burst around the knob while it travels.
  confettiPop,

  /// Glossy glass eclipse switch: sun in silver day at the left slides
  /// through a centre eclipse to the moon in bronze night at the right.
  eclipse,

  /// Knob spins a half turn so NO reads as ON.
  halfTurn,

  /// Track narrows to hug the knob as it travels.
  squeeze,

  /// Knob unrolls its own track like a scroll.
  rollOut,

  /// A row of knobs: one stops, the next activates.
  passItOn,

  /// Paper-like folds open behind the knob.
  unfold,
}

/// A toggle switch with twenty-eight selectable animation styles.
///
/// Real-use API: [value] and [onChanged].
class SpringToggle extends StatelessWidget {
  const SpringToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.style = SpringToggleStyle.liquidMorph,
    this.color,
  });

  /// Whether the toggle is on.
  final bool value;

  /// Called with the new value when tapped.
  final ValueChanged<bool> onChanged;

  /// Animation style.
  final SpringToggleStyle style;

  /// Recolors the on-state gradient and accents; null uses the
  /// active palette.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final on = value;
    if (style.index >= SpringToggleStyle.liquidFill.index) {
      return springCustomize(
        color: color,
        child: _ReelToggle(value: value, onChanged: onChanged, style: style),
      );
    }
    return springCustomize(
      color: color,
      child: PressScale(
      onTap: () => onChanged(!on),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        width: 68,
        height: 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: context.springSurface,
          border: Border.all(
            color: on
                ? Colors.transparent
                : context.springSubInk.withValues(alpha: 0.25),
          ),
        ),
        child: Stack(children: [
          Positioned.fill(child: AnimatedOpacity(duration: const Duration(milliseconds: 300), opacity: on ? 1 : 0, child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(999), gradient: context.springFlood)))),
          AnimatedAlign(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.all(4),
            width: style == SpringToggleStyle.liquidMorph ? 34 : 30,
            height: 30,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: style == SpringToggleStyle.liquidMorph
                ? null
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) =>
                        RotationTransition(
                      turns: Tween<double>(begin: 0.92, end: 1)
                          .animate(animation),
                      child: child,
                    ),
                    child: Icon(
                      style == SpringToggleStyle.powerDial
                          ? Icons.power_settings_new_rounded
                          : on
                              ? Icons.nightlight_round
                              : Icons.wb_sunny_rounded,
                      key: ValueKey<bool>(on),
                      size: 17,
                      color: on
                          ? SpringColors.deep
                          : SpringColors.accent,
                    ),
                  ),
          ),
          ),
        ]),
      ),
      ),
    );
  }
}

/// Wave fill painter for [SpringToggleStyle.liquidFill].
class _WaveFillPainter extends CustomPainter {
  _WaveFillPainter(this.progress, this.color);

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final paint = Paint()..color = color;
    final level = size.height * (1 - progress);
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 4) {
      final y = level +
          math.sin((x / size.width) * math.pi * 2.2 + progress * 6) *
              3.2 *
              (1 - progress * 0.6);
      path.lineTo(x, y.clamp(0, size.height));
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WaveFillPainter old) =>
      old.progress != progress || old.color != color;
}

/// Extended toggle styles beyond the first three.
class _ReelToggle extends StatelessWidget {
  const _ReelToggle({
    required this.value,
    required this.onChanged,
    required this.style,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final SpringToggleStyle style;

  @override
  Widget build(BuildContext context) {
    final on = value;
    final dark = context.springIsDark;
    const w = 68.0;
    const h = 38.0;
    const thumb = 30.0;

    Widget trackChild;
    Color? trackColor;
    Gradient? trackGradient;
    Border? trackBorder;

    switch (style) {
      case SpringToggleStyle.liquidFill:
        trackColor = context.springSurface;
        trackBorder = Border.all(
            color: context.springSubInk.withValues(alpha: 0.25));
        trackChild = Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: on ? 1 : 0),
                  duration: const Duration(milliseconds: 650),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, _) => CustomPaint(
                    painter: _WaveFillPainter(
                      t,
                      const Color(0xFF22B8F0),
                    ),
                  ),
                ),
              ),
            ),
            AnimatedAlign(
              duration: const Duration(milliseconds: 480),
              curve: Curves.easeOutBack,
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: thumb,
                height: thumb,
                margin: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child: Icon(
                  Icons.water_drop_rounded,
                  size: 17,
                  color: on
                      ? Color(0xFF0891C7)
                      : context.springSubInk.withValues(alpha: 0.6),
                ),
              ),
            ),
          ],
        );
      case SpringToggleStyle.pageFlip:
        trackGradient = on ? context.springFlood : null;
        trackColor = on ? null : context.springSurface;
        trackBorder = Border.all(
            color: on
                ? Colors.transparent
                : context.springSubInk.withValues(alpha: 0.25));
        trackChild = AnimatedAlign(
          duration: const Duration(milliseconds: 480),
          curve: Curves.easeOutCubic,
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: on ? 1 : 0),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.004)
                ..rotateY(t * math.pi),
              child: Container(
                width: thumb,
                height: thumb,
                margin: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..rotateY(t > 0.5 ? math.pi : 0),
                  child: Icon(
                    t > 0.5 ? Icons.check_rounded : Icons.close_rounded,
                    size: 18,
                    color: t > 0.5
                        ? SpringColors.success
                        : context.springSubInk,
                  ),
                ),
              ),
            ),
          ),
        );
      case SpringToggleStyle.bouncyHop:
        // Always a solid gradient (never gradient <-> color): lerping
        // between a gradient and a plain colour fades the track through
        // translucent orange mid-animation and the white knob looks
        // washed out / gone. Gradient-to-gradient stays fully opaque.
        trackGradient = on
            ? const LinearGradient(
                colors: [Color(0xFFFFB020), Color(0xFFFF7A45)])
            : LinearGradient(colors: [
                context.springSurface,
                context.springSurface,
              ]);
        trackColor = null;
        trackBorder = Border.all(
            color: on
                ? Colors.transparent
                : context.springSubInk.withValues(alpha: 0.25));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0),
          duration: const Duration(milliseconds: 620),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) {
            // Keep the hop inside the track: a taller hop lifts the knob
            // above the track where ancestors clip it and it vanishes.
            final hop = math.sin(t * math.pi) * 3;
            final x = 4 + t * (w - thumb - 8);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: x,
                  top: (h - thumb) / 2 - hop,
                  child: Transform.rotate(
                    angle: math.sin(t * math.pi * 2) * 0.35,
                    child: Container(
                      width: thumb,
                      height: thumb,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: dark ? 0.4 : 0.15),
                            blurRadius: 8,
                            offset: Offset(0, 3 + hop * 0.3),
                          ),
                        ],
                      ),
                      child: Icon(
                        on
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_off_rounded,
                        size: 17,
                        color: on
                            ? Color(0xFFFF7A45)
                            : context.springSubInk,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      case SpringToggleStyle.dotMatrix:
        trackColor = dark
            ? Colors.white.withValues(alpha: 0.08)
            : Color(0xFFEFF3FA);
        trackBorder = Border.all(
            color: context.springSubInk.withValues(alpha: 0.20));
        trackChild = Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _DotMatrixPainter(
                  on: on,
                  active: SpringColors.primary,
                  idle: context.springSubInk.withValues(alpha: 0.35),
                ),
              ),
            ),
            AnimatedAlign(
              duration: const Duration(milliseconds: 460),
              curve: Curves.easeOutBack,
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: thumb,
                height: thumb,
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: on ? context.springFlood : null,
                  color: on ? null : Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withValues(alpha: dark ? 0.4 : 0.15),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.grid_view_rounded,
                  size: 15,
                  color: on ? Colors.white : context.springSubInk,
                ),
              ),
            ),
          ],
        );
      case SpringToggleStyle.coinRoll:
        trackGradient = on
            ? LinearGradient(
                colors: [Color(0xFF8A6D1F), Color(0xFFB8912A)])
            : null;
        trackColor = on ? null : context.springSurface;
        trackBorder = Border.all(
            color: on
                ? Colors.transparent
                : context.springSubInk.withValues(alpha: 0.25));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0),
          duration: const Duration(milliseconds: 640),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) {
            final x = 4 + t * (w - thumb - 8);
            return Stack(
              children: [
                Positioned(
                  left: x,
                  top: (h - thumb) / 2,
                  child: Transform.rotate(
                    angle: t * math.pi * 2,
                    child: Container(
                      width: thumb,
                      height: thumb,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFFFE29A),
                            Color(0xFFF5B921),
                            Color(0xFFD99A06),
                          ],
                        ),
                        border: Border.all(
                          color: const Color(0xFFB97E04),
                          width: 1.6,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: SpringColors.accent
                                .withValues(alpha: on ? 0.55 : 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.star_rounded,
                        size: 17,
                        color: Color(0xFF8A5A00),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );

      case SpringToggleStyle.orbitKnob:
        trackColor = dark ? const Color(0xFF101A33) : const Color(0xFFE8EEFC);
        trackBorder = Border.all(color: context.springPrimary.withValues(alpha: 0.35));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
          builder: (context, t, _) {
            final x = 4 + t * (w - thumb - 8);
            final a = t * math.pi * 4;
            return Stack(clipBehavior: Clip.none, children: [
              Positioned(left: 8, right: 8, top: h / 2 - 0.5, child: Container(height: 1, color: context.springPrimary.withValues(alpha: 0.35))),
              Positioned(left: x, top: (h - thumb) / 2, child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle, gradient: context.springFlood, border: Border.all(color: Colors.white.withValues(alpha: 0.55)), boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.45), blurRadius: 12, offset: const Offset(0, 4))]), child: const Icon(Icons.public_rounded, size: 17, color: Colors.white))),
              for (var i = 1; i <= 3; i++) Positioned(left: x + thumb / 2 + math.cos(a - i * 0.55) * 19 - 2.5, top: h / 2 + math.sin(a - i * 0.55) * 13 - 2.5, child: Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: context.springAccent.withValues(alpha: 0.55 - i * 0.15)))),
              Positioned(left: x + thumb / 2 + math.cos(a) * 19 - 4, top: h / 2 + math.sin(a) * 13 - 4, child: Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: context.springAccent, boxShadow: [BoxShadow(color: context.springAccent.withValues(alpha: 0.8), blurRadius: 8)]))),
            ]);
          },
        );
      case SpringToggleStyle.neonGlow:
        trackColor = const Color(0xFF070B16);
        trackBorder = Border.all(color: (on ? context.springPrimary : context.springSubInk).withValues(alpha: on ? 0.95 : 0.35), width: 1.6);
        trackChild = Stack(children: [
          if (on) Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(999), boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.65), blurRadius: 18, spreadRadius: 1)]))),
          Positioned(left: 10, right: 10, top: h / 2 - 1, child: AnimatedContainer(duration: const Duration(milliseconds: 420), height: 2, decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), color: (on ? context.springPrimary : context.springSubInk).withValues(alpha: on ? 0.85 : 0.25), boxShadow: on ? [BoxShadow(color: context.springPrimary.withValues(alpha: 0.9), blurRadius: 8)] : null))),
          AnimatedAlign(duration: const Duration(milliseconds: 520), curve: Curves.easeOutBack, alignment: on ? Alignment.centerRight : Alignment.centerLeft, child: Container(width: thumb, height: thumb, margin: const EdgeInsets.all(4), decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF0B1220), border: Border.all(color: on ? context.springAccent : context.springSubInk, width: 2), boxShadow: on ? [BoxShadow(color: context.springAccent.withValues(alpha: 0.8), blurRadius: 12)] : null), child: Icon(Icons.bolt_rounded, size: 16, color: on ? context.springAccent : context.springSubInk))),
        ]);
      case SpringToggleStyle.skeuMetal:
        trackGradient = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: on ? [const Color(0xFF9AA7B8), const Color(0xFF5B6B82), const Color(0xFF8B99AD)] : [const Color(0xFFD7DEE8), const Color(0xFF9AA7B8), const Color(0xFFC4CEDC)]);
        trackBorder = Border.all(color: const Color(0xFF46536A).withValues(alpha: 0.6));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 640), curve: Curves.easeInOutCubicEmphasized,
          builder: (context, t, _) => Stack(children: [
            for (final dx in [7.0, w - 11.0]) Positioned(left: dx, top: h / 2 - 2, child: Container(width: 4, height: 4, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF46536A)))),
            Positioned(left: 4 + t * (w - thumb - 8), top: (h - thumb) / 2, child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF4F7FB), Color(0xFFB9C5D6), Color(0xFF7E8DA3)]), border: Border.all(color: const Color(0xFF46536A)), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 5, offset: Offset(0, 2))]), child: Transform.rotate(angle: t * math.pi / 2, child: Center(child: Container(width: 16, height: 3, decoration: BoxDecoration(color: const Color(0xFF46536A), borderRadius: BorderRadius.circular(99))))))),
          ]),
        );
      case SpringToggleStyle.emojiFace:
        trackGradient = on ? const LinearGradient(colors: [Color(0xFFFFC53D), Color(0xFFFF8A3D)]) : null;
        trackColor = on ? null : context.springSurface;
        trackBorder = Border.all(color: on ? Colors.transparent : context.springSubInk.withValues(alpha: 0.25));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 600), curve: Curves.easeOutBack,
          builder: (context, t, _) { final tc = t.clamp(0.0, 1.0); final squash = math.sin(tc * math.pi) * 0.10; return Stack(children: [Positioned(left: 4 + tc * (w - thumb - 8), top: (h - thumb) / 2, child: Transform.scale(scaleX: 1 + squash, scaleY: 1 - squash, child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF3C2), Color(0xFFFFD766)]), border: Border.all(color: const Color(0xFFF5B921).withValues(alpha: 0.7)), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 7, offset: Offset(0, 3))]), child: CustomPaint(painter: _FacePainter(tc)))))]); },
        );
      case SpringToggleStyle.stretchPill:
        trackColor = context.springSurface;
        trackBorder = Border.all(color: context.springSubInk.withValues(alpha: 0.25));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 620), curve: Curves.easeInOutCubic,
          builder: (context, t, _) {
            final stretch = math.sin(t * math.pi) * 20;
            final kw = thumb + stretch;
            final x = (4 + t * (w - thumb - 8) - stretch / 2).clamp(3.0, w - kw - 3);
            final kh = thumb - math.sin(t * math.pi) * 5; return Stack(children: [Positioned(left: x, top: (h - kh) / 2, child: Container(width: kw, height: kh, decoration: BoxDecoration(borderRadius: BorderRadius.circular(999), gradient: context.springFlood, border: Border.all(color: Colors.white.withValues(alpha: 0.45)), boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.40), blurRadius: 12, offset: const Offset(0, 4))])))]);
          },
        );
      case SpringToggleStyle.checkMorph:
        trackColor = context.springSurface;
        trackBorder = Border.all(color: context.springSubInk.withValues(alpha: 0.25));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic,
          builder: (context, t, _) => Stack(children: [
            Positioned(left: 4, top: 4, bottom: 4, width: (w - 8) * t, child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(999), gradient: LinearGradient(colors: [SpringColors.success.withValues(alpha: 0.18), SpringColors.success.withValues(alpha: 0.42)])))),
            Positioned(left: 4 + t * (w - thumb - 8), top: (h - thumb) / 2, child: Container(width: thumb, height: thumb, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white, boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))]), child: CustomPaint(painter: _CheckMorphPainter(t)))),
          ]),
        );
      case SpringToggleStyle.auroraRing:
        trackColor = dark ? const Color(0xFF0B1026) : const Color(0xFFEFF2FF);
        trackBorder = Border.all(color: context.springPrimary.withValues(alpha: 0.3));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 750), curve: Curves.easeInOutCubic,
          builder: (context, t, _) => Stack(clipBehavior: Clip.none, children: [
            Positioned(left: 4 + t * (w - thumb - 8), top: (h - thumb) / 2, child: Transform.rotate(angle: t * math.pi * 2, child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const SweepGradient(colors: [Color(0xFF22D3EE), Color(0xFF818CF8), Color(0xFFF472B6), Color(0xFF34D399), Color(0xFF22D3EE)]), boxShadow: [BoxShadow(color: const Color(0xFF818CF8).withValues(alpha: 0.55), blurRadius: 14, offset: const Offset(0, 3))])))),
            Positioned(left: 4 + t * (w - thumb - 8) + 5, top: (h - thumb) / 2 + 5, child: Container(width: thumb - 10, height: thumb - 10, decoration: BoxDecoration(shape: BoxShape.circle, color: dark ? const Color(0xFF0B1026) : Colors.white))),
          ]),
        );
      case SpringToggleStyle.heartbeatPulse:
        trackColor = dark ? const Color(0xFF1A0E16) : const Color(0xFFFFF1F5);
        trackBorder = Border.all(color: const Color(0xFFF43F5E).withValues(alpha: on ? 0.7 : 0.3));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 800), curve: Curves.easeInOutCubic,
          builder: (context, t, _) => Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _EcgPainter(t))),
            Positioned(left: 4 + t * (w - thumb - 8), top: (h - thumb) / 2, child: Transform.scale(scale: 1 + math.sin(t * math.pi * 3) * 0.08, child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: const Color(0xFFF43F5E).withValues(alpha: on ? 0.55 : 0.2)), boxShadow: [BoxShadow(color: const Color(0xFFF43F5E).withValues(alpha: on ? 0.45 : 0.15), blurRadius: 12, offset: const Offset(0, 3))]), child: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 17, color: const Color(0xFFF43F5E))))),
          ]),
        );

      case SpringToggleStyle.magnetSnap:
        // Real magnet physics: slow pull, fast acceleration into the pole,
        // impact squash, damped bounce, expanding glow ring on arrival.
        trackColor = dark ? const Color(0xFF0D1526) : const Color(0xFFEFF3FC);
        trackBorder = Border.all(color: context.springPrimary.withValues(alpha: 0.35));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 950), curve: Curves.linear,
          builder: (context, t, _) {
            // t runs 0 (off) -> 1 (on) and back 1 -> 0 when switched
            // off. p is the travel progress in the current direction
            // (0 -> 1 both ways); feeding t itself into the physics and
            // then inverting for off sent the knob back to the on side,
            // so switching off turned it back on.
            final p = on ? t : 1 - t;
            // travel 0..0.62 accelerating, then bounce-settle 0.62..1
            double pos;
            if (p < 0.62) {
              final u = p / 0.62;
              pos = math.pow(u, 2.6).toDouble(); // magnetic acceleration
            } else {
              final u = (p - 0.62) / 0.38;
              pos = 1 - math.sin(u * math.pi * 2.2) * 0.055 * (1 - u);
            }
            final dir = on ? 1.0 : -1.0;
            final shown = on ? pos : 1 - pos;
            final x = (4 + shown * (w - thumb - 8)).clamp(3.0, w - thumb - 3);
            final impact = p < 0.62 ? 0.0 : math.max(0.0, 1 - (p - 0.62) / 0.18);
            final squashX = 1 - impact * 0.22;
            final squashY = 1 + impact * 0.16;
            final poleX = on ? w - 10.0 : 10.0;
            final ringU = p < 0.62 ? 0.0 : ((p - 0.62) / 0.38).clamp(0.0, 1.0);
            final approach = p < 0.62 ? math.pow(p / 0.62, 2).toDouble() : 1.0;
            return Stack(clipBehavior: Clip.none, children: [
              // magnetic field arcs bending toward the active pole
              Positioned.fill(child: CustomPaint(painter: _MagnetFieldPainter(on ? 1 : 0, approach, context.springPrimary))),
              for (final end in [0, 1])
                Positioned(left: end == 0 ? 6 : w - 12, top: h / 2 - 4, child: Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Colors.white, (on == (end == 1) ? context.springPrimary : context.springSubInk)]), boxShadow: on == (end == 1) ? [BoxShadow(color: context.springPrimary.withValues(alpha: 0.35 + approach * 0.55), blurRadius: 6 + approach * 10, spreadRadius: approach * 2)] : null))),
              if (ringU > 0)
                Positioned(left: poleX - 6 - ringU * 16, top: h / 2 - 6 - ringU * 16, child: Container(width: 12 + ringU * 32, height: 12 + ringU * 32, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: context.springAccent.withValues(alpha: (1 - ringU) * 0.85), width: 2)))),
              Positioned(left: x, top: (h - thumb) / 2, child: Transform(alignment: dir > 0 ? Alignment.centerRight : Alignment.centerLeft, transform: Matrix4.diagonal3Values(squashX, squashY, 1), child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white.withValues(alpha: 0.95), context.springPrimary, context.springDeep]), border: Border.all(color: Colors.white.withValues(alpha: 0.65)), boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.55), blurRadius: 14, offset: const Offset(0, 4))]), child: const Icon(Icons.attractions_rounded, size: 16, color: Colors.white)))),
            ]);
          },
        );
      case SpringToggleStyle.liquidBlobSplit:
        // Metaball liquid: bridge stretches and thins, snaps, merged blob wobbles.
        trackColor = context.springSurface;
        trackBorder = Border.all(color: context.springSubInk.withValues(alpha: 0.22));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 1050), curve: Curves.linear,
          // t already runs 0 (off, blob left) -> 1 (on, blob right)
          // and back 1 -> 0 when switched off, so the painter takes t
          // directly. Inverting it for off replayed the on animation
          // and sent the blob back to the on side.
          builder: (context, t, _) => Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: CustomPaint(painter: _BlobSplitPainter(t, context.springPrimary, context.springDeep))),
          ]),
        );
      case SpringToggleStyle.dayArc:
        // Painted sky: stars twinkle out, clouds drift in, sun rises on an
        // arc with rotating rays; moon crescent sets opposite.
        trackBorder = Border.all(color: Colors.white.withValues(alpha: 0.20));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 1100), curve: Curves.linear,
          builder: (context, t, _) => Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(999), child: CustomPaint(painter: _DayArcPainter(t)))),
          ]),
        );
      case SpringToggleStyle.lockUnlock:
        // ON (right) = locked: shackle rotates shut on its hinge with a
        // small body shake as it clicks; OFF (left) = unlocked, shackle open.
        trackGradient = null;
        trackColor = on ? const Color(0xFF22A35B) : context.springSurface;
        trackBorder = Border.all(color: on ? Colors.transparent : context.springSubInk.withValues(alpha: 0.25));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 950), curve: Curves.linear,
          builder: (context, t, _) {
            final travel = Curves.easeInOutCubic.transform(t);
            final shake = (t > 0.55 && t < 0.9) ? math.sin((t - 0.55) / 0.35 * math.pi * 5) * 1.6 * (1 - (t - 0.55) / 0.35) : 0.0;
            return Stack(clipBehavior: Clip.none, children: [
              Positioned(left: 4 + travel * (w - thumb - 8) + shake, top: (h - thumb) / 2, child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFE2E8F0)]), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3))]), child: CustomPaint(painter: _LockPainter(t)))),
            ]);
          },
        );
      case SpringToggleStyle.volumeBars:
        // Live equalizer: bars bounce with staggered phase, speaker waves expand.
        trackColor = dark ? const Color(0xFF0A1626) : const Color(0xFFEFF4FC);
        trackBorder = Border.all(color: context.springPrimary.withValues(alpha: 0.35));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 1100), curve: Curves.linear,
          builder: (context, t, _) => Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: CustomPaint(painter: _VolumePainter(t, context.springPrimary, context.springAccent))),
          ]),
        );
      case SpringToggleStyle.confettiPop:
        // Ballistic confetti: launch velocity, gravity, flutter, rotation, fade.
        // Track is always a solid gradient (gradient-to-gradient lerp), so
        // it never fades or disappears mid-animation like the other styles.
        trackGradient = on
            ? context.springFlood
            : LinearGradient(colors: [context.springSurface, context.springSurface]);
        trackColor = null;
        trackBorder = Border.all(color: on ? Colors.transparent : context.springSubInk.withValues(alpha: 0.25));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 1150), curve: Curves.linear,
          builder: (context, t, _) {
            // t already runs 0 (off) -> 1 (on) and back 1 -> 0 when
            // switched off, so the knob position is t itself. Inverting
            // it again for the off direction sent the knob back to the
            // on side, so the toggle turned itself back on.
            final travel = Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
            final shown = travel.clamp(0.0, 1.0);
            // Confetti burst progress runs 0 -> 1 in both directions.
            final burst = on ? t : 1 - t;
            return Stack(clipBehavior: Clip.hardEdge, children: [
              Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(999), child: CustomPaint(painter: _ConfettiPainter(burst, on)))),
              Positioned(left: 4 + shown * (w - thumb - 8), top: (h - thumb) / 2, child: Transform.scale(scale: 1 + math.sin(t * math.pi) * 0.10, child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFFFE9F3)]), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3))]), child: Icon(Icons.celebration_rounded, size: 16, color: context.springPrimary)))),
            ]);
          },
        );
      case SpringToggleStyle.eclipse:
        // Reference-reel eclipse: glass pill, sun left in silver day,
        // centre eclipse circle, moon right in bronze night.
        trackBorder = Border.all(color: Colors.white.withValues(alpha: 0.22));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 1150), curve: Curves.linear,
          builder: (context, t, _) => Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(999), child: CustomPaint(painter: _EclipsePainter(t)))),
          ]),
        );

      case SpringToggleStyle.halfTurn:
        trackColor = on ? const Color(0xFF22A35B) : context.springSurface;
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0),
          duration: const Duration(milliseconds: 620),
          curve: Curves.easeInOutCubic,
          builder: (context, t, _) => Stack(children: [
            Positioned(
              left: 4 + t * (w - thumb - 8),
              top: (h - thumb) / 2,
              child: Transform.rotate(
                angle: t * math.pi,
                child: Container(
                  width: thumb,
                  height: thumb,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: Colors.white),
                  child: Center(
                    child: Text(
                      'NO',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: on
                            ? const Color(0xFF22A35B)
                            : context.springSubInk,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        );
      case SpringToggleStyle.squeeze:
        trackGradient = on ? context.springFlood : null;
        trackColor = on ? null : context.springSurface;
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0),
          duration: const Duration(milliseconds: 560),
          curve: Curves.easeInOutCubic,
          builder: (context, t, _) {
            final hug = math.sin(t * math.pi);
            return Center(
              child: Container(
                width: w - hug * 18,
                height: h - hug * 10,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: Colors.white.withValues(alpha: 0.18),
                ),
                child: Stack(children: [
                  Positioned(
                    left: 4 + t * (w - hug * 18 - thumb - 8),
                    top: ((h - hug * 10) - thumb) / 2,
                    child: Container(
                      width: thumb,
                      height: thumb,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle, color: Colors.white),
                    ),
                  ),
                ]),
              ),
            );
          },
        );
      case SpringToggleStyle.rollOut:
        trackColor = context.springSurface;
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0),
          duration: const Duration(milliseconds: 680),
          curve: Curves.easeInOutCubic,
          builder: (context, t, _) => Stack(children: [
            Positioned(
              left: 4,
              top: 5,
              child: Container(
                width: 8 + t * (w - 16),
                height: h - 10,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: context.springFlood,
                ),
              ),
            ),
            Positioned(
              left: 4 + t * (w - thumb - 8),
              top: (h - thumb) / 2,
              child: Transform.rotate(
                angle: t * math.pi * 2,
                child: Container(
                  width: thumb,
                  height: thumb,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(
                        color: context.springPrimary, width: 2.5),
                  ),
                  child: Icon(Icons.arrow_forward_rounded,
                      size: 16, color: context.springPrimary),
                ),
              ),
            ),
          ]),
        );
      case SpringToggleStyle.passItOn:
        trackColor = context.springSurface;
        trackBorder = Border.all(
            color: context.springSubInk.withValues(alpha: 0.22));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0),
          duration: const Duration(milliseconds: 760),
          curve: Curves.easeInOutCubic,
          builder: (context, t, _) {
            // Three knobs, every one fully inside the 68px track at all
            // times: 22px knobs at left 5 / 23 / 41 (right edge 63),
            // and the active pop is capped so even scaled it stays in.
            const knob = 22.0;
            final pos = t * 2; // 0 -> 1 -> 2, light passes knob to knob
            return Stack(children: [
              // Faint rail the light travels along.
              Positioned(
                left: 16,
                right: 16,
                top: h / 2 - 1,
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: context.springPrimary.withValues(alpha: 0.25),
                  ),
                ),
              ),
              for (var i = 0; i < 3; i++)
                Builder(builder: (context) {
                  final prox = (1 - (pos - i).abs()).clamp(0.0, 1.0);
                  final lit = prox > 0.5;
                  return Positioned(
                    left: 5 + i * 18.0,
                    top: (h - knob) / 2,
                    child: Transform.scale(
                      // Max 1.12: rightmost knob centre 52 + 12.3 = 64.3,
                      // still inside the track; leftmost mirrors it.
                      scale: 0.84 + 0.28 * prox,
                      child: Container(
                        width: knob,
                        height: knob,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: lit ? context.springFlood : null,
                          color: lit
                              ? null
                              : Colors.white.withValues(alpha: 0.55),
                          border: Border.all(
                            color: Colors.white
                                .withValues(alpha: lit ? 0.65 : 0.35),
                            width: 1,
                          ),
                        ),
                        child: lit
                            ? const Icon(Icons.check_rounded,
                                size: 13, color: Colors.white)
                            : null,
                      ),
                    ),
                  );
                }),
            ]);
          },
        );
      case SpringToggleStyle.unfold:
        trackColor = context.springSurface;
        trackBorder = Border.all(
            color: context.springSubInk.withValues(alpha: 0.22));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0),
          duration: const Duration(milliseconds: 760),
          curve: Curves.easeInOutCubic,
          builder: (context, t, _) => ClipRRect(
            // Everything (folds + knob) is clipped to the pill, so
            // nothing can spill past the track edges.
            borderRadius: BorderRadius.circular(999),
            child: Stack(children: [
              // Four clean paper panels that unfold flat behind the
              // knob, hinged on their left crease, alternating shade
              // like a folded sheet. Panels tile exactly inside the
              // track: left 6..62, top 6, height h-12.
              for (var i = 0; i < 4; i++)
                Builder(builder: (context) {
                  final open = _segLocal(t, i * 0.16, 0.52 + i * 0.16);
                  const panelW = 14.0;
                  return Positioned(
                    left: 6 + i * panelW,
                    top: 6,
                    child: Transform(
                      alignment: Alignment.centerLeft,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0035)
                        ..rotateY((1 - open) * -1.25),
                      child: Container(
                        width: panelW,
                        height: h - 12,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(i == 0 ? 10 : 2),
                            bottomLeft: Radius.circular(i == 0 ? 10 : 2),
                            topRight: Radius.circular(i == 3 ? 10 : 2),
                            bottomRight: Radius.circular(i == 3 ? 10 : 2),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              context.springPrimary.withValues(
                                  alpha: (i.isEven ? 0.30 : 0.55) +
                                      0.25 * open),
                              context.springPrimary.withValues(
                                  alpha: (i.isEven ? 0.55 : 0.30) +
                                      0.25 * open),
                            ],
                          ),
                          border: Border(
                            left: BorderSide(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              // Knob travels 4 -> 34, right edge 64: fully inside.
              Positioned(
                left: 4 + t * (w - thumb - 8),
                top: (h - thumb) / 2,
                child: Container(
                  width: thumb,
                  height: thumb,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(
                      color: context.springPrimary.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    on ? Icons.check_rounded : Icons.close_rounded,
                    size: 17,
                    color: context.springPrimary,
                  ),
                ),
              ),
            ]),
          ),
        );
      default:
        trackChild = const SizedBox.shrink();
    }

    return PressScale(
      onTap: () => onChanged(!on),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        width: w,
        height: h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: trackGradient,
          color: trackColor,
          border: trackBorder,
        ),
        child: trackChild,
      ),
    );
  }
}


double _segLocal(double t, double a, double b) =>
    Curves.easeOutCubic.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

/// Eclipse painter, matching the reference reel: a glossy glass pill over
/// a flowing metallic field. Sun sits illuminated at the left in light
/// silver day; the knob slides right through a centre eclipse circle to
/// the moon, illuminated at the right in dark bronze/black night. Glossy
/// reflections and a light flare ride the glass throughout.
class _EclipsePainter extends CustomPainter {
  _EclipsePainter(this.t);
  final double t; // 0 = sun/day (left), 1 = moon/night (right)

  @override
  void paint(Canvas canvas, Size size) {
    final e = Curves.easeInOutCubic.transform(t.clamp(0.0, 1.0));
    final rect = Offset.zero & size;
    final pill = RRect.fromRectAndRadius(rect, const Radius.circular(999));
    canvas.save();
    canvas.clipRRect(pill);
    // Flowing metallic field: silver day -> dark bronze/black night.
    final base = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(const Color(0xFFF8FAFC), const Color(0xFF17100B), e)!,
          Color.lerp(const Color(0xFFC7D2DE), const Color(0xFF3A2415), e)!,
          Color.lerp(const Color(0xFFEFF4F8), const Color(0xFF0B0705), e)!,
        ],
        stops: const [0, 0.55, 1],
      ).createShader(rect);
    canvas.drawRect(rect, base);
    // Liquid-metal ribbons drifting with the slide.
    for (var i = 0; i < 3; i++) {
      final drift = (e - 0.5) * 26 * (i.isEven ? 1 : -1);
      final y = size.height * (0.22 + i * 0.28);
      final path = Path()
        ..moveTo(-10, y + 7)
        ..cubicTo(size.width * 0.3 + drift, y - 11, size.width * 0.65 - drift, y + 13, size.width + 10, y - 6)
        ..lineTo(size.width + 10, y + 5)
        ..cubicTo(size.width * 0.65 - drift, y + 20, size.width * 0.3 + drift, y - 2, -10, y + 15)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = Color.lerp(Colors.white, const Color(0xFFB07A3F), e)!.withValues(alpha: 0.16 - i * 0.035),
      );
    }
    // Stars only in night.
    if (e > 0.35) {
      final star = Paint()..color = Colors.white.withValues(alpha: (e - 0.35) * 1.1);
      for (final o in const [Offset(14, 9), Offset(30, 27), Offset(46, 8), Offset(58, 29)]) {
        canvas.drawCircle(o, 1.0, star);
      }
    }
    final cy = size.height / 2;
    final leftX = 19.0;
    final rightX = size.width - 19;
    // End glyphs: sun left, moon right; the reached side illuminates.
    _sunGlyph(canvas, Offset(leftX, cy), 6.5, (1 - e).clamp(0.15, 1.0));
    _moonGlyph(canvas, Offset(rightX, cy), 6.5, e.clamp(0.15, 1.0));
    final cx = leftX + e * (rightX - leftX);
    const r = 13.5;
    final totality = (1 - (e - 0.5).abs() * 2).clamp(0.0, 1.0);
    // Corona flare at the centre eclipse.
    if (totality > 0.03) {
      final glow = Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFE9A8).withValues(alpha: totality * 0.85),
          const Color(0xFFFFE9A8).withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r * 2.1));
      canvas.drawCircle(Offset(cx, cy), r * 2.1, glow);
      for (var i = 0; i < 16; i++) {
        final a = i * math.pi / 8 + e * 1.2;
        final len = 4 + totality * 8 * (i.isEven ? 1.0 : 0.55);
        canvas.drawLine(
          Offset(cx + math.cos(a) * (r + 1), cy + math.sin(a) * (r + 1)),
          Offset(cx + math.cos(a) * (r + len), cy + math.sin(a) * (r + len)),
          Paint()
            ..color = const Color(0xFFFFD766).withValues(alpha: totality * 0.95)
            ..strokeWidth = 1.7
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    // Glass knob: sun disc morphing through eclipse to moon disc.
    final knobRect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    canvas.drawCircle(
      Offset(cx, cy + 2),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    final disc = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.45, -0.5),
        colors: [
          Color.lerp(const Color(0xFFFFF7D6), const Color(0xFFF1F5F9), e)!,
          Color.lerp(const Color(0xFFF5B921), const Color(0xFFB9C6D6), e)!,
          Color.lerp(const Color(0xFFF59E0B), const Color(0xFF64748B), e)!,
        ],
      ).createShader(knobRect);
    canvas.drawCircle(Offset(cx, cy), r, disc);
    // Eclipse shadow disc crossing the knob, full cover at centre.
    final shadowDx = (0.5 - e) * r * 2.4;
    if (shadowDx.abs() < r * 2) {
      canvas.save();
      canvas.clipPath(Path()..addOval(knobRect));
      canvas.drawCircle(
        Offset(cx + shadowDx, cy),
        r * 0.98,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.45),
            colors: const [Color(0xFF3A2A1C), Color(0xFF0B0705)],
          ).createShader(Rect.fromCircle(center: Offset(cx + shadowDx, cy), radius: r)),
      );
      canvas.restore();
      if (totality > 0.03) {
        canvas.drawCircle(
          Offset(cx, cy),
          r + 1.6,
          Paint()
            ..color = const Color(0xFFFFE9A8).withValues(alpha: totality * 0.8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }
    }
    // Moon craters fade in on the night side.
    if (e > 0.6) {
      final crater = Paint()..color = Colors.black.withValues(alpha: (e - 0.6) * 0.45);
      canvas.drawCircle(Offset(cx - 4, cy - 3), 2.7, crater);
      canvas.drawCircle(Offset(cx + 3.5, cy + 4), 2.0, crater);
      canvas.drawCircle(Offset(cx + 5, cy - 4.5), 1.4, crater);
    }
    // Glass: top specular streak, bottom reflection, knob highlight.
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white.withValues(alpha: 0.5), Colors.white.withValues(alpha: 0.04), Colors.white.withValues(alpha: 0.0)],
        stops: const [0, 0.45, 0.7],
      ).createShader(rect);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.62), sheen);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width * (0.32 + e * 0.36), 7), width: size.width * 0.62, height: 9),
      Paint()..color = Colors.white.withValues(alpha: 0.38)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx - 4.5, cy - 6), width: 11, height: 6),
      Paint()..color = Colors.white.withValues(alpha: 0.75)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 7, size.width, 7),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: 0.22)],
        ).createShader(Rect.fromLTWH(0, size.height - 7, size.width, 7)),
    );
    // Light flare sparkle riding the knob rim.
    final fx = cx + r * 0.72;
    final fy = cy - r * 0.72;
    final flare = Paint()
      ..color = Colors.white.withValues(alpha: 0.55 + totality * 0.45)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final fl = 3.5 + totality * 4;
    canvas.drawLine(Offset(fx - fl, fy), Offset(fx + fl, fy), flare);
    canvas.drawLine(Offset(fx, fy - fl), Offset(fx, fy + fl), flare);
    canvas.restore();
    // Glass rim: bright top edge, soft lower edge.
    canvas.drawRRect(
      pill.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.85), Colors.white.withValues(alpha: 0.18)],
        ).createShader(rect),
    );
  }

  void _sunGlyph(Canvas canvas, Offset c, double r, double alpha) {
    final paint = Paint()
      ..color = const Color(0xFFF5B921).withValues(alpha: alpha)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, r * 0.55, Paint()..color = const Color(0xFFFFD766).withValues(alpha: alpha));
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(
        Offset(c.dx + math.cos(a) * r * 0.75, c.dy + math.sin(a) * r * 0.75),
        Offset(c.dx + math.cos(a) * r * 1.15, c.dy + math.sin(a) * r * 1.15),
        paint,
      );
    }
  }

  void _moonGlyph(Canvas canvas, Offset c, double r, double alpha) {
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFE2E8F0).withValues(alpha: alpha));
    canvas.drawCircle(
      Offset(c.dx + r * 0.55, c.dy - r * 0.3),
      r * 0.85,
      Paint()..color = const Color(0xFF17100B).withValues(alpha: alpha),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EclipsePainter old) => old.t != t;
}

/// Dotted track painter for [SpringToggleStyle.dotMatrix].
class _DotMatrixPainter extends CustomPainter {
  _DotMatrixPainter({
    required this.on,
    required this.active,
    required this.idle,
  });

  final bool on;
  final Color active;
  final Color idle;

  @override
  void paint(Canvas canvas, Size size) {
    const cols = 9;
    const rows = 3;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final x = 10 + c * (size.width - 20) / (cols - 1);
        final y = 9 + r * (size.height - 18) / (rows - 1);
        final lit = on ? c < cols - 2 : c > 1;
        final paint = Paint()
          ..color = lit && on ? active : idle.withValues(alpha: lit ? 0.5 : 0.25);
        canvas.drawCircle(Offset(x, y), lit && on ? 2.4 : 1.9, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotMatrixPainter old) =>
      old.on != on || old.active != active || old.idle != idle;
}


/// Sleepy-to-happy face for [SpringToggleStyle.emojiFace].
class _FacePainter extends CustomPainter {
  _FacePainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = const Color(0xFF7A4A00)..strokeWidth = 1.8..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;
    final eyeY = size.height * 0.42;
    for (final dx in [0.36, 0.64]) {
      if (t < 0.5) {
        canvas.drawLine(Offset(size.width * dx - 2.5, eyeY), Offset(size.width * dx + 2.5, eyeY), ink);
      } else {
        canvas.drawCircle(Offset(size.width * dx, eyeY), 1.8, Paint()..color = const Color(0xFF7A4A00));
      }
    }
    final cheek = Paint()..color = const Color(0xFFFF8A3D).withValues(alpha: 0.35 * t);
    canvas.drawCircle(Offset(size.width * 0.24, size.height * 0.58), 3.2, cheek);
    canvas.drawCircle(Offset(size.width * 0.76, size.height * 0.58), 3.2, cheek);
    final smile = Rect.fromCenter(center: Offset(size.width / 2, size.height * (0.58 - t * 0.08)), width: 13, height: 9);
    canvas.drawArc(smile, t * 0.15 + 0.15, math.pi - 0.3, false, ink);
  }
  @override
  bool shouldRepaint(_FacePainter old) => old.t != t;
}

/// Drawing check / close morph for [SpringToggleStyle.checkMorph].
class _CheckMorphPainter extends CustomPainter {
  _CheckMorphPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..strokeWidth = 2.6..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round..style = PaintingStyle.stroke;
    if (t < 0.45) {
      paint.color = const Color(0xFF94A3B8);
      final a = 1 - t / 0.45;
      canvas.drawLine(Offset(size.width * 0.36, size.height * 0.36), Offset(size.width * (0.36 + 0.28 * a), size.height * (0.36 + 0.28 * a)), paint);
      canvas.drawLine(Offset(size.width * 0.64, size.height * 0.36), Offset(size.width * (0.64 - 0.28 * a), size.height * (0.36 + 0.28 * a)), paint);
    } else {
      paint.color = SpringColors.success;
      final p = (t - 0.45) / 0.55;
      final path = Path()..moveTo(size.width * 0.30, size.height * 0.55)..lineTo(size.width * 0.45, size.height * 0.70)..lineTo(size.width * 0.72, size.height * 0.34);
      for (final m in path.computeMetrics()) {
        canvas.drawPath(m.extractPath(0, m.length * p), paint);
      }
    }
  }
  @override
  bool shouldRepaint(_CheckMorphPainter old) => old.t != t;
}

/// ECG line for [SpringToggleStyle.heartbeatPulse].
class _EcgPainter extends CustomPainter {
  _EcgPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final pts = [0.05, 0.28, 0.38, 0.46, 0.54, 0.62, 0.95];
    final ys = [0.5, 0.5, 0.32, 0.72, 0.22, 0.5, 0.5];
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final o = Offset(size.width * pts[i], size.height * ys[i]);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    final paint = Paint()..color = const Color(0xFFF43F5E).withValues(alpha: 0.75)..strokeWidth = 1.8..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round..style = PaintingStyle.stroke;
    final glow = Paint()..color = const Color(0xFFF43F5E).withValues(alpha: 0.35)..strokeWidth = 4.5..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round..style = PaintingStyle.stroke;
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * t), glow);
      canvas.drawPath(m.extractPath(0, m.length * t), paint);
    }
  }
  @override
  bool shouldRepaint(_EcgPainter old) => old.t != t;
}


/// Padlock: t=1 locked (shackle shut), t=0 unlocked (shackle open on
/// its left hinge, keyhole glows).
class _LockPainter extends CustomPainter {
  _LockPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    // Open amount is the inverse of t: fully open when off (t=0),
    // fully shut when on/locked (t=1).
    final open = Curves.easeOutBack.transform((((1 - t) - 0.35) / 0.5).clamp(0.0, 1.0));
    final ink = Color.lerp(const Color(0xFF64748B), SpringColors.success, t)!;
    // shackle rotated around left hinge
    canvas.save();
    final hinge = Offset(size.width * 0.36, size.height * 0.50);
    canvas.translate(hinge.dx, hinge.dy);
    canvas.rotate(-open * 0.62);
    canvas.translate(-hinge.dx, -hinge.dy);
    final shackle = Path()
      ..moveTo(size.width * 0.36, size.height * 0.52)
      ..lineTo(size.width * 0.36, size.height * 0.36)
      ..arcToPoint(Offset(size.width * 0.64, size.height * 0.36),
          radius: Radius.circular(size.width * 0.15))
      ..lineTo(size.width * 0.64, size.height * 0.52);
    canvas.drawPath(shackle, Paint()
      ..color = ink
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke);
    // shackle highlight
    canvas.drawPath(shackle, Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke);
    canvas.restore();
    // body with gradient + gloss
    final bodyRect = Rect.fromLTWH(size.width * 0.26, size.height * 0.46,
        size.width * 0.48, size.height * 0.38);
    final body = RRect.fromRectAndRadius(bodyRect, const Radius.circular(4.5));
    canvas.drawRRect(body, Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color.lerp(const Color(0xFFCBD5E1), const Color(0xFF4ADE80), t)!,
                 Color.lerp(const Color(0xFF7C8DA6), const Color(0xFF15803D), t)!],
      ).createShader(bodyRect));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bodyRect.left + 2, bodyRect.top + 1.5, bodyRect.width - 4, 5), const Radius.circular(3)),
      Paint()..color = Colors.white.withValues(alpha: 0.45));
    // keyhole: circle + slot, glows when unlocked
    final glow = Paint()..color = Colors.white.withValues(alpha: open * 0.25);
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.62), 3.4, glow);
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.62), 2.3,
        Paint()..color = const Color(0xFF1E293B));
    final slot = Path()
      ..moveTo(size.width * 0.5 - 1.3, size.height * 0.64)
      ..lineTo(size.width * 0.5 + 1.3, size.height * 0.64)
      ..lineTo(size.width * 0.5 + 2.0, size.height * 0.76)
      ..lineTo(size.width * 0.5 - 2.0, size.height * 0.76)
      ..close();
    canvas.drawPath(slot, Paint()..color = const Color(0xFF1E293B));
  }
  @override
  bool shouldRepaint(_LockPainter old) => old.t != t;
}

/// Magnetic field arcs bending into the active pole.
class _MagnetFieldPainter extends CustomPainter {
  _MagnetFieldPainter(this.side, this.strength, this.color);
  final int side; final double strength; final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final pole = Offset(side == 1 ? size.width - 10 : 10, size.height / 2);
    for (var i = 0; i < 3; i++) {
      final spread = 7.0 + i * 6;
      final reach = 14.0 + i * 9;
      final dir = side == 1 ? -1.0 : 1.0;
      for (final sgn in [-1.0, 1.0]) {
        final path = Path()
          ..moveTo(pole.dx + dir * reach, pole.dy + sgn * spread)
          ..quadraticBezierTo(pole.dx + dir * reach * 0.35,
              pole.dy + sgn * (spread + 4), pole.dx, pole.dy);
        canvas.drawPath(path, Paint()
          ..color = color.withValues(alpha: 0.10 + strength * 0.30)
          ..strokeWidth = 1.1
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round);
      }
    }
  }
  @override
  bool shouldRepaint(_MagnetFieldPainter old) =>
      old.side != side || old.strength != strength || old.color != color;
}

/// Metaball blob split: thinning bridge, snap, wobble merge, droplets.
class _BlobSplitPainter extends CustomPainter {
  _BlobSplitPainter(this.t, this.primary, this.deep);
  final double t; final Color primary; final Color deep;
  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final leftC = Offset(19, cy);
    final rightC = Offset(size.width - 19, cy);
    // sizes: left shrinks, right grows, with wobble near merge (t>0.8)
    final wobble = t > 0.8 ? math.sin((t - 0.8) / 0.2 * math.pi * 3) * 0.10 * (1 - (t - 0.8) / 0.2) : 0.0;
    final lr = 15 * (1 - Curves.easeInCubic.transform(t.clamp(0.0, 1.0)) * 0.92);
    final rr = 15 * (0.08 + Curves.easeOutBack.transform(t.clamp(0.0, 1.0)) * 0.92) * (1 + wobble);
    final paint = Paint()
      ..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [primary, deep]).createShader(Offset.zero & size);
    final shadow = Paint()..color = primary.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    // bridge: thinning waist, disappears after snap point t=0.72
    if (t > 0.04 && t < 0.78) {
      final waist = (1 - t / 0.78) * 7.5 + 0.6;
      final bridge = Path()
        ..moveTo(leftC.dx, cy - lr * 0.82)
        ..quadraticBezierTo(size.width / 2, cy - waist, rightC.dx, cy - rr * 0.82)
        ..lineTo(rightC.dx, cy + rr * 0.82)
        ..quadraticBezierTo(size.width / 2, cy + waist, leftC.dx, cy + lr * 0.82)
        ..close();
      canvas.drawPath(bridge.shift(const Offset(0, 3)), shadow);
      canvas.drawPath(bridge, paint);
    }
    // satellite droplets flung at snap
    if (t > 0.62 && t < 0.95) {
      final u = (t - 0.62) / 0.33;
      for (var i = 0; i < 4; i++) {
        final a = -0.9 + i * 0.6;
        final d = u * 16;
        canvas.drawCircle(
          Offset(size.width / 2 + math.cos(a) * d, cy + math.sin(a) * d - u * u * 6),
          2.2 * (1 - u) + 0.6,
          Paint()..color = primary.withValues(alpha: (1 - u) * 0.85));
      }
    }
    for (final (c, r) in [(leftC, lr), (rightC, rr)]) {
      if (r < 0.8) continue;
      canvas.drawCircle(c + const Offset(0, 3), r, shadow);
      // squash vertically while stretching
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(1 + math.sin(t * math.pi) * 0.12, 1 - math.sin(t * math.pi) * 0.10 + wobble);
      canvas.drawCircle(Offset.zero, r, paint);
      canvas.drawCircle(Offset(-r * 0.35, -r * 0.4), r * 0.28,
          Paint()..color = Colors.white.withValues(alpha: 0.55));
      canvas.restore();
    }
  }
  @override
  bool shouldRepaint(_BlobSplitPainter old) => old.t != t || old.primary != primary;
}

/// Painted sky for dayArc: gradient, stars, clouds, sun rays, moon crescent.
class _DayArcPainter extends CustomPainter {
  _DayArcPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final e = Curves.easeInOutCubic.transform(t.clamp(0.0, 1.0));
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()
      ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [
        Color.lerp(const Color(0xFF0B1230), const Color(0xFF4FA8E8), e)!,
        Color.lerp(const Color(0xFF232E5E), const Color(0xFFA8DCF7), e)!,
        Color.lerp(const Color(0xFF3A3566), const Color(0xFFFFD98A), e)!,
      ]).createShader(rect));
    // stars twinkle out
    const stars = [(0.14,0.28),(0.30,0.62),(0.46,0.22),(0.60,0.55),(0.74,0.30),(0.86,0.60),(0.52,0.78),(0.22,0.82)];
    for (var i = 0; i < stars.length; i++) {
      final tw = 0.55 + 0.45 * math.sin(t * 22 + i * 1.7);
      canvas.drawCircle(Offset(size.width * stars[i].$1, size.height * stars[i].$2),
          1.3, Paint()..color = Colors.white.withValues(alpha: (1 - e) * tw));
    }
    // clouds drift in with parallax
    void cloud(double fx, double fy, double s, double drift) {
      final c = Offset(size.width * fx + drift * e * 14, size.height * fy);
      final p = Paint()..color = Colors.white.withValues(alpha: e * 0.92);
      canvas.drawOval(Rect.fromCenter(center: c, width: 20 * s, height: 8 * s), p);
      canvas.drawOval(Rect.fromCenter(center: c + Offset(-5 * s, 1.5 * s), width: 12 * s, height: 6.5 * s), p);
      canvas.drawOval(Rect.fromCenter(center: c + Offset(5.5 * s, 1 * s), width: 13 * s, height: 7 * s), p);
    }
    cloud(0.24, 0.30, 0.85, 1);
    cloud(0.72, 0.72, 0.65, -1);
    // moon crescent sets on the left as sun rises right
    final moonC = Offset(19 - e * 4, size.height / 2 + e * 13);
    final moonPaint = Paint()..color = const Color(0xFFF1F5FF).withValues(alpha: 1 - e);
    canvas.drawCircle(moonC, 10.5, moonPaint);
    canvas.drawCircle(moonC + const Offset(4.5, -2.5), 9,
        Paint()..color = Color.lerp(const Color(0xFF131C3A), const Color(0xFF7EC8F7), e)!.withValues(alpha: 1 - e * 0.4));
    // sun travelling the arc with rotating rays + glow
    final sunX = 19 + e * (size.width - 38);
    final sunY = size.height / 2 - math.sin(e * math.pi) * 10;
    final sunC = Offset(sunX, sunY);
    canvas.drawCircle(sunC, 17, Paint()
      ..color = const Color(0xFFFFB020).withValues(alpha: 0.28 * e)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    final rayPaint = Paint()
      ..color = const Color(0xFFFFC53D).withValues(alpha: e * 0.95)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + t * 2.4;
      canvas.drawLine(
        sunC + Offset(math.cos(a) * 12.5, math.sin(a) * 12.5),
        sunC + Offset(math.cos(a) * 16, math.sin(a) * 16), rayPaint);
    }
    // Sun shrinks/fades out when off so the moon is the off-side knob;
    // t animates 1 -> 0 on toggle-off, so this reverses cleanly.
    final sunR = 11 * e;
    canvas.drawCircle(sunC + const Offset(0, 2.5), sunR,
        Paint()..color = Colors.black.withValues(alpha: 0.18 * e)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawCircle(sunC, sunR, Paint()
      ..shader = const RadialGradient(colors: [Color(0xFFFFF3C2), Color(0xFFFFB020)])
          .createShader(Rect.fromCircle(center: sunC, radius: 11)));
    // horizon glow at sunrise midpoint
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width / 2, size.height), width: size.width * 0.9, height: 16),
      Paint()..color = const Color(0xFFFF9A3D).withValues(alpha: math.sin(e * math.pi) * 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
  }
  @override
  bool shouldRepaint(_DayArcPainter old) => old.t != t;
}

/// Equalizer bars + expanding speaker waves.
class _VolumePainter extends CustomPainter {
  _VolumePainter(this.t, this.primary, this.accent);
  final double t; final Color primary; final Color accent;
  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final e = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    // equalizer bars, staggered bounce while turning on
    for (var i = 0; i < 7; i++) {
      final rise = ((e * 1.5) - i * 0.09).clamp(0.0, 1.0);
      final bounce = math.sin(t * 16 + i * 1.15) * 2.6 * math.sin(t * math.pi);
      final base = 4.0 + (i + 1) * 2.4;
      final bh = 3 + rise * base + bounce * rise;
      final x = 9.0 + i * 7.2;
      final barRect = Rect.fromLTWH(x, cy - bh / 2, 4.2, bh);
      canvas.drawRRect(
        RRect.fromRectAndRadius(barRect, const Radius.circular(99)),
        Paint()..shader = LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter,
            colors: [primary.withValues(alpha: 0.35 + rise * 0.65), accent.withValues(alpha: 0.35 + rise * 0.65)])
            .createShader(barRect));
      if (rise > 0.7) {
        canvas.drawCircle(Offset(x + 2.1, cy - bh / 2 - 2.5), 1.4,
            Paint()..color = accent.withValues(alpha: (rise - 0.7) / 0.3 * 0.9));
      }
    }
    // speaker knob
    final knobX = 4 + e * (size.width - 38);
    final knobC = Offset(knobX + 15, cy);
    canvas.drawCircle(knobC + const Offset(0, 3), 15,
        Paint()..color = primary.withValues(alpha: 0.4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawCircle(knobC, 15, Paint()
      ..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [primary, Color.lerp(primary, Colors.black, 0.25)!])
          .createShader(Rect.fromCircle(center: knobC, radius: 15)));
    canvas.drawCircle(knobC + const Offset(-5, -6), 4,
        Paint()..color = Colors.white.withValues(alpha: 0.5));
    // speaker glyph
    final glyph = Paint()..color = Colors.white;
    final sp = Path()
      ..moveTo(knobC.dx - 7, cy - 2.5)
      ..lineTo(knobC.dx - 3.5, cy - 2.5)
      ..lineTo(knobC.dx + 1, cy - 6)
      ..lineTo(knobC.dx + 1, cy + 6)
      ..lineTo(knobC.dx - 3.5, cy + 2.5)
      ..lineTo(knobC.dx - 7, cy + 2.5)
      ..close();
    canvas.drawPath(sp, glyph);
    // expanding sound waves when on
    for (var i = 0; i < 3; i++) {
      final u = ((t * 1.6 - i * 0.22) % 1.0).clamp(0.0, 1.0);
      if (t <= 0.05) break;
      canvas.drawArc(
        Rect.fromCircle(center: knobC + const Offset(2, 0), radius: 6 + u * 9),
        -0.85, 1.7, false,
        Paint()..color = Colors.white.withValues(alpha: e * (1 - u) * 0.9)
          ..strokeWidth = 1.9..strokeCap = StrokeCap.round..style = PaintingStyle.stroke);
    }
    if (e < 0.4) {
      canvas.drawLine(knobC + const Offset(-6, 6), knobC + const Offset(7, -6),
          Paint()..color = Colors.white.withValues(alpha: 1 - e / 0.4)..strokeWidth = 2..strokeCap = StrokeCap.round);
    }
  }
  @override
  bool shouldRepaint(_VolumePainter old) => old.t != t || old.primary != primary;
}

/// Ballistic confetti with gravity, flutter and fade.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.on);
  final double t; final bool on;
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0.02 || t >= 0.99) return;
    // Keep every piece inside the pill track.
    canvas.clipRRect(RRect.fromRectAndRadius(
        Offset.zero & size, const Radius.circular(999)));
    final origin = Offset(on ? size.width - 19 : 19, size.height / 2);
    const colors = [Color(0xFFF43F5E), Color(0xFFF5B921), Color(0xFF22D3EE),
      Color(0xFF34D399), Color(0xFF818CF8), Color(0xFFF472B6)];
    for (var i = 0; i < 26; i++) {
      // deterministic pseudo-random launch parameters
      final seed = math.sin(i * 127.1) * 43758.5453;
      final rnd = seed - seed.floorToDouble();
      final seed2 = math.sin(i * 311.7) * 12543.123;
      final rnd2 = seed2 - seed2.floorToDouble();
      final angle = -math.pi * (0.08 + rnd * 0.84); // upward fan
      final speed = 34 + rnd2 * 42;
      final delay = rnd * 0.10;
      final u = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (u <= 0) continue;
      final x = origin.dx + math.cos(angle) * speed * u + math.sin(u * 9 + i) * 2.5 * u;
      final y = origin.dy + math.sin(angle) * speed * u + 58 * u * u; // gravity
      final fade = u < 0.65 ? 1.0 : 1 - (u - 0.65) / 0.35;
      final flutter = math.cos(u * 14 + i * 1.3).abs();
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(u * (4 + rnd * 7) + i);
      canvas.scale(0.35 + flutter * 0.65, 1);
      final paint = Paint()..color = colors[i % colors.length].withValues(alpha: fade);
      if (i % 3 == 0) {
        canvas.drawCircle(Offset.zero, 2.1, paint);
      } else if (i % 3 == 1) {
        canvas.drawRRect(RRect.fromRectAndRadius(
            const Rect.fromLTWH(-2, -3.2, 4, 6.4), const Radius.circular(1)), paint);
      } else {
        final tri = Path()..moveTo(0, -3.4)..lineTo(3, 2.6)..lineTo(-3, 2.6)..close();
        canvas.drawPath(tri, paint);
      }
      canvas.restore();
    }
  }
  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t || old.on != on;
}


// ===========================================================================
// Premium input variants: checkbox styles, radio, quantity, slider,
// rating and text inputs. Every widget here is controlled
// (value + onChanged), accepts a `color:` override (null follows the
// active [SpringPalette]) and reads ink/surface colours from the
// brightness-aware theme extensions, so both themes work.
// ===========================================================================

/// Resolves the palette for a widget: derived from [color] when given,
/// otherwise the ambient [SpringPaletteScope] palette.
SpringPalette _paletteOf(BuildContext context, Color? color) =>
    color == null ? context.springPalette : SpringPalette.fromColor(color);

/// Shared card decoration for the premium inputs, in both themes.
BoxDecoration _inputCard(BuildContext context, SpringPalette palette,
    {double radius = 20}) {
  return BoxDecoration(
    color: context.springCard,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: palette.primary.withValues(alpha: 0.18)),
  );
}

/// Renders the six premium [SpringCheckboxStyle]s added after
/// [SpringCheckboxStyle.taskComplete]. [t] runs 0 (unchecked) to
/// 1 (checked) and reverses when unchecked.

/// Rising wave fill for [SpringCheckboxStyle.liquidFill].
class _CheckWavePainter extends CustomPainter {
  _CheckWavePainter(this.t, this.primary, this.deep);
  final double t;
  final Color primary;
  final Color deep;
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final level = size.height * (1 - t);
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 2) {
      final y = level +
          math.sin(x / size.width * math.pi * 2 + t * 7) *
              2.4 *
              math.sin(t * math.pi);
      path.lineTo(x, y.clamp(0.0, size.height));
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [primary, deep],
          ).createShader(Offset.zero & size));
  }

  @override
  bool shouldRepaint(_CheckWavePainter old) =>
      old.t != t || old.primary != primary || old.deep != deep;
}

/// Bright arc chasing the border for [SpringCheckboxStyle.borderChase].
class _BorderChasePainter extends CustomPainter {
  _BorderChasePainter(this.t, this.color);
  final double t;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final rect = Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(9)));
    for (final metric in path.computeMetrics()) {
      final start = metric.length * t;
      final seg = metric.length * 0.32;
      final end = math.min(start + seg, metric.length);
      canvas.drawPath(
          metric.extractPath(start, end),
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round);
      if (start + seg > metric.length) {
        canvas.drawPath(
            metric.extractPath(0, start + seg - metric.length),
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round);
      }
    }
  }

  @override
  bool shouldRepaint(_BorderChasePainter old) =>
      old.t != t || old.color != color;
}

Widget _premiumCheckboxBox(BuildContext context, SpringCheckboxStyle style,
    double t, SpringPalette palette) {
  final e = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
  final back = Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
  final primary = palette.primary;
  Widget check({double scale = 1, double opacity = 1}) => Transform.scale(
        scale: scale,
        child: Icon(Icons.check_rounded,
            size: 18, color: Colors.white.withValues(alpha: opacity.clamp(0.0, 1.0))),
      );
  Widget filledBox({double size = 28, double radius = 9}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: palette.flood,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
              color: Colors.white.withValues(alpha: 0.35), width: 1),
          boxShadow: [
            BoxShadow(
                color: palette.deep.withValues(alpha: 0.35 * e),
                blurRadius: 12,
                offset: const Offset(0, 5)),
          ],
        ),
        child: Center(child: check(scale: back, opacity: t)),
      );
  Widget outlineBox({double size = 28, double radius = 9}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: context.springOpaqueCard,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
              color: context.springSubInk.withValues(alpha: 0.45), width: 2),
        ),
      );

  switch (style) {
    case SpringCheckboxStyle.magnetic:
      // Corner dots are pulled toward the box; the check snaps in
      // from the left as if attracted by a magnet.
      final dist = 19 - 6 * e;
      return SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.hardEdge,
          children: [
            for (var i = 0; i < 4; i++)
              Transform.translate(
                offset: Offset(
                  math.cos(math.pi / 4 + i * math.pi / 2) * dist,
                  math.sin(math.pi / 4 + i * math.pi / 2) * dist,
                ),
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (i.isEven ? primary : palette.accent)
                        .withValues(alpha: 0.25 + 0.75 * e),
                  ),
                ),
              ),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Color.lerp(context.springOpaqueCard, primary, e),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                    color: Color.lerp(
                        context.springSubInk.withValues(alpha: 0.45),
                        primary,
                        e)!,
                    width: 2),
              ),
              child: Center(
                child: Transform.translate(
                  offset: Offset(-16 * (1 - back), 0),
                  child: check(opacity: t),
                ),
              ),
            ),
          ],
        ),
      );
    case SpringCheckboxStyle.flip3d:
      // A coin-flip around the vertical axis: outline face out,
      // filled face in (counter-mirrored so the check reads true).
      final filled = e >= 0.5;
      return SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: Transform.scale(
            scale: 1 + 0.14 * math.sin(e * math.pi),
            child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0014)
          ..rotateY(e * math.pi),
              child: filled
                  ? Transform.scale(scaleX: -1, child: filledBox())
                  : outlineBox(),
            ),
          ),
        ),
      );
    case SpringCheckboxStyle.shapeShift:
      // Square rounds off and rotates into a diamond; the check
      // counter-rotates so it stays upright.
      return SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: Transform.rotate(
            angle: e * math.pi / 4,
        child: Container(
          width: 27,
          height: 27,
          decoration: BoxDecoration(
            color: Color.lerp(context.springOpaqueCard, primary, e),
            borderRadius: BorderRadius.circular(8 + 6 * e),
            border: Border.all(
                color: Color.lerp(
                    context.springSubInk.withValues(alpha: 0.45),
                    palette.deep,
                    e)!,
                width: 2),
          ),
          child: Center(
              child: Transform.rotate(
                angle: -e * math.pi / 4,
                child: check(scale: back, opacity: t),
              ),
            ),
          ),
          ),
        ),
      );
    case SpringCheckboxStyle.gooey:
      // A droplet falls in and merges while the blob squashes.
      final squash = math.sin(e * math.pi);
      return SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: Offset(0, -17 * (1 - e)),
              child: Opacity(
                opacity: (squash * 1.4).clamp(0.0, 1.0),
                child: Container(
                  width: 11,
                  height: 13,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(11),
                      topRight: Radius.circular(11),
                      bottomLeft: Radius.circular(11),
                      bottomRight: Radius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: 28 + 9 * squash,
              height: 28 - 6 * squash,
              decoration: BoxDecoration(
                color: Color.lerp(context.springOpaqueCard, primary, e),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(9 + 7 * squash),
                  topRight: Radius.circular(9 + 3 * squash),
                  bottomLeft: Radius.circular(9 + 3 * squash),
                  bottomRight: Radius.circular(9 + 7 * squash),
                ),
                border: Border.all(
                    color: Color.lerp(
                        context.springSubInk.withValues(alpha: 0.45),
                        palette.deep,
                        e)!,
                    width: 2),
              ),
              child: Center(child: check(scale: back, opacity: t)),
            ),
          ],
        ),
      );
    case SpringCheckboxStyle.neonTrace:
      // Dark glass box; a glowing stroke traces the border, then
      // draws the check.
      return SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: context.springOpaqueCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: primary.withValues(alpha: 0.45 + 0.55 * e),
              width: 2),
          boxShadow: [
            BoxShadow(
                color: primary.withValues(alpha: 0.55 * e),
                blurRadius: 16,
                spreadRadius: 1),
          ],
        ),
        child: CustomPaint(
          painter: _NeonTracePainter(t, primary, palette.accent),
        ),
          ),
        ),
      );
    case SpringCheckboxStyle.stamp:
      // Slams down oversized and rotated, settling with a bounce,
      // inside a dashed-feel accent ring.
      final scale = 1 + 0.45 * (1 - e) - 0.07 * math.sin(e * math.pi);
      return SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.hardEdge,
          children: [
            Opacity(
              opacity: e,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: palette.accent.withValues(alpha: 0.8),
                      width: 1.6),
                ),
              ),
            ),
            Transform.rotate(
              angle: -0.24 * (1 - e),
              child: Transform.scale(
                scale: scale,
                child: e < 0.04 ? outlineBox() : filledBox(),
              ),
            ),
          ],
        ),
      );

    case SpringCheckboxStyle.confettiCheck:
      final burst = math.sin(e * math.pi);
      return SizedBox(width:48,height:48,child:Stack(alignment:Alignment.center,clipBehavior:Clip.hardEdge,children:[
        for(var i=0;i<12;i++)
          Transform.translate(offset:Offset(math.cos(i*math.pi/6)*(14+13*burst),math.sin(i*math.pi/6)*(14+13*burst)-6*burst),child:Transform.rotate(angle:i+e*2,child:Opacity(opacity:burst,child:Container(width:i.isEven?6:4,height:3,decoration:BoxDecoration(color:[primary,palette.accent,Colors.pinkAccent,Colors.amber][i%4],borderRadius:BorderRadius.circular(2)))))),
        e<0.04?outlineBox():filledBox(),
      ]));
    case SpringCheckboxStyle.drawPathCheck:
      return SizedBox(width:48,height:48,child:Center(child:Container(width:32,height:32,decoration:BoxDecoration(color:context.springOpaqueCard,borderRadius:BorderRadius.circular(10),border:Border.all(color:Color.lerp(context.springSubInk.withValues(alpha:.45),primary,e)!,width:2)),child:CustomPaint(painter:_DrawPathCheckPainter(t,primary)))));
    case SpringCheckboxStyle.starBurstCheck:
      final burst=math.sin(e*math.pi);
      return SizedBox(width:48,height:48,child:Stack(alignment:Alignment.center,clipBehavior:Clip.hardEdge,children:[
        Transform.scale(scale:.4+.75*burst,child:Opacity(opacity:burst,child:Icon(Icons.star_rounded,size:46,color:palette.accent.withValues(alpha:.85)))),
        for(var i=0;i<8;i++) Transform.translate(offset:Offset(math.cos(i*math.pi/4)*(16+8*burst),math.sin(i*math.pi/4)*(16+8*burst)),child:Opacity(opacity:burst,child:Container(width:3,height:3,decoration:BoxDecoration(shape:BoxShape.circle,color:primary)))),
        e<0.04?outlineBox():filledBox(),
      ]));
    default:
      return outlineBox();
  }
}


/// Draws a check as one pen stroke for [SpringCheckboxStyle.drawPathCheck].
class _DrawPathCheckPainter extends CustomPainter {
  _DrawPathCheckPainter(this.t,this.color);
  final double t; final Color color;
  @override void paint(Canvas canvas, Size size){
    final p=Path()..moveTo(size.width*.24,size.height*.54)..lineTo(size.width*.43,size.height*.72)..lineTo(size.width*.78,size.height*.30);
    canvas.drawPath(p,Paint()..color=color.withValues(alpha:.18)..style=PaintingStyle.stroke..strokeWidth=3.4..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round);
    final metric=p.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0,metric.length*t.clamp(0.0,1.0)),Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=3.4..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round);
  }
  @override bool shouldRepaint(_DrawPathCheckPainter old)=>old.t!=t||old.color!=color;
}

/// Traces a rounded-rect border then a check, for
/// [SpringCheckboxStyle.neonTrace].
class _NeonTracePainter extends CustomPainter {
  _NeonTracePainter(this.t, this.primary, this.accent);

  final double t;
  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2.5, 2.5, size.width - 5, size.height - 5);
    final border = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)));
    // Always-visible base border so the box reads in dark mode even
    // before the neon trace runs.
    canvas.drawPath(
      border,
      Paint()
        ..color = primary.withValues(alpha: 0.45)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
    for (final metric in border.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * t.clamp(0.0, 1.0)),
        Paint()
          ..color = primary
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
    final check = Path()
      ..moveTo(size.width * 0.30, size.height * 0.53)
      ..lineTo(size.width * 0.45, size.height * 0.68)
      ..lineTo(size.width * 0.72, size.height * 0.34);
    // Faint check outline while unchecked, so the control is never
    // an invisible dark square.
    canvas.drawPath(
      check,
      Paint()
        ..color = accent.withValues(alpha: 0.35)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    final checkT = ((t - 0.5) / 0.5).clamp(0.0, 1.0);
    if (checkT <= 0) return;
    for (final metric in check.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * checkT),
        Paint()
          ..color = accent
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_NeonTracePainter old) =>
      old.t != t || old.primary != primary || old.accent != accent;
}

// ---------------------------------------------------------------------------
// Quantity variants (dial / swipe / split / ticker)
// ---------------------------------------------------------------------------

/// Round +/- button shared by the premium quantity styles.
Widget _qtyRoundButton(BuildContext context, SpringPalette palette,
    IconData icon, VoidCallback? onTap) {
  return PressScale(
    onTap: onTap,
    child: Opacity(
      opacity: onTap == null ? 0.3 : 1,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: palette.flood,
          boxShadow: [
            BoxShadow(
                color: palette.deep.withValues(alpha: 0.30),
                blurRadius: 12,
                offset: const Offset(0, 5)),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    ),
  );
}

/// [QuantityStepperStyle.dial]: arc gauge around the value.
class _QuantityDial extends StatelessWidget {
  const _QuantityDial({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onMinus,
    required this.onPlus,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    final rawFraction =
        max == min ? 0.0 : ((value - min) / (max - min)).clamp(0.0, 1.0);
    // Square-root scale keeps the ring lively even with a large max (99):
    // early steps sweep visibly instead of barely moving.
    final fraction = math.sqrt(rawFraction);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _qtyRoundButton(context, palette, Icons.remove_rounded, onMinus),
        const SizedBox(width: 10),
        Container(
          width: 78,
          height: 78,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.springOpaqueCard,
            border: Border.all(
                color: palette.primary.withValues(alpha: 0.22)),
            boxShadow: [
              BoxShadow(
                color: palette.deep.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: fraction),
            duration: const Duration(milliseconds: 460),
            curve: Curves.easeOutCubic,
            builder: (context, f, _) => CustomPaint(
              painter: _DialArcPainter(
                  f, palette.primary, palette.accent, context.springSurface),
              child: Center(
                child: RollingNumber(
                  value: value,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: context.springInk),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        _qtyRoundButton(context, palette, Icons.add_rounded, onPlus),
      ],
    );
  }
}

/// Arc gauge painter for [QuantityStepperStyle.dial]: tick ring, glowing
/// gradient arc and a bright cap dot at the arc tip.
class _DialArcPainter extends CustomPainter {
  _DialArcPainter(this.fraction, this.primary, this.accent, this.track);

  final double fraction;
  final Color primary;
  final Color accent;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 7;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const start = math.pi * 0.75;
    const sweep = math.pi * 1.5;

    // Tick ring: 25 fine ticks around the gauge, lit up to the fraction.
    for (var i = 0; i <= 24; i++) {
      final angle = start + sweep * i / 24;
      final lit = i / 24 <= fraction;
      final inner = center +
          Offset(math.cos(angle), math.sin(angle)) * (radius - 9);
      final outer = center +
          Offset(math.cos(angle), math.sin(angle)) * (radius - 4);
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = lit
              ? Color.lerp(primary, accent, i / 24)!.withValues(alpha: 0.9)
              : track.withValues(alpha: 0.55)
          ..strokeWidth = i % 6 == 0 ? 2.2 : 1.4
          ..strokeCap = StrokeCap.round,
      );
    }

    // Track arc.
    canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = track.withValues(alpha: 0.65)
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke);

    if (fraction > 0) {
      final shader = SweepGradient(
        startAngle: start,
        endAngle: start + sweep,
        colors: [primary, accent],
      ).createShader(rect);
      // Soft glow under the arc.
      canvas.drawArc(
          rect,
          start,
          sweep * fraction,
          false,
          Paint()
            ..shader = shader
            ..strokeWidth = 11
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      // Crisp gradient arc.
      canvas.drawArc(
          rect,
          start,
          sweep * fraction,
          false,
          Paint()
            ..shader = shader
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke);
      // Bright cap dot at the tip.
      final tipAngle = start + sweep * fraction;
      final tip = center +
          Offset(math.cos(tipAngle), math.sin(tipAngle)) * radius;
      canvas.drawCircle(tip, 6.5, Paint()..color = accent);
      canvas.drawCircle(tip, 3, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_DialArcPainter old) =>
      old.fraction != fraction ||
      old.primary != primary ||
      old.accent != accent ||
      old.track != track;
}

/// [QuantityStepperStyle.swipe]: drag across the pill to step.
class _QuantitySwipe extends StatefulWidget {
  const _QuantitySwipe({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantitySwipe> createState() => _QuantitySwipeState();
}

class _QuantitySwipeState extends State<_QuantitySwipe> {
  double _accumulated = 0;
  double _lean = 0;

  void _onDrag(double dx) {
    _accumulated += dx;
    setState(() => _lean = (dx * 0.6).clamp(-7.0, 7.0));
    while (_accumulated >= 26) {
      _accumulated -= 26;
      if (widget.value < widget.max) {
        HapticFeedback.selectionClick();
        widget.onChanged(widget.value + 1);
      }
    }
    while (_accumulated <= -26) {
      _accumulated += 26;
      if (widget.value > widget.min) {
        HapticFeedback.selectionClick();
        widget.onChanged(widget.value - 1);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final fraction = widget.max == widget.min
        ? 0.0
        : ((widget.value - widget.min) / (widget.max - widget.min))
            .clamp(0.0, 1.0);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) => _onDrag(d.delta.dx),
      onHorizontalDragEnd: (_) => setState(() {
        _accumulated = 0;
        _lean = 0;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(_lean, 0, 0),
        width: 196,
        height: 56,
        decoration: _inputCard(context, palette, radius: 999),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 6,
              right: 6,
              bottom: 7,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 4,
                  backgroundColor: context.springSurface,
                  valueColor: AlwaysStoppedAnimation<Color>(palette.primary),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: Icon(Icons.chevron_left_rounded,
                      color: context.springSubInk.withValues(alpha: 0.6)),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RollingNumber(
                      value: widget.value,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white),
                    ),
                    Text('SWIPE',
                        style: TextStyle(
                            fontSize: 8,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w800,
                            color:
                                context.springSubInk.withValues(alpha: 0.6))),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Icon(Icons.chevron_right_rounded,
                      color: context.springSubInk.withValues(alpha: 0.6)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// [QuantityStepperStyle.split]: split halves, overlapping badge.
class _QuantitySplit extends StatelessWidget {
  const _QuantitySplit({
    required this.value,
    required this.color,
    required this.onMinus,
    required this.onPlus,
  });

  final int value;
  final Color? color;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    Widget half(IconData icon, VoidCallback? onTap, bool left) {
      return Expanded(
        child: PressScale(
          onTap: onTap,
          child: Opacity(
            opacity: onTap == null ? 0.35 : 1,
            child: SizedBox(
              height: 54,
              child: Icon(icon,
                  color: left ? context.springInk : palette.deep, size: 24),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: 156,
      height: 54,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // One continuous track behind the badge — no gap or seam, so
          // the centre circle sits flush and integrated in the track.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.springSurface,
                    palette.primary.withValues(alpha: 0.14),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          Row(
            children: [
              half(Icons.remove_rounded, onMinus, true),
              half(Icons.add_rounded, onPlus, false),
            ],
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: palette.flood,
            ),
            child: Center(
              child: RollingNumber(
                value: value,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [QuantityStepperStyle.ticker]: big value, stacked chevrons, unit.
class _QuantityTicker extends StatelessWidget {
  const _QuantityTicker({
    required this.value,
    required this.unit,
    required this.color,
    required this.onMinus,
    required this.onPlus,
  });

  final int value;
  final String? unit;
  final Color? color;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    Widget chevron(IconData icon, VoidCallback? onTap) {
      return PressScale(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.3 : 1,
          child: Container(
            width: 40,
            height: 27,
            decoration: BoxDecoration(
              color: palette.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: palette.deep, size: 20),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: _inputCard(context, palette),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RollingNumber(
            value: value,
            style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color: context.springInk),
          ),
          if (unit != null) ...[
            const SizedBox(width: 5),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(unit!,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: context.springSubInk)),
            ),
          ],
          const SizedBox(width: 14),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              chevron(Icons.keyboard_arrow_up_rounded, onPlus),
              const SizedBox(height: 5),
              chevron(Icons.keyboard_arrow_down_rounded, onMinus),
            ],
          ),
        ],
      ),
    );
  }
}



/// [QuantityStepperStyle.elasticMercury]: the pill stretches toward the
/// tapped end like mercury and pops a +1 / -1 droplet off its rim.
class _QuantityElasticMercury extends StatefulWidget {
  const _QuantityElasticMercury({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityElasticMercury> createState() =>
      _QuantityElasticMercuryState();
}

class _QuantityElasticMercuryState extends State<_QuantityElasticMercury> {
  int _dir = 1;
  int _pulse = 0;

  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next == widget.value) return;
    setState(() {
      _dir = delta;
      _pulse++;
    });
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return SizedBox(
      width: 200,
      height: 66,
      child: TweenAnimationBuilder<double>(
        key: ValueKey<int>(_pulse),
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 540),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          final stretch = _pulse == 0 ? 0.0 : math.sin(t * math.pi);
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Transform.translate(
                offset: Offset(_dir * 7 * stretch, 0),
                child: Container(
                  width: 166 + 18 * stretch,
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: context.springOpaqueCard,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: palette.primary.withValues(alpha: 0.28)),
                    boxShadow: [
                      BoxShadow(
                        color: palette.deep.withValues(alpha: 0.22),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _qtyRoundButton(
                          context,
                          palette,
                          Icons.remove_rounded,
                          widget.value > widget.min ? () => _bump(-1) : null),
                      RollingNumber(
                        value: widget.value,
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: context.springInk),
                      ),
                      _qtyRoundButton(
                          context,
                          palette,
                          Icons.add_rounded,
                          widget.value < widget.max ? () => _bump(1) : null),
                    ],
                  ),
                ),
              ),
              if (_pulse > 0)
                Positioned(
                  left: _dir > 0 ? 158 : 16,
                  top: 12 - 12 * t,
                  child: Opacity(
                    opacity: stretch.clamp(0.0, 1.0),
                    child: Container(
                      width: 27,
                      height: 27,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [palette.accent, palette.primary],
                        ),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.75),
                            width: 1.4),
                      ),
                      child: Center(
                        child: Text(
                          _dir > 0 ? '+1' : '-1',
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// [QuantityStepperStyle.coinStack]: every step drops a gold coin onto a
/// stack above the pill, so the quantity is visible as a pile.
class _QuantityCoinStack extends StatelessWidget {
  const _QuantityCoinStack({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  void _bump(int delta) {
    final next = (value + delta).clamp(min, max);
    if (next != value) onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    final coins = value.clamp(0, 8);
    final stackHeight = coins == 0 ? 0.0 : 18.0 + coins * 7;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: 182,
            height: stackHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < coins; i++)
                  Positioned(
                    left: 68 + (i.isEven ? -3 : 3),
                    bottom: i * 7.0,
                    child: i == coins - 1
                        ? TweenAnimationBuilder<double>(
                            key: ValueKey<int>(value),
                            tween: Tween<double>(begin: 0.55, end: 1),
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutBack,
                            builder: (context, s, child) =>
                                Transform.scale(scale: s, child: child),
                            child: _coin(palette),
                          )
                        : _coin(palette),
                  ),
              ],
            ),
          ),
        ),
        Container(
          width: 182,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: context.springOpaqueCard,
            borderRadius: BorderRadius.circular(999),
            border:
                Border.all(color: palette.primary.withValues(alpha: 0.24)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _qtyRoundButton(context, palette, Icons.remove_rounded,
                  value > min ? () => _bump(-1) : null),
              RollingNumber(
                value: value,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: context.springInk),
              ),
              _qtyRoundButton(context, palette, Icons.add_rounded,
                  value < max ? () => _bump(1) : null),
            ],
          ),
        ),
      ],
    );
  }

  Widget _coin(SpringPalette palette) {
    return Container(
      width: 46,
      height: 15,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(palette.accent, Colors.white, 0.35)!,
            palette.accent,
            const Color(0xFFB97A0E),
          ],
        ),
        border: Border.all(color: const Color(0xFF8A5A08), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 16,
          height: 5,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.65), width: 0.8),
          ),
        ),
      ),
    );
  }
}

/// [QuantityStepperStyle.stretchDrag]: drag the grip across the track to
/// scrub the value; the fill springs behind it and the grip tilts with
/// the drag, snapping back on release.
class _QuantityStretchDrag extends StatefulWidget {
  const _QuantityStretchDrag({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityStretchDrag> createState() => _QuantityStretchDragState();
}

class _QuantityStretchDragState extends State<_QuantityStretchDrag> {
  double _accumulated = 0;
  double _lean = 0;

  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }

  void _onDrag(double dx) {
    _accumulated += dx;
    var next = widget.value;
    while (_accumulated >= 22) {
      _accumulated -= 22;
      if (next < widget.max) next++;
    }
    while (_accumulated <= -22) {
      _accumulated += 22;
      if (next > widget.min) next--;
    }
    setState(() => _lean = (_lean + dx * 0.35).clamp(-14.0, 14.0));
    if (next != widget.value) {
      HapticFeedback.selectionClick();
      widget.onChanged(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final raw = widget.max == widget.min
        ? 0.0
        : ((widget.value - widget.min) / (widget.max - widget.min))
            .clamp(0.0, 1.0);
    final fraction = math.sqrt(raw);
    const width = 228.0;
    final thumbLeft = 40 + (width - 128) * fraction;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) => _onDrag(d.delta.dx),
      onHorizontalDragEnd: (_) => setState(() {
        _accumulated = 0;
        _lean = 0;
      }),
      onHorizontalDragCancel: () => setState(() {
        _accumulated = 0;
        _lean = 0;
      }),
      child: SizedBox(
        width: width,
        height: 60,
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: context.springOpaqueCard,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color: palette.primary.withValues(alpha: 0.26)),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              left: 4,
              top: 4,
              bottom: 4,
              width: thumbLeft + 20,
              child: Container(
                decoration: BoxDecoration(
                  gradient: palette.flood,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Positioned(
              left: 4,
              top: 11,
              child: PressScale(
                onTap: widget.value > widget.min ? () => _bump(-1) : null,
                child: SizedBox(
                  width: 34,
                  height: 38,
                  child: Icon(Icons.remove_rounded,
                      color: Colors.white.withValues(
                          alpha: widget.value > widget.min ? 0.95 : 0.4),
                      size: 20),
                ),
              ),
            ),
            Positioned(
              right: 4,
              top: 11,
              child: PressScale(
                onTap: widget.value < widget.max ? () => _bump(1) : null,
                child: SizedBox(
                  width: 34,
                  height: 38,
                  child: Icon(Icons.add_rounded,
                      color: context.springInk.withValues(
                          alpha: widget.value < widget.max ? 0.85 : 0.3),
                      size: 20),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              left: thumbLeft,
              top: 6,
              child: Transform.rotate(
                angle: _lean * 0.012,
                child: Transform.scale(
                  scaleX: 1 + _lean.abs() / 130,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                          color: palette.primary.withValues(alpha: 0.35),
                          width: 1.6),
                      boxShadow: [
                        BoxShadow(
                          color: palette.deep.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: RollingNumber(
                        value: widget.value,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: palette.deep),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [QuantityStepperStyle.blurRoll]: the value rolls in soft and blurred,
/// then sharpens as it lands, in the direction of the change.
class _QuantityBlurRoll extends StatefulWidget {
  const _QuantityBlurRoll({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityBlurRoll> createState() => _QuantityBlurRollState();
}

class _QuantityBlurRollState extends State<_QuantityBlurRoll> {
  int _dir = 1;

  @override
  void didUpdateWidget(_QuantityBlurRoll oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value > oldWidget.value) _dir = 1;
    if (widget.value < oldWidget.value) _dir = -1;
  }

  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    Widget ghost(IconData icon, VoidCallback? onTap) {
      return PressScale(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.3 : 1,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.primary.withValues(alpha: 0.14),
            ),
            child: Icon(icon, color: context.springInk, size: 20),
          ),
        ),
      );
    }

    return Container(
      width: 188,
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.primary.withValues(alpha: 0.26)),
        boxShadow: [
          BoxShadow(
            color: palette.deep.withValues(alpha: 0.20),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ghost(Icons.remove_rounded,
              widget.value > widget.min ? () => _bump(-1) : null),
          SizedBox(
            width: 68,
            height: 44,
            child: SizedBox(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 440),
                transitionBuilder: (child, animation) {
                  return AnimatedBuilder(
                    animation: animation,
                    builder: (context, inner) {
                      final a = animation.value.clamp(0.0, 1.0);
                      return Transform.translate(
                        offset: Offset(0, (1 - a) * 10 * _dir),
                        child: Opacity(
                          opacity: 0.25 + 0.75 * a,
                          child: ImageFiltered(
                            imageFilter: ui.ImageFilter.blur(
                                sigmaX: (1 - a) * 6, sigmaY: (1 - a) * 6),
                            child: inner,
                          ),
                        ),
                      );
                    },
                    child: child,
                  );
                },
                child: Center(
                  key: ValueKey<int>(widget.value),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${widget.value}',
                      style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          color: context.springInk),
                    ),
                  ),
                ),
              ),
            ),
          ),
          ghost(Icons.add_rounded,
              widget.value < widget.max ? () => _bump(1) : null),
        ],
      ),
    );
  }
}

/// [QuantityStepperStyle.liquidFillStepper]: a liquid wave rises inside
/// the pill as the quantity grows, with bubbles in the fill.
class _QuantityLiquidFill extends StatelessWidget {
  const _QuantityLiquidFill({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  void _bump(int delta) {
    final next = (value + delta).clamp(min, max);
    if (next != value) onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    final raw = max == min
        ? 0.0
        : ((value - min) / (max - min)).clamp(0.0, 1.0);
    final fraction = math.sqrt(raw);
    return Container(
      width: 206,
      height: 60,
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.primary.withValues(alpha: 0.30)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Stack(
          children: [
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: fraction),
                duration: const Duration(milliseconds: 560),
                curve: Curves.easeOutCubic,
                builder: (context, f, _) => CustomPaint(
                  painter: _LiquidFillPainter(
                      f, palette.primary, palette.deep, palette.accent),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 11),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _qtyRoundButton(context, palette, Icons.remove_rounded,
                      value > min ? () => _bump(-1) : null),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 300),
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: fraction > 0.55
                          ? Colors.white
                          : context.springInk,
                    ),
                    child: RollingNumber(
                      value: value,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: fraction > 0.55
                            ? Colors.white
                            : context.springInk,
                      ),
                    ),
                  ),
                  _qtyRoundButton(context, palette, Icons.add_rounded,
                      value < max ? () => _bump(1) : null),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wave fill painter for [QuantityStepperStyle.liquidFillStepper].
class _LiquidFillPainter extends CustomPainter {
  _LiquidFillPainter(this.fraction, this.primary, this.deep, this.accent);

  final double fraction;
  final Color primary;
  final Color deep;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (fraction <= 0) return;
    final level = size.height * (1 - 0.06 - fraction * 0.88);
    final amp = 3.2 * math.sin(fraction.clamp(0.0, 1.0) * math.pi);
    double waveY(double x) =>
        level +
        math.sin(x / size.width * math.pi * 3 + fraction * 9) * amp;
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 4) {
      path.lineTo(x, waveY(x).clamp(0.0, size.height));
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [primary.withValues(alpha: 0.88), deep],
    ).createShader(Offset.zero & size);
    canvas.drawPath(path, Paint()..shader = shader);
    // Bright wave crest.
    final crest = Path();
    for (double x = 0; x <= size.width; x += 4) {
      final y = waveY(x).clamp(0.0, size.height);
      if (x == 0) {
        crest.moveTo(x, y);
      } else {
        crest.lineTo(x, y);
      }
    }
    canvas.drawPath(
      crest,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // Bubbles rising in the fill.
    for (var i = 0; i < 7; i++) {
      final bx = size.width * (0.14 + i * 0.12);
      final by = level + 10 + (i % 3) * 11;
      if (by < size.height - 4) {
        canvas.drawCircle(
          Offset(bx, by),
          2.2 + (i % 3),
          Paint()..color = Colors.white.withValues(alpha: 0.28),
        );
      }
    }
    // Accent glint on the crest.
    canvas.drawCircle(
      Offset(size.width * 0.72, waveY(size.width * 0.72)),
      2.6,
      Paint()..color = accent.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(_LiquidFillPainter old) =>
      old.fraction != fraction ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent;
}

/// [QuantityStepperStyle.orbitStepper]: minus and plus buttons orbit the
/// value disc on a dashed elliptical ring, stepping around it per tap.
class _QuantityOrbit extends StatelessWidget {
  const _QuantityOrbit({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  void _bump(int delta) {
    final next = (value + delta).clamp(min, max);
    if (next != value) onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    const width = 196.0;
    const height = 84.0;
    const cx = width / 2;
    const cy = height / 2;
    return SizedBox(
      width: width,
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: value * 0.7),
        duration: const Duration(milliseconds: 560),
        curve: Curves.easeOutCubic,
        builder: (context, angle, _) {
          Offset orbit(double a) =>
              Offset(cx + math.cos(a) * 72, cy + math.sin(a) * 30);
          // Buttons stay fixed at the ring ends so they never cover
          // the value; only the satellite dot travels the orbit.
          final plusAt = orbit(0);
          final minusAt = orbit(math.pi);
          final dotAt = orbit(-math.pi / 2 + angle);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _OrbitRingPainter(
                      palette.primary.withValues(alpha: 0.45)),
                ),
              ),
              Positioned(
                left: dotAt.dx - 3,
                top: dotAt.dy - 3,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: palette.accent),
                ),
              ),
              Center(
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: palette.flood,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 1.6),
                    boxShadow: [
                      BoxShadow(
                        color: palette.deep.withValues(alpha: 0.28),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Center(
                    child: RollingNumber(
                      value: value,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: minusAt.dx - 19,
                top: minusAt.dy - 19,
                child: _qtyRoundButton(context, palette,
                    Icons.remove_rounded, value > min ? () => _bump(-1) : null),
              ),
              Positioned(
                left: plusAt.dx - 19,
                top: plusAt.dy - 19,
                child: _qtyRoundButton(context, palette, Icons.add_rounded,
                    value < max ? () => _bump(1) : null),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Dashed elliptical ring painter for [QuantityStepperStyle.orbitStepper].
class _OrbitRingPainter extends CustomPainter {
  _OrbitRingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: 144,
      height: 60,
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const dashes = 36;
    for (var i = 0; i < dashes; i += 2) {
      canvas.drawArc(
          rect, i / dashes * math.pi * 2, math.pi * 2 / dashes * 0.55,
          false, paint);
    }
  }

  @override
  bool shouldRepaint(_OrbitRingPainter old) => old.color != color;
}


/// [QuantityStepperStyle.holdRepeat]: tap to step once, press and hold
/// to keep stepping — the repeat rate accelerates the longer you hold,
/// and the speed bar under the value fills as it gets faster.
class _QuantityHoldRepeat extends StatefulWidget {
  const _QuantityHoldRepeat({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityHoldRepeat> createState() => _QuantityHoldRepeatState();
}

class _QuantityHoldRepeatState extends State<_QuantityHoldRepeat> {
  Timer? _delay;
  Timer? _repeat;
  int _local = 0;
  int _held = 0; // -1 minus held, 0 none, 1 plus held
  int _ticks = 0;

  @override
  void initState() {
    super.initState();
    _local = widget.value;
  }

  @override
  void didUpdateWidget(_QuantityHoldRepeat old) {
    super.didUpdateWidget(old);
    if (_held == 0) _local = widget.value;
  }

  @override
  void dispose() {
    _delay?.cancel();
    _repeat?.cancel();
    super.dispose();
  }

  bool _step(int delta) {
    final next = (_local + delta).clamp(widget.min, widget.max);
    if (next == _local) return false;
    setState(() => _local = next);
    HapticFeedback.selectionClick();
    widget.onChanged(next);
    return true;
  }

  void _start(int delta) {
    if (!_step(delta)) return;
    setState(() {
      _held = delta;
      _ticks = 0;
    });
    _delay?.cancel();
    _delay = Timer(const Duration(milliseconds: 380), () {
      if (!mounted || _held == 0) return;
      _schedule(delta);
    });
  }

  void _schedule(int delta) {
    // Interval shrinks from 150ms toward 45ms as the hold continues.
    final interval = math.max(45, 150 - _ticks * 9);
    _repeat?.cancel();
    _repeat = Timer(Duration(milliseconds: interval), () {
      if (!mounted || _held == 0) return;
      if (!_step(delta)) {
        _stop();
        return;
      }
      setState(() => _ticks++);
      _schedule(delta);
    });
  }

  void _stop() {
    _delay?.cancel();
    _repeat?.cancel();
    if (mounted && _held != 0) {
      setState(() {
        _held = 0;
        _ticks = 0;
        _local = widget.value;
      });
    }
  }

  Widget _holdButton(
      SpringPalette palette, IconData icon, int delta, bool enabled) {
    final active = _held == delta;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _start(delta) : null,
      onTapUp: enabled ? (_) => _stop() : null,
      onTapCancel: enabled ? _stop : null,
      child: AnimatedScale(
        scale: active ? 0.90 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: Opacity(
          opacity: enabled ? 1 : 0.3,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: palette.flood,
              boxShadow: [
                BoxShadow(
                  color: palette.deep.withValues(alpha: active ? 0.45 : 0.28),
                  blurRadius: active ? 18 : 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final shown = _held == 0 ? widget.value : _local;
    final speed = (_ticks / 12).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(999),
        border:
            Border.all(color: palette.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _holdButton(palette, Icons.remove_rounded, -1, shown > widget.min),
          SizedBox(
            width: 64,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RollingNumber(
                  value: shown,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: context.springInk,
                  ),
                ),
                const SizedBox(height: 4),
                // Speed bar: empty at rest, fills as the hold accelerates.
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.primary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    curve: Curves.easeOutCubic,
                    width: 40 * speed,
                    height: 4,
                    decoration: BoxDecoration(
                      gradient: palette.flood,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _holdButton(palette, Icons.add_rounded, 1, shown < widget.max),
        ],
      ),
    );
  }
}

/// [QuantityStepperStyle.morphAdd]: the gradient Add button itself
/// stretches and morphs into the stepper pill — minus and plus grow
/// out of its ends — and melts back into Add when the value returns
/// to the minimum.
class _QuantityMorphAdd extends StatelessWidget {
  const _QuantityMorphAdd({
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final String label;
  final Color? color;
  final ValueChanged<int> onChanged;

  void _bump(int delta) {
    final next = (value + delta).clamp(min, max);
    if (next != value) onChanged(next);
  }

  Widget _endButton(IconData icon, bool open, VoidCallback? onTap) {
    // The slot itself collapses to zero width when closed, so the
    // Add label keeps the full pill width and never overflows.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      width: open ? 38 : 0,
      height: 38,
      child: ClipRect(
        child: OverflowBox(
          minWidth: 38,
          maxWidth: 38,
          child: AnimatedScale(
      scale: open ? 1 : 0.4,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutBack,
      child: AnimatedOpacity(
        opacity: open ? (onTap == null ? 0.35 : 1) : 0,
        duration: const Duration(milliseconds: 220),
        child: PressScale(
          onTap: open ? onTap : null,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.22),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.45), width: 1.2),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    final open = value > min;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      width: open ? 198 : 118,
      height: 54,
      decoration: BoxDecoration(
        gradient: palette.flood,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: palette.deep.withValues(alpha: 0.32),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Row(
          children: [
            const SizedBox(width: 8),
            _endButton(Icons.remove_rounded, open,
                value > min ? () => _bump(-1) : null),
            Expanded(
              child: PressScale(
                onTap: open
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        _bump(1);
                      },
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: open
                        ? RollingNumber(
                            key: const ValueKey<String>('value'),
                            value: value,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            key: const ValueKey<String>('add'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.add_rounded,
                                  color: Colors.white, size: 19),
                              const SizedBox(width: 5),
                              Text(
                                label,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            _endButton(
                Icons.add_rounded, open, value < max ? () => _bump(1) : null),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

/// [QuantityStepperStyle.waveNumber]: every change sends the digits
/// hopping in a staggered wave — up when the value grows, down when
/// it shrinks — over a small wave line that ripples with them.
class _QuantityWaveNumber extends StatefulWidget {
  const _QuantityWaveNumber({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityWaveNumber> createState() => _QuantityWaveNumberState();
}

class _QuantityWaveNumberState extends State<_QuantityWaveNumber>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  )..value = 1;
  int _direction = 1;

  @override
  void didUpdateWidget(_QuantityWaveNumber old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value) {
      _direction = widget.value > old.value ? 1 : -1;
      _wave.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final digits = '${widget.value}'.split('');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(999),
        border:
            Border.all(color: palette.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _qtyRoundButton(context, palette, Icons.remove_rounded,
              widget.value > widget.min ? () => _bump(-1) : null),
          SizedBox(
            width: 72,
            height: 46,
            child: AnimatedBuilder(
              animation: _wave,
              builder: (context, _) {
                final t = _wave.value;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      bottom: 2,
                      child: CustomPaint(
                        size: const Size(52, 8),
                        painter: _WaveLinePainter(
                            t, _direction, palette.primary),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < digits.length; i++)
                            Transform.translate(
                              offset: Offset(
                                0,
                                -_direction *
                                    9 *
                                    math.sin(
                                        ((t - i * 0.12).clamp(0.0, 1.0)) *
                                            math.pi),
                              ),
                              child: Text(
                                digits[i],
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: context.springInk,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          _qtyRoundButton(context, palette, Icons.add_rounded,
              widget.value < widget.max ? () => _bump(1) : null),
        ],
      ),
    );
  }
}

/// Rippling wave line under [QuantityStepperStyle.waveNumber] digits.
class _WaveLinePainter extends CustomPainter {
  _WaveLinePainter(this.t, this.direction, this.color);

  final double t;
  final int direction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final amp = 2.6 * math.sin(t * math.pi);
    final path = Path();
    for (var i = 0; i <= 40; i++) {
      final x = size.width * i / 40;
      final y = size.height / 2 +
          direction * amp * math.sin(i / 40 * math.pi * 2 - t * math.pi * 2);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.35 + 0.55 * math.sin(t * math.pi))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_WaveLinePainter old) =>
      old.t != t || old.direction != direction || old.color != color;
}

/// [QuantityStepperStyle.glassLens]: the value sits magnified inside
/// a clear glass lens — bright rim, tick marks beneath — and the
/// lens leans toward the tapped side and pops each time the value
/// changes.
class _QuantityGlassLens extends StatefulWidget {
  const _QuantityGlassLens({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityGlassLens> createState() => _QuantityGlassLensState();
}

class _QuantityGlassLensState extends State<_QuantityGlassLens>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  )..value = 1;
  int _direction = 1;

  @override
  void didUpdateWidget(_QuantityGlassLens old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value) {
      _direction = widget.value > old.value ? 1 : -1;
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final dark = context.springIsDark;
    return Container(
      width: 216,
      height: 68,
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(999),
        border:
            Border.all(color: palette.primary.withValues(alpha: 0.22)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Tick marks the lens glides over.
          Positioned(
            bottom: 7,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 9; i++) ...[
                  Container(
                    width: 2,
                    height: i == 4 ? 8 : 5,
                    decoration: BoxDecoration(
                      color: palette.primary
                          .withValues(alpha: i == 4 ? 0.75 : 0.30),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  if (i < 8) const SizedBox(width: 7),
                ],
              ],
            ),
          ),
          Positioned(
            left: 8,
            child: _qtyRoundButton(context, palette, Icons.remove_rounded,
                widget.value > widget.min ? () => _bump(-1) : null),
          ),
          Positioned(
            right: 8,
            child: _qtyRoundButton(context, palette, Icons.add_rounded,
                widget.value < widget.max ? () => _bump(1) : null),
          ),
          AnimatedBuilder(
            animation: _pop,
            builder: (context, child) {
              final t = Curves.easeOutCubic.transform(_pop.value);
              final lean = _direction * 7 * math.sin(t * math.pi);
              final scale = 1 + 0.10 * math.sin(t * math.pi);
              return Transform.translate(
                offset: Offset(lean, 0),
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: dark ? 0.20 : 0.75),
                    palette.primary.withValues(alpha: dark ? 0.28 : 0.16),
                    palette.deep.withValues(alpha: dark ? 0.18 : 0.08),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? 0.45 : 0.9),
                  width: 1.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.deep.withValues(alpha: 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: RollingNumber(
                value: widget.value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: context.springInk,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


/// [QuantityStepperStyle.scrollPicker]: swipe vertically through a
/// drum of numbers; neighbours shrink and fade like a real wheel.
class _QuantityScrollPicker extends StatefulWidget {
  const _QuantityScrollPicker({required this.value, required this.min,
    required this.max, required this.color, required this.onChanged});
  final int value; final int min; final int max;
  final Color? color; final ValueChanged<int> onChanged;
  @override State<_QuantityScrollPicker> createState() =>
      _QuantityScrollPickerState();
}

class _QuantityScrollPickerState extends State<_QuantityScrollPicker> {
  double _drag = 0;
  void _set(int v) {
    final next = v.clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }
  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (d) {
        _drag += d.delta.dy;
        while (_drag <= -26) { _drag += 26; _set(widget.value + 1); }
        while (_drag >= 26) { _drag -= 26; _set(widget.value - 1); }
      },
      onVerticalDragEnd: (_) => setState(() => _drag = 0),
      child: Container(
        width: 150, height: 132,
        decoration: BoxDecoration(
          color: context.springOpaqueCard,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: palette.primary.withValues(alpha: 0.25)),
        ),
        child: Stack(alignment: Alignment.center, children: [
          Container(height: 44, margin: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(gradient: palette.flood,
              borderRadius: BorderRadius.circular(16))),
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final off in const [-2, -1, 0, 1, 2])
              SizedBox(height: 26, child: Center(child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                style: TextStyle(
                  fontSize: off == 0 ? 24 : 16 - off.abs() * 2.0,
                  fontWeight: FontWeight.w900,
                  color: off == 0 ? Colors.white
                      : context.springSubInk.withValues(alpha: 0.75 - off.abs() * 0.25)),
                child: Text('${(widget.value + off).clamp(widget.min, widget.max)}'),
              ))),
          ]),
          const Positioned(top: 4, child: Icon(Icons.keyboard_arrow_up_rounded, size: 18)),
          const Positioned(bottom: 4, child: Icon(Icons.keyboard_arrow_down_rounded, size: 18)),
        ]),
      ),
    );
  }
}

/// [QuantityStepperStyle.quickPresets]: pack-size chips with a
/// sliding gradient pill, plus fine +/- stepping.
class _QuantityQuickPresets extends StatelessWidget {
  const _QuantityQuickPresets({required this.value, required this.min,
    required this.max, required this.color, required this.onChanged});
  final int value; final int min; final int max;
  final Color? color; final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    const presets = [1, 3, 6, 12];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (final n in presets) ...[
          PressScale(onTap: () => onChanged(n.clamp(min, max)),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              width: 52, height: 44, alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: value == n ? palette.flood : null,
                color: value == n ? null : context.springOpaqueCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.primary.withValues(alpha: 0.30)),
              ),
              child: Text('$n', style: TextStyle(fontSize: 17,
                fontWeight: FontWeight.w900,
                color: value == n ? Colors.white : context.springInk)),
            )),
          if (n != presets.last) const SizedBox(width: 8),
        ],
      ]),
      const SizedBox(height: 10),
      Row(mainAxisSize: MainAxisSize.min, children: [
        _qtyRoundButton(context, palette, Icons.remove_rounded,
            value > min ? () => onChanged(value - 1) : null),
        SizedBox(width: 64, child: Center(child: RollingNumber(value: value,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
            color: context.springInk)))),
        _qtyRoundButton(context, palette, Icons.add_rounded,
            value < max ? () => onChanged(value + 1) : null),
      ]),
    ]);
  }
}

/// [QuantityStepperStyle.stockSelector]: tap a dot to take that many
/// from stock; filled dots are yours, the rest stays on the shelf.
class _QuantityStock extends StatelessWidget {
  const _QuantityStock({required this.value, required this.min,
    required this.max, required this.color, required this.onChanged});
  final int value; final int min; final int max;
  final Color? color; final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    const stock = 24;
    final taken = value.clamp(0, stock);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(width: 264, child: Wrap(spacing: 7, runSpacing: 7,
        alignment: WrapAlignment.center, children: [
          for (var i = 1; i <= stock; i++)
            PressScale(onTap: () => onChanged(i == taken ? i - 1 : i),
              child: AnimatedContainer(
                duration: Duration(milliseconds: 200 + i * 12),
                curve: Curves.easeOutBack,
                width: 15, height: 15,
                decoration: BoxDecoration(shape: BoxShape.circle,
                  gradient: i <= taken ? palette.flood : null,
                  color: i <= taken ? null
                      : palette.primary.withValues(alpha: 0.16),
                  border: Border.all(
                    color: palette.primary.withValues(alpha: 0.35))),
              )),
        ])),
      const SizedBox(height: 10),
      Text('$taken taken · ${stock - taken} left in stock',
        style: TextStyle(fontWeight: FontWeight.w800,
          color: context.springSubInk)),
    ]);
  }
}

/// [QuantityStepperStyle.caseUnit]: pieces/cases segmented switch;
/// stepping moves by one piece or a whole case of twelve.
class _QuantityCaseUnit extends StatefulWidget {
  const _QuantityCaseUnit({required this.value, required this.min,
    required this.max, required this.color, required this.onChanged});
  final int value; final int min; final int max;
  final Color? color; final ValueChanged<int> onChanged;
  @override State<_QuantityCaseUnit> createState() => _QuantityCaseUnitState();
}

class _QuantityCaseUnitState extends State<_QuantityCaseUnit> {
  bool _cases = false;
  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }
  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final step = _cases ? 12 : 1;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 200, height: 42, padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: context.springOpaqueCard,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.primary.withValues(alpha: 0.25))),
        child: Stack(children: [
          AnimatedAlign(duration: const Duration(milliseconds: 340),
            curve: Curves.easeOutCubic,
            alignment: _cases ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(width: 94, height: 34,
              decoration: BoxDecoration(gradient: palette.flood,
                borderRadius: BorderRadius.circular(999)))),
          Row(children: [
            for (final c in const [false, true])
              Expanded(child: PressScale(
                onTap: () => setState(() => _cases = c),
                child: Center(child: Text(c ? 'Cases' : 'Pieces',
                  style: TextStyle(fontWeight: FontWeight.w900,
                    color: _cases == c ? Colors.white : context.springInk))),
              )),
          ]),
        ])),
      const SizedBox(height: 12),
      Row(mainAxisSize: MainAxisSize.min, children: [
        _qtyRoundButton(context, palette, Icons.remove_rounded,
            widget.value > widget.min ? () => _bump(-step) : null),
        SizedBox(width: 110, child: Column(children: [
          RollingNumber(value: widget.value,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900,
              color: context.springInk)),
          Text('${widget.value} pieces · 12 per case',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
              color: context.springSubInk)),
        ])),
        _qtyRoundButton(context, palette, Icons.add_rounded,
            widget.value < widget.max ? () => _bump(step) : null),
      ]),
    ]);
  }
}


/// Wavy ring painter for [SpringRadioStyle.waveRingRadio].
class _WaveRingPainter extends CustomPainter {
  _WaveRingPainter(this.t,this.color);
  final double t; final Color color;
  @override void paint(Canvas canvas, Size size){
    final c=Offset(size.width/2,size.height/2);
    for(var ring=0;ring<2;ring++){
      final path=Path(); final base=11.0+ring*7;
      for(var i=0;i<=72;i++){final a=i/72*math.pi*2; final r=base+math.sin(a*6+t*math.pi*4)*(1+2*t)*(ring==0?1:.6); final pt=c+Offset(math.cos(a)*r,math.sin(a)*r); i==0?path.moveTo(pt.dx,pt.dy):path.lineTo(pt.dx,pt.dy);}
      path.close();
      canvas.drawPath(path,Paint()..color=color.withValues(alpha:(ring == 0 ? .35 : .85)*t+.28)..style=PaintingStyle.stroke..strokeWidth=2);
    }
  }
  @override bool shouldRepaint(_WaveRingPainter old)=>old.t!=t||old.color!=color;
}

// ---------------------------------------------------------------------------
// Radio
// ---------------------------------------------------------------------------

/// Visual style for [SpringRadio].
enum SpringRadioStyle {
  /// A satellite dot orbits the ring, then docks in the centre.
  orbit,

  /// A filled disc slides across like an eclipse covering the ring.
  eclipse,

  /// Sonar rings ping outward when the option is selected.
  sonar,

  /// The circle stretches into a pill with a check inside.
  morphPill,

  /// A glossy liquid droplet forms and settles in the ring.
  liquidDropRadio,

  /// The ring stretches like an elastic band, then snaps round.
  elasticBandRadio,

  /// Concentric wave rings ripple through the selected circle.
  waveRingRadio,
}

/// A controlled radio option with seven animation styles.
///
/// Real-use API: pass this option's [value], the group's
/// [groupValue] and [onChanged]; selected when they are equal.
///
/// ```dart
/// SpringRadio<String>(
///   value: 'card',
///   groupValue: method,
///   label: 'Card',
///   style: SpringRadioStyle.orbit,
///   onChanged: (v) => setState(() => method = v),
/// )
/// ```
class SpringRadio<T> extends StatefulWidget {
  /// Creates a radio option.
  const SpringRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.label,
    this.subtitle,
    this.style = SpringRadioStyle.orbit,
    this.color,
  });

  /// This option's value.
  final T value;

  /// The group's currently selected value.
  final T? groupValue;

  /// Called with [value] when this option is tapped.
  final ValueChanged<T> onChanged;

  /// Optional label shown beside the indicator.
  final String? label;

  /// Optional secondary line under [label].
  final String? subtitle;

  /// Animation style.
  final SpringRadioStyle style;

  /// Recolors the selected state; null uses the active palette.
  final Color? color;

  @override
  State<SpringRadio<T>> createState() => _SpringRadioState<T>();
}

class _SpringRadioState<T> extends State<SpringRadio<T>>
    with SingleTickerProviderStateMixin {
  bool get _selected => widget.value == widget.groupValue;

  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: _selected ? 1 : 0,
  );

  @override
  void didUpdateWidget(SpringRadio<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasSelected = oldWidget.value == oldWidget.groupValue;
    if (_selected != wasSelected) {
      _selected ? _anim.forward() : _anim.reverse();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Widget _indicator(BuildContext context, double t, SpringPalette palette) {
    final e = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    final back = Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
    final ring = Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.springOpaqueCard,
        border: Border.all(
          color: Color.lerp(context.springSubInk.withValues(alpha: 0.4),
              palette.primary, e)!,
          width: 2.2,
        ),
      ),
    );
    switch (widget.style) {
      case SpringRadioStyle.orbit:
        final angle = -math.pi / 2 + (1 - e) * math.pi * 1.6;
        final radius = 15 * (1 - e);
        return SizedBox(
          width: 50,
          height: 46,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.hardEdge,
            children: [
              ring,
              Transform.translate(
                offset: Offset(math.cos(angle) * radius,
                    math.sin(angle) * radius),
                child: Container(
                  width: 9 + 5 * e,
                  height: 9 + 5 * e,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: palette.flood,
                    boxShadow: [
                      BoxShadow(
                          color: palette.deep.withValues(alpha: 0.4 * e),
                          blurRadius: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringRadioStyle.eclipse:
        return SizedBox(
          width: 50,
          height: 46,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ring,
              ClipOval(
                child: SizedBox(
                  width: 26,
                  height: 26,
                  child: Transform.translate(
                    offset: Offset(-27 * (1 - e), 0),
                    child: Container(
                      decoration: BoxDecoration(gradient: palette.flood),
                    ),
                  ),
                ),
              ),
              Opacity(
                opacity: t,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: Colors.white),
                ),
              ),
            ],
          ),
        );
      case SpringRadioStyle.sonar:
        return SizedBox(
          width: 50,
          height: 46,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.hardEdge,
            children: [
              if (t > 0 && t < 1)
                for (var i = 0; i < 2; i++)
                  Container(
                    width: 30 + 16 * ((t + i * 0.35) % 1),
                    height: 30 + 16 * ((t + i * 0.35) % 1),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: palette.primary.withValues(
                            alpha: 0.55 * (1 - ((t + i * 0.35) % 1))),
                        width: 2,
                      ),
                    ),
                  ),
              ring,
              Transform.scale(
                scale: back.clamp(0.0, 1.2),
                child: Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, gradient: palette.flood),
                ),
              ),
            ],
          ),
        );
      case SpringRadioStyle.morphPill:
        return SizedBox(
          width: 50,
          height: 46,
          child: Center(
            child: Container(
          width: 30 + 18 * e,
          height: 30,
          decoration: BoxDecoration(
            gradient: e > 0.02 ? palette.flood : null,
            color: e > 0.02 ? null : context.springOpaqueCard,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Color.lerp(context.springSubInk.withValues(alpha: 0.4),
                  Colors.transparent, e)!,
              width: 2,
            ),
          ),
          child: Center(
            child: Transform.scale(
              scale: back,
              child: Icon(Icons.check_rounded,
                  size: 17,
                  color: Colors.white.withValues(alpha: t.clamp(0.0, 1.0))),
            ),
          ),
            ),
          ),
        );
      case SpringRadioStyle.liquidDropRadio:
        final squash=math.sin(e*math.pi);
        return SizedBox(width:50,height:46,child:Stack(alignment:Alignment.center,clipBehavior:Clip.hardEdge,children:[ring,Transform.translate(offset:Offset(0,-6*(1-e)),child:Transform.scale(scaleX:back*(1+.25*squash),scaleY:back*(1-.18*squash),child:Container(width:19,height:23,decoration:BoxDecoration(gradient:palette.flood,borderRadius:const BorderRadius.only(topLeft:Radius.circular(19),topRight:Radius.circular(19),bottomLeft:Radius.circular(19),bottomRight:Radius.circular(4))),child:Align(alignment:const Alignment(-.35,-.35),child:Container(width:5,height:5,decoration:const BoxDecoration(shape:BoxShape.circle,color:Colors.white))))))]));
      case SpringRadioStyle.elasticBandRadio:
        final stretch=math.sin(e*math.pi);
        return SizedBox(width:50,height:46,child:Stack(alignment:Alignment.center,children:[Container(width:30+18*stretch,height:30-7*stretch,decoration:BoxDecoration(borderRadius:BorderRadius.circular(999),border:Border.all(color:Color.lerp(context.springSubInk.withValues(alpha:.4),palette.primary,e)!,width:2.4))),Transform.scale(scale:back.clamp(0.0,1.2),child:Container(width:15,height:15,decoration:BoxDecoration(shape:BoxShape.circle,gradient:palette.flood)))]));
      case SpringRadioStyle.waveRingRadio:
        return SizedBox(width:50,height:46,child:Stack(alignment:Alignment.center,clipBehavior:Clip.hardEdge,children:[CustomPaint(size:const Size(42,42),painter:_WaveRingPainter(t,palette.primary)),Transform.scale(scale:back.clamp(0.0,1.2),child:Container(width:14,height:14,decoration:BoxDecoration(shape:BoxShape.circle,gradient:palette.flood)))]));

    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return Semantics(
      button: true,
      selected: _selected,
      label: widget.label,
      child: PressScale(
        onTap: () => widget.onChanged(widget.value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _selected
                ? palette.primary.withValues(alpha: 0.10)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _anim,
                builder: (context, _) =>
                    _indicator(context, _anim.value, palette),
              ),
              if (widget.label != null) ...[
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 320),
                      style: TextStyle(
                          fontWeight:
                              _selected ? FontWeight.w800 : FontWeight.w600,
                          color: _selected
                              ? context.springInk
                              : context.springSubInk),
                      child: Text(widget.label!),
                    ),
                    if (widget.subtitle != null)
                      Text(widget.subtitle!,
                          style: TextStyle(
                              fontSize: 12, color: context.springSubInk)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Slider
// ---------------------------------------------------------------------------

/// Visual style for [SpringSlider].
enum SpringSliderStyle {
  /// Gradient track with a glowing halo thumb.
  aurora,

  /// Ruler ticks with a grip pill thumb and value bubble.
  ruler,

  /// A big glass orb thumb carrying the percentage.
  orb,

  /// A sine-wave track whose amplitude grows with the value.
  wave,

  /// Thick glass track with a clear oval lens thumb.
  liquidGlass,

  /// Thumb stretches like goo with a metaball bridge to the fill.
  gooey,

  /// Filled tide wave under a thumb riding the crest.
  waveTide,

  /// Snaps magnetically to ten detents with dots on the track.
  magneticSnap,

  /// Neon tube track with a glowing ring thumb.
  neonGlow,

  /// A bubble above the thumb pops bigger while dragging.
  bubblePop,

  /// Two thumbs selecting a range; see [SpringSlider.endValue].
  rangeDual,

  /// Vertical glass column slider, filled from the bottom.
  verticalGlass,

  /// Thumb hangs on a sagging elastic rope that stretches while dragging.
  elasticRope,

  /// Palette particles trail and fade behind the moving thumb.
  particleTrail,

  /// Thumb travels along a semicircular arc with tick marks.
  arcSlider,
}

/// A controlled slider with fifteen premium styles.
///
/// Real-use API: [value] between [min] and [max], [onChanged], and
/// optional [divisions] to snap, [label] and [color]. Drag or tap
/// anywhere on the track.
///
/// ```dart
/// SpringSlider(
///   value: volume,
///   label: 'Volume',
///   style: SpringSliderStyle.aurora,
///   onChanged: (v) => setState(() => volume = v),
/// )
/// ```
class SpringSlider extends StatefulWidget {
  /// Creates a slider.
  const SpringSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.style = SpringSliderStyle.aurora,
    this.color,
    this.label,
    this.endValue,
    this.onRangeChanged,
  });

  /// Current value, between [min] and [max].
  final double value;

  /// Called with the new value while dragging or tapping.
  final ValueChanged<double> onChanged;

  /// Minimum value.
  final double min;

  /// Maximum value.
  final double max;

  /// When set, the value snaps to this many equal steps.
  final int? divisions;

  /// Visual style.
  final SpringSliderStyle style;

  /// Recolors track and thumb; null uses the active palette.
  final Color? color;

  /// Optional label shown above the track with the value.
  final String? label;

  /// Range end for [SpringSliderStyle.rangeDual]; [value] is the start.
  final double? endValue;

  /// Called with (start, end) for [SpringSliderStyle.rangeDual].
  final void Function(double start, double end)? onRangeChanged;

  @override
  State<SpringSlider> createState() => _SpringSliderState();
}

class _SpringSliderState extends State<SpringSlider> {
  bool _dragging = false;
  int _activeThumb = 0;
  final List<_TrailParticle> _particles = [];
  Timer? _particleTimer;
  double _lastFraction = 0;

  @override
  void initState() {
    super.initState();
    _lastFraction = _fraction;
  }

  @override
  void didUpdateWidget(SpringSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.style == SpringSliderStyle.particleTrail &&
        (_fraction - _lastFraction).abs() > 0.004) {
      final dir = _fraction > _lastFraction ? 1.0 : -1.0;
      final random = math.Random();
      for (var i = 0; i < 3; i++) {
        _particles.add(_TrailParticle(
          fraction: _fraction,
          drift: -dir * (0.02 + random.nextDouble() * 0.05),
          rise: 8 + random.nextDouble() * 18,
          size: 2.5 + random.nextDouble() * 3.5,
          born: DateTime.now(),
        ));
      }
      if (_particles.length > 42) {
        _particles.removeRange(0, _particles.length - 42);
      }
      _particleTimer ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
        if (!mounted) return;
        final now = DateTime.now();
        _particles.removeWhere(
            (particle) => now.difference(particle.born).inMilliseconds > 650);
        if (_particles.isEmpty) {
          _particleTimer?.cancel();
          _particleTimer = null;
        }
        setState(() {});
      });
    }
    _lastFraction = _fraction;
  }

  @override
  void dispose() {
    _particleTimer?.cancel();
    super.dispose();
  }

  double get _endFraction {
    final end = widget.endValue ?? widget.max;
    return widget.max == widget.min
        ? 1
        : ((end - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);
  }

  double get _fraction => widget.max == widget.min
      ? 0
      : ((widget.value - widget.min) / (widget.max - widget.min))
          .clamp(0.0, 1.0);

  String get _valueText {
    if (widget.style == SpringSliderStyle.rangeDual) {
      return '${(_fraction * 100).round()}% – ${(_endFraction * 100).round()}%';
    }
    if (widget.max <= 1) return '${(_fraction * 100).round()}%';
    final v = widget.value;
    return v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
  }

  void _update(double dx, double width) {
    const inset = 20.0;
    var f = ((dx - inset) / (width - inset * 2)).clamp(0.0, 1.0);
    var divisions = widget.divisions;
    if (widget.style == SpringSliderStyle.magneticSnap) divisions ??= 10;
    if (divisions != null && divisions > 0) {
      f = (f * divisions).round() / divisions;
    }
    if (widget.style == SpringSliderStyle.rangeDual) {
      if (!_dragging) {
        _activeThumb = (f - _fraction).abs() <= (f - _endFraction).abs() ? 0 : 1;
      }
      var start = _fraction;
      var end = _endFraction;
      if (_activeThumb == 0) {
        start = f.clamp(0.0, end - 0.02);
      } else {
        end = f.clamp(start + 0.02, 1.0);
      }
      final span = widget.max - widget.min;
      final nextStart = widget.min + start * span;
      final nextEnd = widget.min + end * span;
      if ((nextStart - widget.value).abs() > 0.0001 ||
          (nextEnd - (widget.endValue ?? widget.max)).abs() > 0.0001) {
        HapticFeedback.selectionClick();
        widget.onChanged(nextStart);
        widget.onRangeChanged?.call(nextStart, nextEnd);
      }
      return;
    }
    final next = widget.min + f * (widget.max - widget.min);
    if ((next - widget.value).abs() > 0.0001) {
      if (divisions != null) HapticFeedback.selectionClick();
      widget.onChanged(next);
    }
  }

  void _updateVertical(double dy, double height) {
    const inset = 26.0;
    final f = (1 - (dy - inset) / (height - inset * 2)).clamp(0.0, 1.0);
    final next = widget.min + f * (widget.max - widget.min);
    if ((next - widget.value).abs() > 0.0001) widget.onChanged(next);
  }

  Widget _baseTrack(BuildContext context, double width, double height) {
    return Positioned(
      left: 20,
      right: 20,
      top: (48 - height) / 2,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: context.springSurface,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }

  Widget _fillTrack(SpringPalette palette, double width, double height,
      {double from = 0, double? to, bool glow = false}) {
    final end = to ?? _fraction;
    return Positioned(
      left: 20 + (width - 40) * from,
      width: (width - 40) * (end - from).clamp(0.0, 1.0).toDouble(),
      top: (48 - height) / 2,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: palette.flood,
          borderRadius: BorderRadius.circular(999),
          boxShadow: glow
              ? [
                  BoxShadow(
                      color: palette.primary.withValues(alpha: 0.65),
                      blurRadius: 16,
                      spreadRadius: 2)
                ]
              : null,
        ),
      ),
    );
  }

  Widget _ringThumb(SpringPalette palette, double x,
      {double size = 30, bool filled = true}) {
    return Positioned(
      left: x - size / 2,
      top: (48 - size) / 2,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? Colors.white : Colors.transparent,
          border: Border.all(color: palette.primary, width: 3),
          boxShadow: [
            BoxShadow(
                color: palette.primary.withValues(alpha: 0.45),
                blurRadius: _dragging ? 18 : 8)
          ],
        ),
        child: Center(
          child: Container(
            width: 8,
            height: 8,
            decoration:
                BoxDecoration(shape: BoxShape.circle, color: palette.deep),
          ),
        ),
      ),
    );
  }


  /// Simple real-glass lens thumb: clear backdrop blur with a slight
  /// saturation lift, one thin bright rim and a transparent centre, so
  /// the track and fill show through the glass and the value sits
  /// directly on it. No chip, dots, shadow or streak. It grows a touch
  /// while dragging, scaling from its centre so it never drifts.
  Widget _glassLensThumb(BuildContext context,
      {required double width, required double height}) {
    final dark = context.springIsDark;
    final radius = BorderRadius.circular(999);
    return SizedBox(
      width: width,
      height: height,
      child: Center(
        child: AnimatedScale(
          scale: _dragging ? 1.09 : 1,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ui.ImageFilter.compose(
                outer: const ColorFilter.matrix(<double>[
                  1.275, -0.250, -0.025, 0, 0, //
                  -0.075, 1.100, -0.025, 0, 0, //
                  -0.075, -0.250, 1.325, 0, 0, //
                  0, 0, 0, 1, 0, //
                ]),
                inner: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              ),
              child: Container(
                width: width - 6,
                height: height - 4,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: dark ? 0.08 : 0.14),
                  borderRadius: radius,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: dark ? 0.5 : 0.95),
                    width: 1.2,
                  ),
                ),
                child: Text(_valueText,
                    style: TextStyle(
                        color: context.springInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _track(BuildContext context, SpringPalette palette, double width) {
    const inset = 20.0;
    final f = _fraction;
    final thumbX = inset + (width - inset * 2) * f;
    switch (widget.style) {
      case SpringSliderStyle.aurora:
        return SizedBox(
          height: 48,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Positioned(
                left: inset,
                right: inset,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: context.springSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                width: (width - inset * 2) * f,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      palette.deep,
                      palette.primary,
                      palette.accent,
                    ]),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                          color: palette.primary.withValues(alpha: 0.45),
                          blurRadius: 12,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: thumbX - (_dragging ? 17 : 14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  width: _dragging ? 34 : 28,
                  height: _dragging ? 34 : 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: palette.primary, width: 3),
                    boxShadow: [
                      BoxShadow(
                          color: palette.primary.withValues(alpha: 0.5),
                          blurRadius: _dragging ? 20 : 10,
                          spreadRadius: _dragging ? 3 : 0),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle, color: palette.deep),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.ruler:
        final ticks = widget.divisions ?? 20;
        return SizedBox(
          height: 66,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: thumbX - 26,
                top: 0,
                child: Container(
                  width: 52,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_valueText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900)),
                ),
              ),
              Positioned(
                left: inset,
                right: inset,
                bottom: 8,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i <= ticks; i++)
                      Container(
                        width: 2.4,
                        height: i % 5 == 0 ? 20 : 11,
                        decoration: BoxDecoration(
                          color: i / ticks <= f
                              ? palette.primary
                              : context.springSubInk.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                left: thumbX - 8,
                bottom: 0,
                child: Container(
                  width: 16,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                          color: palette.deep.withValues(alpha: 0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: const Icon(Icons.drag_indicator_rounded,
                      size: 13, color: Colors.white),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.orb:
        final size = _dragging ? 54.0 : 46.0;
        return SizedBox(
          height: 62,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: inset,
                right: inset,
                top: 28,
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: context.springSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                top: 28,
                width: (width - inset * 2) * f,
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: (thumbX - size / 2).clamp(2.0, width - size - 2).toDouble(),
                top: (62 - size) / 2,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: palette.flood,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.65),
                        width: 1.6),
                  ),
                  child: Center(
                    child: Text(_valueText,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.wave:
        return SizedBox(
          height: 54,
          child: CustomPaint(
            size: Size(width, 54),
            painter: _WaveTrackPainter(
              f,
              palette.primary,
              palette.deep,
              context.springSubInk.withValues(alpha: 0.3),
            ),
          ),
        );
      case SpringSliderStyle.liquidGlass:
        return SizedBox(
          height: 56,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: inset,
                right: inset,
                top: 11,
                child: Container(
                  height: 34,
                  decoration: BoxDecoration(
                    color: context.springSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: context.springSubInk.withValues(alpha: 0.18)),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                width: (width - inset * 2) * f,
                top: 11,
                child: Container(
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: (thumbX - 34).clamp(2.0, width - 70).toDouble(),
                top: 4,
                child: _glassLensThumb(context, width: 68, height: 48),
              ),
            ],
          ),
        );
      case SpringSliderStyle.gooey:
        final gooW = _dragging ? 64.0 : 40.0;
        return SizedBox(
          height: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _baseTrack(context, width, 14),
              _fillTrack(palette, width, 14),
              Positioned(
                left: (thumbX - gooW / 2).clamp(2.0, width - gooW - 2).toDouble(),
                top: 9,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutBack,
                  width: gooW,
                  height: _dragging ? 30 : 34,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                          color: palette.primary.withValues(alpha: 0.5),
                          blurRadius: 14,
                          offset: const Offset(0, 5))
                    ],
                  ),
                  child: const Center(
                    child: Icon(Icons.swap_horiz_rounded,
                        size: 18, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.waveTide:
        return SizedBox(
          height: 62,
          child: CustomPaint(
            size: Size(width, 62),
            painter: _WaveTidePainter(
              f,
              palette.primary,
              palette.deep,
              context.springSurface,
            ),
          ),
        );
      case SpringSliderStyle.magneticSnap:
        return SizedBox(
          height: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _baseTrack(context, width, 8),
              _fillTrack(palette, width, 8),
              for (var i = 0; i <= 10; i++)
                Positioned(
                  left: inset + (width - inset * 2) * i / 10 - 3,
                  top: 21,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: (f * 10).round() == i ? 10 : 6,
                    height: (f * 10).round() == i ? 10 : 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i / 10 <= f
                          ? Colors.white
                          : context.springSubInk.withValues(alpha: 0.45),
                      border: Border.all(color: palette.primary, width: 1.4),
                    ),
                  ),
                ),
              _ringThumb(palette, thumbX, size: _dragging ? 36 : 30),
            ],
          ),
        );
      case SpringSliderStyle.neonGlow:
        return SizedBox(
          height: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _baseTrack(context, width, 6),
              _fillTrack(palette, width, 6, glow: true),
              Positioned(
                left: thumbX - 17,
                top: 7,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.springOpaqueCard,
                    border: Border.all(color: palette.primary, width: 2.6),
                    boxShadow: [
                      BoxShadow(
                          color: palette.primary.withValues(alpha: 0.85),
                          blurRadius: _dragging ? 26 : 16,
                          spreadRadius: _dragging ? 3 : 1)
                    ],
                  ),
                  child: Icon(Icons.bolt_rounded,
                      size: 17, color: palette.primary),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.bubblePop:
        final bubble = _dragging ? 54.0 : 40.0;
        return SizedBox(
          height: 104,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: (thumbX - bubble / 2).clamp(2.0, width - bubble - 2).toDouble(),
                top: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutBack,
                  width: bubble,
                  height: bubble,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: palette.flood,
                    boxShadow: [
                      BoxShadow(
                          color: palette.primary.withValues(alpha: 0.5),
                          blurRadius: 14,
                          offset: const Offset(0, 5))
                    ],
                  ),
                  child: Center(
                    child: Text(_valueText,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                right: inset,
                bottom: 22,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: context.springSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                width: (width - inset * 2) * f,
                bottom: 22,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: thumbX - 13,
                bottom: 14,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: palette.primary, width: 3),
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.rangeDual:
        final endX = inset + (width - inset * 2) * _endFraction;
        return SizedBox(
          height: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _baseTrack(context, width, 10),
              _fillTrack(palette, width, 10, from: f, to: _endFraction),
              _ringThumb(palette, thumbX,
                  size: _dragging && _activeThumb == 0 ? 36 : 30),
              _ringThumb(palette, endX,
                  size: _dragging && _activeThumb == 1 ? 36 : 30),
            ],
          ),
        );
      case SpringSliderStyle.verticalGlass:
        const height = 230.0;
        final thumbY = 26 + (height - 52) * (1 - f);
        return SizedBox(
          height: height,
          child: Center(
            child: SizedBox(
              width: 76,
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 11,
                    right: 11,
                    top: 8,
                    bottom: 8,
                    child: Container(
                      decoration: BoxDecoration(
                        color: context.springSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                            color:
                                context.springSubInk.withValues(alpha: 0.18)),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 11,
                    right: 11,
                    bottom: 8,
                    height: (height - 16) * f,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [palette.deep, palette.primary],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: (thumbY - 29).clamp(2.0, height - 60).toDouble(),
                    child: _glassLensThumb(context, width: 76, height: 58),
                  ),
                ],
              ),
            ),
          ),
        );
      case SpringSliderStyle.elasticRope:
        return SizedBox(
          height: 76,
          child: CustomPaint(
            size: Size(width, 76),
            painter: _ElasticRopePainter(
              fraction: f,
              primary: palette.primary,
              deep: palette.deep,
              inactive: context.springSubInk.withValues(alpha: 0.35),
              dragging: _dragging,
              valueText: _valueText,
            ),
          ),
        );
      case SpringSliderStyle.particleTrail:
        return SizedBox(
          height: 62,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: inset,
                right: inset,
                top: 27,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: context.springSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                top: 27,
                width: (width - inset * 2) * f,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _ParticleTrailPainter(
                    particles: List.of(_particles),
                    primary: palette.primary,
                    accent: palette.accent,
                  ),
                ),
              ),
              Positioned(
                left: (thumbX - 17).clamp(2.0, width - 36).toDouble(),
                top: 14,
                child: AnimatedScale(
                  scale: _dragging ? 1.18 : 1,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: palette.flood,
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.8),
                          width: 1.6),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded,
                        size: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.arcSlider:
        return SizedBox(
          height: 150,
          child: CustomPaint(
            size: Size(width, 150),
            painter: _ArcSliderPainter(
              fraction: f,
              primary: palette.primary,
              deep: palette.deep,
              inactive: context.springSubInk.withValues(alpha: 0.3),
              dragging: _dragging,
              valueText: _valueText,
              ink: context.springInk,
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.label!,
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.springInk)),
                Text(_valueText,
                    style: TextStyle(
                        fontWeight: FontWeight.w900, color: palette.deep)),
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final vertical =
                widget.style == SpringSliderStyle.verticalGlass;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => vertical
                  ? _updateVertical(d.localPosition.dy, 230)
                  : _update(d.localPosition.dx, width),
              onHorizontalDragStart: vertical
                  ? null
                  : (d) {
                      _update(d.localPosition.dx, width);
                      setState(() => _dragging = true);
                    },
              onHorizontalDragUpdate: vertical
                  ? null
                  : (d) => _update(d.localPosition.dx, width),
              onHorizontalDragEnd:
                  vertical ? null : (_) => setState(() => _dragging = false),
              onHorizontalDragCancel:
                  vertical ? null : () => setState(() => _dragging = false),
              onVerticalDragStart: vertical
                  ? (d) {
                      setState(() => _dragging = true);
                      _updateVertical(d.localPosition.dy, 230);
                    }
                  : null,
              onVerticalDragUpdate: vertical
                  ? (d) => _updateVertical(d.localPosition.dy, 230)
                  : null,
              onVerticalDragEnd:
                  vertical ? (_) => setState(() => _dragging = false) : null,
              onVerticalDragCancel:
                  vertical ? () => setState(() => _dragging = false) : null,
              child: _track(context, palette, width),
            );
          },
        ),
      ],
    );
  }
}



class _TrailParticle {
  const _TrailParticle({
    required this.fraction,
    required this.drift,
    required this.rise,
    required this.size,
    required this.born,
  });

  final double fraction;
  final double drift;
  final double rise;
  final double size;
  final DateTime born;
}

class _ParticleTrailPainter extends CustomPainter {
  _ParticleTrailPainter({
    required this.particles,
    required this.primary,
    required this.accent,
  });

  final List<_TrailParticle> particles;
  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 20.0;
    final now = DateTime.now();
    for (var i = 0; i < particles.length; i++) {
      final particle = particles[i];
      final age = now.difference(particle.born).inMilliseconds / 650;
      if (age < 0 || age > 1) continue;
      final eased = Curves.easeOutCubic.transform(age);
      final x = inset +
          (size.width - inset * 2) *
              (particle.fraction + particle.drift * eased)
                  .clamp(0.0, 1.0)
                  .toDouble();
      final y = 31 - particle.rise * eased;
      canvas.drawCircle(
        Offset(x, y),
        particle.size * (1 - age * 0.65),
        Paint()
          ..color = (i.isEven ? primary : accent)
              .withValues(alpha: (1 - age) * 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(_ParticleTrailPainter old) => true;
}

/// Sagging elastic-rope painter for [SpringSliderStyle.elasticRope].
class _ElasticRopePainter extends CustomPainter {
  _ElasticRopePainter({
    required this.fraction,
    required this.primary,
    required this.deep,
    required this.inactive,
    required this.dragging,
    required this.valueText,
  });

  final double fraction;
  final Color primary;
  final Color deep;
  final Color inactive;
  final bool dragging;
  final String valueText;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 24.0;
    final start = Offset(inset, 24);
    final end = Offset(size.width - inset, 24);
    final sag = dragging ? 38.0 : 24.0;
    final control = Offset(size.width / 2, 24 + sag * 2);
    Offset pointAt(double t) {
      final a = Offset.lerp(start, control, t)!;
      final b = Offset.lerp(control, end, t)!;
      return Offset.lerp(a, b, t)!;
    }

    Path rope(double from, double to) {
      final path = Path();
      for (var i = 0; i <= 48; i++) {
        final point = pointAt(from + (to - from) * i / 48);
        i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
      }
      return path;
    }

    for (final anchor in [start, end]) {
      canvas.drawCircle(anchor, 5, Paint()..color = inactive);
      canvas.drawCircle(anchor, 2.2, Paint()..color = Colors.white);
    }
    canvas.drawPath(
      rope(0, 1),
      Paint()
        ..color = inactive
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    if (fraction > 0) {
      canvas.drawPath(
        rope(0, fraction),
        Paint()
          ..shader = LinearGradient(colors: [deep, primary])
              .createShader(Offset.zero & size)
          ..strokeWidth = dragging ? 5 : 4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
    final thumb = pointAt(fraction);
    final radius = dragging ? 19.0 : 16.0;
    canvas.drawCircle(
      thumb,
      radius,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primary, deep],
        ).createShader(Rect.fromCircle(center: thumb, radius: radius)),
    );
    canvas.drawCircle(
      thumb,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke,
    );
    final text = TextPainter(
      text: TextSpan(
        text: valueText,
        style: const TextStyle(
            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, thumb - Offset(text.width / 2, text.height / 2));
  }

  @override
  bool shouldRepaint(_ElasticRopePainter old) =>
      old.fraction != fraction || old.dragging != dragging;
}

/// Semicircular arc painter for [SpringSliderStyle.arcSlider].
class _ArcSliderPainter extends CustomPainter {
  _ArcSliderPainter({
    required this.fraction,
    required this.primary,
    required this.deep,
    required this.inactive,
    required this.dragging,
    required this.valueText,
    required this.ink,
  });

  final double fraction;
  final Color primary;
  final Color deep;
  final Color inactive;
  final bool dragging;
  final String valueText;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width / 2 - 28, 104.0);
    final center = Offset(size.width / 2, 126);
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i <= 20; i++) {
      final angle = math.pi + math.pi * i / 20;
      final inner = center + Offset(math.cos(angle), math.sin(angle)) * (radius - (i % 5 == 0 ? 13 : 8));
      final outer = center + Offset(math.cos(angle), math.sin(angle)) * (radius - 3);
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = i / 20 <= fraction ? primary : inactive
          ..strokeWidth = i % 5 == 0 ? 2.4 : 1.6
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = inactive.withValues(alpha: 0.45)
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    if (fraction > 0) {
      canvas.drawArc(
        rect,
        math.pi,
        math.pi * fraction,
        false,
        Paint()
          ..shader = LinearGradient(colors: [deep, primary])
              .createShader(rect)
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
    final angle = math.pi + math.pi * fraction;
    final thumb = center + Offset(math.cos(angle), math.sin(angle)) * radius;
    final thumbRadius = dragging ? 19.0 : 16.0;
    canvas.drawCircle(thumb, thumbRadius, Paint()..color = Colors.white);
    canvas.drawCircle(
      thumb,
      thumbRadius,
      Paint()
        ..color = primary
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(thumb, 5, Paint()..color = deep);
    final text = TextPainter(
      text: TextSpan(
        text: valueText,
        style: TextStyle(color: ink, fontSize: 24, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, center - Offset(text.width / 2, 42));
  }

  @override
  bool shouldRepaint(_ArcSliderPainter old) =>
      old.fraction != fraction || old.dragging != dragging || old.ink != ink;
}

/// Filled tide-wave painter for [SpringSliderStyle.waveTide].
class _WaveTidePainter extends CustomPainter {
  _WaveTidePainter(this.fraction, this.primary, this.deep, this.surface);

  final double fraction;
  final Color primary;
  final Color deep;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 20.0;
    final trackWidth = size.width - inset * 2;
    final baseY = size.height - 12;
    Offset crest(double f) => Offset(
          inset + trackWidth * f,
          20 + math.sin(f * math.pi * 4) * 6,
        );
    final bg = Path()
      ..moveTo(inset, baseY)
      ..lineTo(inset + trackWidth, baseY)
      ..lineTo(inset + trackWidth, 26)
      ..lineTo(inset, 26)
      ..close();
    canvas.drawPath(bg, Paint()..color = surface);
    if (fraction > 0) {
      final tide = Path()..moveTo(inset, baseY);
      const steps = 64;
      for (var i = 0; i <= steps; i++) {
        final f = fraction * i / steps;
        final p = crest(f);
        tide.lineTo(p.dx, p.dy);
      }
      tide
        ..lineTo(inset + trackWidth * fraction, baseY)
        ..close();
      canvas.drawPath(
        tide,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [primary, deep],
          ).createShader(Offset.zero & size),
      );
    }
    final thumb = crest(fraction);
    canvas.drawCircle(
        thumb,
        15,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill);
    canvas.drawCircle(
        thumb,
        15,
        Paint()
          ..color = primary
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke);
    canvas.drawCircle(thumb, 5, Paint()..color = deep);
  }

  @override
  bool shouldRepaint(_WaveTidePainter old) =>
      old.fraction != fraction || old.primary != primary;
}

/// Sine-wave track painter for [SpringSliderStyle.wave].
class _WaveTrackPainter extends CustomPainter {
  _WaveTrackPainter(this.fraction, this.primary, this.deep, this.inactive);

  final double fraction;
  final Color primary;
  final Color deep;
  final Color inactive;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 20.0;
    final trackWidth = size.width - inset * 2;
    final amplitude = 3 + 8 * fraction;
    Offset pointAt(double f) {
      final x = inset + trackWidth * f;
      final y = size.height / 2 + math.sin(f * math.pi * 4) * amplitude;
      return Offset(x, y);
    }

    Path wavePath(double from, double to) {
      final path = Path();
      const steps = 64;
      for (var i = 0; i <= steps; i++) {
        final f = from + (to - from) * i / steps;
        final p = pointAt(f);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      return path;
    }

    canvas.drawPath(
        wavePath(0, 1),
        Paint()
          ..color = inactive
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke);
    if (fraction > 0) {
      canvas.drawPath(
          wavePath(0, fraction),
          Paint()
            ..shader = LinearGradient(colors: [deep, primary])
                .createShader(Offset.zero & size)
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke);
    }
    final thumb = pointAt(fraction);
    canvas.drawCircle(
        thumb,
        13,
        Paint()..color = primary.withValues(alpha: 0.25));
    canvas.drawCircle(thumb, 10, Paint()..color = Colors.white);
    canvas.drawCircle(
        thumb,
        10,
        Paint()
          ..color = primary
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke);
    canvas.drawCircle(thumb, 3.4, Paint()..color = deep);
  }

  @override
  bool shouldRepaint(_WaveTrackPainter old) =>
      old.fraction != fraction || old.primary != primary;
}


/// Real emoji glyph with a unique morph: it flips, bounces and wiggles
/// into place, full colour when active and softly greyed when not.
class _EmojiGlyph extends StatelessWidget {
  const _EmojiGlyph({super.key, required this.emoji, required this.size,
      this.active = true, this.picked = false, this.index = 0});
  final String emoji;
  final double size;
  final bool active;
  final bool picked;
  final int index;

  @override
  Widget build(BuildContext context) {
    final glyph = Text(emoji,
        style: TextStyle(fontSize: size, height: 1.0));
    final coloured = active
        ? glyph
        : ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              0.33, 0.59, 0.11, 0, 0,
              0.33, 0.59, 0.11, 0, 0,
              0.33, 0.59, 0.11, 0, 0,
              0, 0, 0, 0.45, 0,
            ]),
            child: glyph);
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('emoji-$emoji-$active-$picked'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 640 + index * 60),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        final c = t.clamp(0.0, 1.0);
        final bounce = math.sin(c * math.pi);
        final wiggle = math.sin(c * math.pi * 3) * (1 - c);
        return Transform.translate(
          offset: Offset(0, picked ? -10 * bounce : -4 * bounce),
          child: Transform.rotate(
            angle: (picked ? 0.22 : 0.10) * wiggle,
            child: Transform.scale(
              scale: (picked ? 0.72 : 0.88) +
                  (picked ? 0.40 : 0.12) * c +
                  0.10 * bounce,
              child: child,
            ),
          ),
        );
      },
      child: coloured,
    );
  }
}

/// One real-emoji rating step on a glass disc, with a mini-emoji burst
/// when it becomes the picked step.
class _EmojiRatingStep extends StatelessWidget {
  const _EmojiRatingStep({required this.emoji, required this.active,
      required this.picked, required this.index, required this.palette,
      this.size = 36});
  final String emoji;
  final bool active;
  final bool picked;
  final int index;
  final SpringPalette palette;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(alignment: Alignment.center, clipBehavior: Clip.none,
        children: [
      AnimatedContainer(
        duration: Duration(milliseconds: 380 + index * 55),
        curve: Curves.easeOutCubic,
        width: size + 12, height: size + 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: picked
              ? palette.primary.withValues(alpha: 0.20)
              : active
                  ? palette.primary.withValues(alpha: 0.12)
                  : context.springCard,
          border: Border.all(
              color: picked
                  ? palette.primary.withValues(alpha: 0.75)
                  : active
                      ? palette.primary.withValues(alpha: 0.42)
                      : context.springSubInk.withValues(alpha: 0.14),
              width: picked ? 1.8 : 1.2),
          boxShadow: picked
              ? [BoxShadow(color: palette.primary.withValues(alpha: 0.34),
                  blurRadius: 18, offset: const Offset(0, 7))]
              : null,
        ),
      ),
      if (picked)
        for (var k = 0; k < 5; k++)
          TweenAnimationBuilder<double>(
            key: ValueKey<String>('emoji-burst-$index-$k'),
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 780 + k * 60),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) {
              final a = -math.pi / 2 + (k - 2) * 0.55;
              return Transform.translate(
                offset: Offset(math.cos(a) * 34 * t,
                    math.sin(a) * 34 * t - 8 * t),
                child: Opacity(
                  opacity: (1 - t).clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: t * (k.isEven ? 1.6 : -1.6),
                    child: Text(emoji,
                        style: const TextStyle(fontSize: 13, height: 1.0)),
                  ),
                ),
              );
            },
          ),
      _EmojiGlyph(emoji: emoji, size: size, active: active,
          picked: picked, index: index),
    ]);
  }
}

/// Clips a star to its left [fraction], so a half star fills from the
/// left edge exactly (never the right half).
class _LeftFractionClipper extends CustomClipper<Rect> {
  const _LeftFractionClipper(this.fraction);
  final double fraction;
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction.clamp(0.0, 1.0), size.height);
  @override
  bool shouldReclip(_LeftFractionClipper old) => old.fraction != fraction;
}

// ---------------------------------------------------------------------------
// Rating
// ---------------------------------------------------------------------------

/// Visual style for [SpringRating].
enum SpringRatingStyle {
  /// Hearts pop and fill in sequence.
  hearts,

  /// Mood faces from very dissatisfied to very satisfied.
  moodFaces,

  /// Signal bars of growing height light up.
  signalBars,

  /// Rotated gem diamonds sparkle when active.
  gems,

  /// A clear glass lens slides over the stars, magnifying the pick.
  glassLens,

  /// Liquid rises inside each star outline like a filling glass.
  liquidFillStars,

  /// Stars sit on an arc; a satellite dot orbits the active ones.
  orbitStars,

  /// Stars stretch and bridge like goo before snapping round.
  gooeyStars,

  /// Confetti bursts over the stars as the rating lands.
  confettiRating,

  /// Mood faces morph: the picked face grows, the rest shrink back.
  emojiMorph,
  /// Stars bounce in sequence with squash.
  starBounce,

  /// Stars with animated score pill.
  scorePill,

  /// Mood gauge arc fills.
  moodGauge,

  /// Score flies to badge.
  scoreFly,

  /// Stars plus selectable tags.
  ratingTags,

  /// Score wheel rolls.
  scoreWheel,

  /// Half-star precision fill.
  halfStars,

  /// Mood slider faces.
  moodSlider,

  /// Review distribution bars.
  reviewBars,

  /// Stars morph to thanks check.
  thanksMorph,
}

/// A controlled rating selector with ten premium styles.
///
/// Real-use API: [value] from 0 to [count], [onChanged], optional
/// [labels] shown under the row and [color]. Tap or slide across.
///
/// ```dart
/// SpringRating(
///   value: rating,
///   style: SpringRatingStyle.hearts,
///   onChanged: (v) => setState(() => rating = v),
/// )
/// ```
class SpringRating extends StatelessWidget {
  /// Creates a rating selector.
  const SpringRating({
    super.key,
    required this.value,
    required this.onChanged,
    this.count = 5,
    this.style = SpringRatingStyle.hearts,
    this.color,
    this.labels,
  });

  /// Current rating, 0 (none) to [count].
  final int value;

  /// Called with the picked rating, 1 to [count].
  final ValueChanged<int> onChanged;

  /// Number of steps.
  final int count;

  /// Visual style.
  final SpringRatingStyle style;

  /// Recolors active steps; null uses the active palette.
  final Color? color;

  /// Optional per-step labels; the active one shows under the row.
  final List<String>? labels;

  static const _faces = ['😖', '😕', '😐', '🙂', '😍'];

  void _pickAt(double dx, double width) {
    final picked = (dx / (width / count)).ceil().clamp(1, count);
    if (picked != value) {
      HapticFeedback.selectionClick();
      onChanged(picked);
    }
  }

  Widget _step(BuildContext context, int index, SpringPalette palette) {
    final active = index < value;
    final inactive = context.springSubInk.withValues(alpha: 0.35);
    switch (style) {
      case SpringRatingStyle.hearts:
        return _RatingStep(active: active, index: index, palette: palette,
            icon: active ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 36);
      case SpringRatingStyle.moodFaces:
        return _EmojiRatingStep(
            emoji: _faces[(index * (_faces.length - 1) / math.max(1, count - 1)).round().clamp(0, _faces.length - 1)],
            active: active, picked: index == value - 1,
            index: index, palette: palette, size: 34);
      case SpringRatingStyle.signalBars:
        return TweenAnimationBuilder<double>(
          key: ValueKey<bool>(active),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 560 + index * 70),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -4 * math.sin(t * math.pi) : 0),
            child: Transform.scale(scale: active ? 0.8 + 0.2 * t : 1, child: child),
          ),
          child: AnimatedContainer(
            duration: Duration(milliseconds: 420 + index * 70), curve: Curves.easeOutCubic,
            width: 34, height: 16.0 + index * 10,
            decoration: BoxDecoration(
              gradient: active ? palette.flood : null,
              color: active ? null : context.springSurface,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: active ? Colors.white.withValues(alpha: 0.5) : inactive),
              boxShadow: active ? [BoxShadow(color: palette.primary.withValues(alpha: 0.38), blurRadius: 14, offset: const Offset(0, 6))] : null,
            ),
            child: active ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
          ),
        );

      case SpringRatingStyle.glassLens:
        return _RatingStep(active: active, index: index, palette: palette,
            icon: active ? Icons.star_rounded : Icons.star_outline_rounded,
            size: index == value - 1 ? 44 : 36, disc: false);
      case SpringRatingStyle.liquidFillStars:
        return TweenAnimationBuilder<double>(
          key: ValueKey<bool>(active),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 640 + index * 80),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Transform.scale(
              scale: active ? 0.9 + 0.1 * t + math.sin(t * math.pi) * 0.08 : 1,
              child: child),
          child: Stack(alignment: Alignment.center, children: [
            Icon(Icons.star_outline_rounded, size: 42,
                color: context.springSubInk.withValues(alpha: 0.4)),
            if (active)
              TweenAnimationBuilder<double>(
                key: ValueKey<String>('fill-$index'),
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 640 + index * 80),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) => ClipRect(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    widthFactor: 1,
                    heightFactor: t.clamp(0.02, 1.0),
                    child: ShaderMask(
                      shaderCallback: (b) => palette.flood.createShader(b),
                      child: const Icon(Icons.star_rounded,
                          size: 42, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ]),
        );
      case SpringRatingStyle.orbitStars:
        final arcY = -16 * math.sin(math.pi * index / math.max(1, count - 1));
        return Transform.translate(
          offset: Offset(0, arcY),
          child: Stack(alignment: Alignment.center, clipBehavior: Clip.none,
              children: [
            _RatingStep(active: active, index: index, palette: palette,
                icon: active ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 36),
            if (active)
              TweenAnimationBuilder<double>(
                key: ValueKey<String>('orbit-$index'),
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 1100 + index * 120),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) {
                  final a = t * math.pi * 2 + index;
                  return Transform.translate(
                    offset: Offset(math.cos(a) * 27, math.sin(a) * 12),
                    child: Container(width: 7, height: 7,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle, color: palette.primary)),
                  );
                },
              ),
          ]),
        );
      case SpringRatingStyle.gooeyStars:
        return TweenAnimationBuilder<double>(
          key: ValueKey<bool>(active),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 620 + index * 70),
          curve: Curves.easeOutBack,
          builder: (context, t, child) {
            final stretch = active ? math.sin(t.clamp(0.0, 1.0) * math.pi) : 0.0;
            return Transform.scale(
                scaleX: 1 + 0.5 * stretch,
                scaleY: 1 - 0.2 * stretch,
                child: child);
          },
          child: Stack(alignment: Alignment.center, clipBehavior: Clip.none,
              children: [
            if (active && index < value - 1)
              Transform.translate(
                offset: const Offset(29, 0),
                child: Container(width: 20, height: 12,
                    decoration: BoxDecoration(
                        gradient: palette.flood,
                        borderRadius: BorderRadius.circular(999))),
              ),
            active
                ? ShaderMask(
                    shaderCallback: (b) => palette.flood.createShader(b),
                    child: const Icon(Icons.star_rounded,
                        size: 40, color: Colors.white))
                : Icon(Icons.star_outline_rounded, size: 40,
                    color: context.springSubInk.withValues(alpha: 0.38)),
          ]),
        );
      case SpringRatingStyle.confettiRating:
        return Stack(alignment: Alignment.center, clipBehavior: Clip.none,
            children: [
          _RatingStep(active: active, index: index, palette: palette,
              icon: active ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 38),
          if (active)
            for (var k = 0; k < 10; k++)
              TweenAnimationBuilder<double>(
                key: ValueKey<String>('confetti-$index-$k'),
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 900 + index * 80),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) {
                  final a = -math.pi / 2 + (k - 4.5) * 0.32;
                  final dx = math.cos(a) * 34 * t;
                  final dy = math.sin(a) * 40 * t + 46 * t * t;
                  return Transform.translate(
                    offset: Offset(dx, dy),
                    child: Transform.rotate(
                      angle: t * (k.isEven ? 4.0 : -4.0),
                      child: Opacity(
                        opacity: (1 - t).clamp(0.0, 1.0),
                        child: Container(
                          width: k % 3 == 0 ? 5 : 8, height: 4,
                          decoration: BoxDecoration(
                            color: [palette.primary, palette.deep, palette.accent][k % 3],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
        ]);
      case SpringRatingStyle.emojiMorph:
        final picked = index == value - 1;
        return AnimatedScale(
          duration: const Duration(milliseconds: 460),
          curve: Curves.easeOutBack,
          scale: picked ? 1.12 : (active ? 0.97 : 0.84),
          child: _EmojiRatingStep(
              emoji: _faces[(index * (_faces.length - 1) / math.max(1, count - 1)).round().clamp(0, _faces.length - 1)],
              active: active, picked: picked,
              index: index, palette: palette, size: picked ? 38 : 34),
        );
      case SpringRatingStyle.starBounce:
      case SpringRatingStyle.scorePill:
      case SpringRatingStyle.moodGauge:
      case SpringRatingStyle.scoreFly:
      case SpringRatingStyle.ratingTags:
      case SpringRatingStyle.scoreWheel:
        // Whole-layout reel styles are dispatched to _ReelRating in build().
        return const SizedBox.shrink();
      case SpringRatingStyle.halfStars:
        return TweenAnimationBuilder<double>(
          key: ValueKey<String>('halfStars-$index-$active'),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 620 + index * 80),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -10 * math.sin(t.clamp(0.0,1.0) * math.pi) : 0),
            child: Transform.scale(scale: active ? 0.85 + 0.25 * t.clamp(0.0,1.0) : 0.92, child: child)),
          child: _RatingStep(active: active, index: index, palette: palette,
              icon: active ? Icons.star_rounded : Icons.star_outline_rounded, size: 38),
        );
      case SpringRatingStyle.moodSlider:
        return TweenAnimationBuilder<double>(
          key: ValueKey<String>('moodSlider-$index-$active'),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 620 + index * 80),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -10 * math.sin(t.clamp(0.0,1.0) * math.pi) : 0),
            child: Transform.scale(scale: active ? 0.85 + 0.25 * t.clamp(0.0,1.0) : 0.92, child: child)),
          child: _RatingStep(active: active, index: index, palette: palette,
              icon: active ? Icons.star_rounded : Icons.star_outline_rounded, size: 38),
        );
      case SpringRatingStyle.reviewBars:
        return TweenAnimationBuilder<double>(
          key: ValueKey<String>('reviewBars-$index-$active'),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 620 + index * 80),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -10 * math.sin(t.clamp(0.0,1.0) * math.pi) : 0),
            child: Transform.scale(scale: active ? 0.85 + 0.25 * t.clamp(0.0,1.0) : 0.92, child: child)),
          child: _RatingStep(active: active, index: index, palette: palette,
              icon: active ? Icons.star_rounded : Icons.star_outline_rounded, size: 38),
        );
      case SpringRatingStyle.thanksMorph:
        return TweenAnimationBuilder<double>(
          key: ValueKey<String>('thanksMorph-$index-$active'),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 620 + index * 80),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -10 * math.sin(t.clamp(0.0,1.0) * math.pi) : 0),
            child: Transform.scale(scale: active ? 0.85 + 0.25 * t.clamp(0.0,1.0) : 0.92, child: child)),
          child: _RatingStep(active: active, index: index, palette: palette,
              icon: active ? Icons.star_rounded : Icons.star_outline_rounded, size: 38),
        );
      case SpringRatingStyle.gems:
        return TweenAnimationBuilder<double>(
          key: ValueKey<bool>(active),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 640 + index * 70),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -6 * math.sin(t * math.pi) : 0),
            child: Transform.rotate(angle: active ? (1 - t) * 0.6 : 0, child: child),
          ),
          child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
            if (active)
              for (var k = 0; k < 6; k++)
                TweenAnimationBuilder<double>(
                  key: ValueKey<String>('gem-$index-$k'),
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 640 + index * 70),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, _) {
                    final a = k * math.pi / 3;
                    return Transform.translate(
                      offset: Offset(math.cos(a) * (12 + 16 * t), math.sin(a) * (12 + 16 * t)),
                      child: Opacity(opacity: (1 - t) * 0.9, child: Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: palette.primary))),
                    );
                  },
                ),
            Transform.rotate(
              angle: math.pi / 4,
              child: AnimatedContainer(
                duration: Duration(milliseconds: 420 + index * 70), curve: Curves.easeOutCubic,
                width: 30, height: 30,
                decoration: BoxDecoration(
                  gradient: active ? palette.flood : null,
                  color: active ? null : context.springSurface,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: active ? Colors.white.withValues(alpha: 0.55) : inactive, width: 1.6),
                  boxShadow: active ? [BoxShadow(color: palette.primary.withValues(alpha: 0.42), blurRadius: 16, offset: const Offset(0, 6))] : null,
                ),
                child: active ? Center(child: Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white))) : null,
              ),
            ),
          ]),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    if (style.index >= SpringRatingStyle.starBounce.index) {
      return _ReelRating(value: value, onChanged: onChanged,
          style: style, palette: palette);
    }
    final label = labels != null && value >= 1 && value <= labels!.length
        ? labels![value - 1]
        : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = math.min(constraints.maxWidth, count * 64.0);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _pickAt(d.localPosition.dx, width),
              onHorizontalDragUpdate: (d) =>
                  _pickAt(d.localPosition.dx, width),
              child: SizedBox(
                width: width,
                height: style == SpringRatingStyle.signalBars
                    ? 72
                    : (style == SpringRatingStyle.orbitStars ||
                            style == SpringRatingStyle.confettiRating)
                        ? 90
                        : 68,
                child: Stack(clipBehavior: Clip.none, children: [
                  Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment:
                      style == SpringRatingStyle.signalBars
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.center,
                  children: [
                    for (var i = 0; i < count; i++)
                      Expanded(child: Align(alignment: style == SpringRatingStyle.signalBars ? Alignment.bottomCenter : Alignment.center, child: _step(context, i, palette))),
                  ],
                  ),
                  if (style == SpringRatingStyle.glassLens && value > 0)
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 460),
                      curve: Curves.easeOutCubic,
                      left: (width / count) * (value - 0.5) - 33,
                      top: 1,
                      child: IgnorePointer(
                        child: Container(
                          width: 66, height: 66,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(
                                alpha: context.springIsDark ? 0.05 : 0.10),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.85),
                                width: 1.4),
                          ),
                          child: Center(
                            child: ShaderMask(
                              shaderCallback: (b) => palette.flood.createShader(b),
                              child: const Icon(Icons.star_rounded,
                                  size: 52, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            );
          },
        ),
        if (label != null) ...[
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                        begin: const Offset(0, 0.4), end: Offset.zero)
                    .animate(animation),
                child: child,
              ),
            ),
            child: Text(label,
                key: ValueKey<String>(label),
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: context.springInk)),
          ),
        ],
      ],
    );
  }
}

// --- Reel rating mechanics (demos 14-23): each style is a whole layout ---
class _ReelRating extends StatefulWidget {
  const _ReelRating({required this.value, required this.onChanged,
      required this.style, required this.palette});
  final int value;
  final ValueChanged<int> onChanged;
  final SpringRatingStyle style;
  final SpringPalette palette;
  @override
  State<_ReelRating> createState() => _ReelRatingState();
}

class _ReelRatingState extends State<_ReelRating> {
  final Set<String> _tags = {};
  double _half = 3.5;
  static const _moods = ['Awful', 'Bad', 'Okay', 'Good', 'Love it!'];
  static const _faces = ['😖', '😕', '😐', '🙂', '😍'];
  int get v => widget.value.clamp(0, 5);
  SpringPalette get pal => widget.palette;
  void pick(int n) {
    if (n != v) { HapticFeedback.selectionClick(); widget.onChanged(n.clamp(1, 5)); }
  }
  Widget starIcon(bool active, double size) => active
      ? ShaderMask(shaderCallback: (b) => pal.flood.createShader(b),
          child: Icon(Icons.star_rounded, size: size, color: Colors.white))
      : Icon(Icons.star_outline_rounded, size: size,
          color: context.springSubInk.withValues(alpha: 0.38));
  Widget starsRow({double size = 40, double gap = 10}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++) ...[
          if (i > 1) SizedBox(width: gap),
          GestureDetector(onTap: () => pick(i), child: starIcon(i <= v, size)),
        ],
      ]);
  static const _gold = Color(0xFFFFC94D);
  static const _card = Color(0xFF171423);
  Widget goldStar(bool active, double size) => Icon(
      active ? Icons.star_rounded : Icons.star_outline_rounded, size: size,
      color: active ? _gold : const Color(0xFF8E8AA8),
      shadows: active ? const [Shadow(color: Color(0x66FFC94D), blurRadius: 14)] : null);
  Widget darkCard(Widget child, {double width = 330}) => Container(
      width: width, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF2A2540))),
      child: child);
  Widget caption(String text) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Text(text, key: ValueKey<String>(text),
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900,
              color: context.springInk)));

  @override
  Widget build(BuildContext context) {
    switch (widget.style) {
      case SpringRatingStyle.starBounce:
        const words = ['Awful', 'Bad', 'Okay', 'Good', 'Amazing!'];
        return darkCard(Column(mainAxisSize: MainAxisSize.min, children: [
          Text(v == 0 ? 'Tap to rate' : words[v - 1],
              style: const TextStyle(color: _gold, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            for (var i = 1; i <= 5; i++)
              GestureDetector(onTap: () => pick(i),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey<String>('bounce-$i-${i <= v}-$v'),
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 620 + i * 110),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, child) {
                    final hop = i <= v ? math.sin(t * math.pi) : 0.0;
                    final spin = i == 5 && v == 5 ? (1 - t) * 6.28 : 0.0;
                    return Transform.translate(offset: Offset(0, -16 * hop),
                      child: Transform.rotate(angle: spin,
                        child: Transform.scale(scale: 1 + 0.22 * hop, child: child)));
                  },
                  child: goldStar(i <= v, 42))),
          ]),
        ]));
      case SpringRatingStyle.scorePill:
        // Reel: 0-10 number cells, sliding pill, mood bubble, Not/Very likely.
        final score = v * 2;
        const pillColors = [Color(0xFFEF4444), Color(0xFFF97316), Color(0xFFFACC15), Color(0xFF22C55E), Color(0xFF2EE6A8)];
        return darkCard(LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth; final cell = (w - 40) / 11;
          void setScore(double dx) => pick(((dx / w * 10).round() / 2).ceil().clamp(1, 5).toInt());
          return GestureDetector(
            onTapDown: (d) => setScore(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => setScore(d.localPosition.dx),
            child: SizedBox(height: 96, child: Stack(children: [
              Positioned(right: 0, top: 0, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFF241F3D),
                    borderRadius: BorderRadius.circular(999)),
                child: Text(v == 0 ? 'Rate' : '${_moods[v - 1]}',
                    style: TextStyle(color: v == 0 ? Colors.white70 : pillColors[v - 1],
                        fontSize: 11, fontWeight: FontWeight.w800)))),
              for (var n = 0; n <= 10; n++)
                Positioned(left: n * (cell + 4), top: 34, child: Container(
                  width: cell, height: 30, alignment: Alignment.center,
                  decoration: BoxDecoration(color: const Color(0xFF241F3D),
                      borderRadius: BorderRadius.circular(7)),
                  child: Text('$n', style: const TextStyle(color: Color(0xFFB9B4D6),
                      fontSize: 11, fontWeight: FontWeight.w700)))),
              AnimatedPositioned(duration: const Duration(milliseconds: 560),
                curve: Curves.easeOutBack, top: 31,
                left: (score * (cell + 4) - 3).clamp(0.0, w - cell - 6),
                child: Container(width: cell + 6, height: 36, alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: v == 0 ? const Color(0xFF3A3460) : pillColors[v - 1],
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: [BoxShadow(color: (v == 0 ? Colors.transparent : pillColors[v - 1]).withValues(alpha: 0.55), blurRadius: 16)]),
                  child: Text('$score', style: const TextStyle(color: Color(0xFF10101C),
                      fontSize: 13, fontWeight: FontWeight.w900)))),
              const Positioned(left: 0, bottom: 0, child: Text('Not likely',
                  style: TextStyle(color: Color(0xFF8E8AA8), fontSize: 10))),
              const Positioned(right: 0, bottom: 0, child: Text('Very likely',
                  style: TextStyle(color: Color(0xFF8E8AA8), fontSize: 10))),
            ])));
        }));
      case SpringRatingStyle.moodGauge:
        return darkCard(Row(children: [
          Expanded(child: GestureDetector(
            onTapDown: (d) => pick((d.localPosition.dx / 190 * 5).ceil()),
            onHorizontalDragUpdate: (d) => pick((d.localPosition.dx / 190 * 5).ceil()),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: v / 5), duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) => SizedBox(width: 190, height: 118,
                child: Stack(alignment: Alignment.bottomCenter, children: [
                  CustomPaint(size: const Size(190, 118), painter: _GaugePainter(t, pal, const Color(0xFF241F3D))),
                  Positioned(bottom: 14, child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    child: _EmojiGlyph(key: ValueKey<int>(v),
                        emoji: _faces[(v - 1).clamp(0, 4)], size: 40, active: v > 0, picked: v > 0))),
                ]))))),
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(v == 0 ? 'Drag' : _moods[v - 1],
                style: const TextStyle(color: _gold, fontSize: 16, fontWeight: FontWeight.w900)),
            const Text('Your mood', style: TextStyle(color: Color(0xFF8E8AA8), fontSize: 11)),
          ]),
        ]));
      case SpringRatingStyle.scoreFly:
        final avg = v == 5 ? '4.3' : '4.2';
        return darkCard(SizedBox(height: 128, child: Stack(children: [
          Positioned(left: 0, right: 0, top: 0, child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: const Color(0xFF201B36),
                borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Container(width: 28, height: 28, alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFF6D5DF6),
                    borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.coffee_rounded, size: 16, color: Colors.white)),
              const SizedBox(width: 8),
              const Text('Ceramic Mug', style: TextStyle(color: Colors.white,
                  fontSize: 13, fontWeight: FontWeight.w800)),
              const Spacer(),
              goldStar(true, 16), const SizedBox(width: 4),
              AnimatedSwitcher(duration: const Duration(milliseconds: 450),
                transitionBuilder: (child, a) => SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0, 0.7), end: Offset.zero).animate(a),
                    child: FadeTransition(opacity: a, child: child)),
                child: Text(avg, key: ValueKey<String>(avg),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900))),
              const SizedBox(width: 6),
              const Text('(129)', style: TextStyle(color: Color(0xFF8E8AA8), fontSize: 11)),
            ]))),
          const Positioned(left: 0, bottom: 18, child: Text('Rate it',
              style: TextStyle(color: Color(0xFFB9B4D6), fontSize: 12))),
          Positioned(right: 0, bottom: 4, child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 1; i <= 5; i++) ...[
              if (i > 1) const SizedBox(width: 8),
              GestureDetector(onTap: () => pick(i), child: goldStar(i <= v, 34)),
            ]],
          )),
          if (v > 0)
            TweenAnimationBuilder<double>(
              key: ValueKey<int>(v), tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 780), curve: Curves.easeOutCubic,
              builder: (context, t, _) {
                final sx = 92.0 + (v - 1) * 42, sy = 88.0;
                final x = sx + (238 - sx) * t;
                final y = sy + (12 - sy) * t - math.sin(t * math.pi) * 30;
                return Positioned(left: x, top: y,
                  child: Opacity(opacity: (1 - t * t).clamp(0.0, 1.0),
                    child: Transform.scale(scale: 1 - 0.6 * t, child: goldStar(true, 30))));
              }),
        ])));
      case SpringRatingStyle.ratingTags:
        const tags = ['Fast', 'Friendly', 'Clean', 'Tasty'];
        return darkCard(Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++) ...[
              if (i > 1) const SizedBox(width: 10),
              GestureDetector(onTap: () => pick(i), child: goldStar(i <= v, 32)),
            ]],
          ),
          const SizedBox(height: 10),
          const Text('What went well?', style: TextStyle(color: Color(0xFFB9B4D6), fontSize: 12)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
            for (var i = 0; i < tags.length; i++)
              TweenAnimationBuilder<double>(
                key: ValueKey<String>('tag-$v-$i'), tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 420 + i * 80), curve: Curves.easeOutBack,
                builder: (context, t, child) => Transform.scale(
                    scale: t.clamp(0.0, 1.0), child: Opacity(opacity: t.clamp(0.0, 1.0), child: child)),
                child: GestureDetector(
                  onTap: () => setState(() =>
                      _tags.contains(tags[i]) ? _tags.remove(tags[i]) : _tags.add(tags[i])),
                  child: AnimatedContainer(duration: const Duration(milliseconds: 280),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(999),
                      gradient: _tags.contains(tags[i])
                          ? const LinearGradient(colors: [Color(0xFF38BDF8), Color(0xFF2563EB)]) : null,
                      color: _tags.contains(tags[i]) ? null : const Color(0xFF241F3D),
                      border: Border.all(color: const Color(0xFF3A3460))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (_tags.contains(tags[i])) ...[
                        const Icon(Icons.check_rounded, size: 14, color: Colors.white),
                        const SizedBox(width: 4)],
                      Text(tags[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800,
                          color: _tags.contains(tags[i]) ? Colors.white : const Color(0xFFB9B4D6))),
                    ])))),
          ]),
        ]));
      case SpringRatingStyle.scoreWheel:
        final score = v == 0 ? 3 : (v == 5 ? 9 : v * 2 - 1);
        final word = score <= 3 ? 'Poor' : score <= 5 ? 'Okay' : score <= 7 ? 'Good' : 'Great!';
        return darkCard(GestureDetector(
          onVerticalDragUpdate: (d) {
            if (d.delta.dy < -4) pick(v + 1);
            if (d.delta.dy > 4) pick(v - 1);
          },
          child: Row(children: [
            SizedBox(width: 130, height: 150, child: Stack(alignment: Alignment.center, children: [
              Container(width: 96, height: 46,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
                    color: const Color(0xFF201B36),
                    border: Border.all(color: const Color(0xFF2EE6A8), width: 1.4))),
              Column(mainAxisSize: MainAxisSize.min, children: [
                for (var d = -2; d <= 2; d++)
                  Transform(
                    transform: Matrix4.identity()..setEntry(3, 2, 0.004)..rotateX(d * 0.5),
                    alignment: Alignment.center,
                    child: Opacity(opacity: d == 0 ? 1 : 0.4 - d.abs() * 0.12,
                      child: Text('${(score + d).clamp(0, 10)}',
                          style: TextStyle(fontSize: d == 0 ? 30 : 20,
                              fontWeight: FontWeight.w900, height: 1.25,
                              color: d == 0 ? Colors.white : const Color(0xFF8E8AA8))))),
              ]),
            ])),
            const SizedBox(width: 18),
            Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(word, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900,
                  color: score <= 3 ? const Color(0xFFF472B6) : const Color(0xFF2EE6A8))),
              const Text('out of 10', style: TextStyle(color: Color(0xFF8E8AA8), fontSize: 11)),
            ]),
          ])));
      case SpringRatingStyle.halfStars:
        return Column(mainAxisSize: MainAxisSize.min, children: [
          LayoutBuilder(builder: (context, c) {
            final w = math.min(c.maxWidth, 300.0);
            void setHalf(double dx) {
              final n = ((dx / w * 5) * 2).ceil() / 2;
              setState(() => _half = n.clamp(0.5, 5.0));
              pick(n.ceil());
            }
            return GestureDetector(
              onTapDown: (d) => setHalf(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => setHalf(d.localPosition.dx),
              child: SizedBox(width: w, height: 56, child: Row(children: [
                for (var i = 1; i <= 5; i++)
                  Expanded(child: Stack(alignment: Alignment.center, children: [
                    Icon(Icons.star_outline_rounded, size: 44,
                        color: context.springSubInk.withValues(alpha: 0.38)),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: (_half - (i - 1)).clamp(0.0, 1.0)),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => SizedBox(
                        width: 44, height: 44,
                        child: ClipRect(
                          clipper: _LeftFractionClipper(t),
                          child: ShaderMask(
                            shaderCallback: (b) => pal.flood.createShader(b),
                            child: const Icon(Icons.star_rounded, size: 44,
                                color: Colors.white))))),
                  ])),
              ])));
          }),
          caption('${_half.toStringAsFixed(1)} / 5'),
        ]);
      case SpringRatingStyle.moodSlider:
        return LayoutBuilder(builder: (context, c) {
          final w = math.min(c.maxWidth, 320.0);
          return Column(mainAxisSize: MainAxisSize.min, children: [
            GestureDetector(
              onTapDown: (d) => pick((d.localPosition.dx / w * 5).ceil()),
              onHorizontalDragUpdate: (d) => pick((d.localPosition.dx / w * 5).ceil()),
              child: SizedBox(width: w, height: 72, child: Stack(children: [
                Positioned(top: 30, left: 0, right: 0, child: Container(height: 12,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(colors: [
                      const Color(0xFFE5484D), const Color(0xFFF59E0B), pal.primary])))),
                AnimatedPositioned(duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutBack,
                  left: (w * (v == 0 ? 0.5 : v - 0.5) / 5 - 28).clamp(0.0, w - 56),
                  top: 8,
                  child: Container(width: 56, height: 56,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                      color: context.springCard,
                      border: Border.all(color: pal.primary, width: 1.6)),
                    child: Center(child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 480),
                      transitionBuilder: (child, animation) =>
                          FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.3, end: 1)
                              .animate(CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutBack)),
                          child: RotationTransition(
                            turns: Tween<double>(begin: 0.14, end: 0)
                                .animate(animation),
                            child: child))),
                      child: _EmojiGlyph(
                          key: ValueKey<int>(v),
                          emoji: _faces[(v - 1).clamp(0, 4)], size: 32,
                          active: v > 0, picked: v > 0))))),
              ]))),
            caption(v == 0 ? 'Slide your mood' : _moods[v - 1]),
          ]);
        });
      case SpringRatingStyle.reviewBars:
        const dist = [0.72, 0.18, 0.06, 0.03, 0.01];
        return SizedBox(width: 320, child: Row(children: [
          Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
              key: ValueKey<int>(v), tween: Tween(begin: 0, end: 3.6 + v * 0.24),
              duration: const Duration(milliseconds: 800), curve: Curves.easeOutCubic,
              builder: (context, t, _) => Text(t.toStringAsFixed(1),
                style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900,
                    color: context.springInk))),
            starsRow(size: 18, gap: 3),
          ]),
          const SizedBox(width: 18),
          Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < 5; i++) ...[
              if (i > 0) const SizedBox(height: 7),
              Row(children: [
                Text('${5 - i}', style: TextStyle(fontWeight: FontWeight.w800,
                    color: context.springSubInk)),
                const SizedBox(width: 8),
                Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(999),
                  child: Stack(children: [
                    Container(height: 10, color: context.springSurface),
                    TweenAnimationBuilder<double>(
                      key: ValueKey<String>('bar-$v-$i'),
                      tween: Tween(begin: 0, end: dist[i] * (0.55 + v * 0.11)),
                      duration: Duration(milliseconds: 700 + i * 90),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => FractionallySizedBox(
                        widthFactor: t.clamp(0.0, 1.0),
                        child: Container(height: 10,
                          decoration: BoxDecoration(gradient: pal.flood,
                            borderRadius: BorderRadius.circular(999))))),
                  ]))),
              ]),
            ],
          ])),
        ]));
      case SpringRatingStyle.thanksMorph:
        final done = v == 5;
        return SizedBox(width: 320, height: 104, child: Stack(
            alignment: Alignment.center, children: [
          for (var i = 1; i <= 5; i++)
            AnimatedPositioned(duration: const Duration(milliseconds: 650),
              curve: Curves.easeInOutCubic,
              left: done ? 136 : (i - 1) * 56.0 + 28, top: done ? 28 : 8,
              child: GestureDetector(onTap: () => pick(i),
                child: AnimatedScale(duration: const Duration(milliseconds: 650),
                  scale: done ? 0.25 : 1,
                  child: AnimatedOpacity(duration: const Duration(milliseconds: 450),
                    opacity: done ? 0 : 1, child: starIcon(i <= v, 42))))),
          AnimatedScale(duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutBack, scale: done ? 1 : 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(999),
                gradient: pal.flood),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.check_circle_rounded, color: Colors.white),
                SizedBox(width: 8),
                Text('Thanks!', style: TextStyle(color: Colors.white,
                    fontSize: 17, fontWeight: FontWeight.w900)),
              ]))),
          if (!done)
            Positioned(bottom: 0, child: caption(
                v == 0 ? 'Tap 5 stars' : 'Tap the 5th star')),
        ]));
      default:
        return starsRow();
    }
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter(this.t, this.palette, this.track);
  final double t;
  final SpringPalette palette;
  final Color track;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(14, 14, size.width - 28, (size.width - 28));
    final paint = Paint()..style = PaintingStyle.stroke
      ..strokeWidth = 16..strokeCap = StrokeCap.round..color = track;
    canvas.drawArc(rect, math.pi, math.pi, false, paint);
    paint.shader = palette.flood.createShader(rect);
    canvas.drawArc(rect, math.pi, math.pi * t, false, paint);
    for (var i = 0; i <= 10; i++) {
      final a = math.pi + math.pi * i / 10;
      final c = rect.center;
      final r1 = rect.width / 2 + 4, r2 = r1 + (i % 5 == 0 ? 10 : 6);
      canvas.drawLine(
        Offset(c.dx + math.cos(a) * r1, c.dy + math.sin(a) * r1),
        Offset(c.dx + math.cos(a) * r2, c.dy + math.sin(a) * r2),
        Paint()..color = palette.primary.withValues(alpha: 0.55)..strokeWidth = 2);
    }
    final a = math.pi + math.pi * t;
    final c = rect.center;
    canvas.drawLine(c,
      Offset(c.dx + math.cos(a) * (rect.width / 2 - 22),
             c.dy + math.sin(a) * (rect.width / 2 - 22)),
      Paint()..color = palette.deep..strokeWidth = 5..strokeCap = StrokeCap.round);
    canvas.drawCircle(c, 9, Paint()..color = palette.primary);
    canvas.drawCircle(c, 4, Paint()..color = Colors.white);
  }
  @override
  bool shouldRepaint(_GaugePainter old) => old.t != t;
}

// ---------------------------------------------------------------------------
// Text inputs
// ---------------------------------------------------------------------------

/// Focus-aware shell shared by the premium text inputs: card surface,
/// palette border and a soft glow while focused, in both themes.
Widget _fieldShell(BuildContext context, SpringPalette palette,
    {required bool focused, required Widget child, double radius = 20}) {
  return AnimatedContainer(
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    decoration: BoxDecoration(
      color: context.springCard,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: focused
            ? palette.primary
            : palette.primary.withValues(alpha: 0.18),
        width: focused ? 1.8 : 1.2,
      ),
      boxShadow: focused
          ? [
              BoxShadow(
                  color: palette.primary.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 7)),
            ]
          : null,
    ),
    child: child,
  );
}

/// A pill search field: the icon springs on focus and a clear button
/// morphs in once there is text.
///
/// Controlled through [controller] and/or [onChanged].
class SpringSearchField extends StatefulWidget {
  /// Creates a search field.
  const SpringSearchField({
    super.key,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.hint = 'Search',
    this.color,
  });

  /// Optional external controller.
  final TextEditingController? controller;

  /// Called on every keystroke and when cleared.
  final ValueChanged<String>? onChanged;

  /// Called when the keyboard search action is pressed.
  final ValueChanged<String>? onSubmitted;

  /// Placeholder text.
  final String hint;

  /// Recolors focus border and glow; null uses the active palette.
  final Color? color;

  @override
  State<SpringSearchField> createState() => _SpringSearchFieldState();
}

class _SpringSearchFieldState extends State<SpringSearchField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final hasText = _controller.text.isNotEmpty;
    return _fieldShell(
      context,
      palette,
      focused: _focused,
      radius: 999,
      child: Row(
        children: [
          const SizedBox(width: 16),
          AnimatedRotation(
            turns: _focused ? 0.08 : 0,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            child: AnimatedScale(
              scale: _focused ? 1.2 : 1,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              child: Icon(Icons.search_rounded,
                  color: _focused
                      ? palette.deep
                      : context.springSubInk.withValues(alpha: 0.6)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              textInputAction: TextInputAction.search,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.springInk),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: widget.hint,
                hintStyle: TextStyle(
                    color: context.springSubInk.withValues(alpha: 0.5),
                    fontWeight: FontWeight.w600),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: hasText
                ? PressScale(
                    key: const ValueKey<String>('clear'),
                    onTap: () {
                      _controller.clear();
                      widget.onChanged?.call('');
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 10),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: palette.primary.withValues(alpha: 0.14),
                      ),
                      child: Icon(Icons.close_rounded,
                          size: 17, color: palette.deep),
                    ),
                  )
                : const SizedBox(
                    key: ValueKey<String>('empty'), width: 14),
          ),
        ],
      ),
    );
  }
}

/// A tag/chip input: type and press enter (or comma) to add a chip,
/// tap a chip's cross to remove it.
///
/// Fully controlled: pass [value] and rebuild from [onChanged].
class SpringTagInput extends StatefulWidget {
  /// Creates a tag input.
  const SpringTagInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.hint = 'Add a tag',
    this.color,
    this.maxTags,
  });

  /// Current tags.
  final List<String> value;

  /// Called with the new tag list on add or remove.
  final ValueChanged<List<String>> onChanged;

  /// Placeholder for the inline text field.
  final String hint;

  /// Recolors chips and focus border; null uses the active palette.
  final Color? color;

  /// Optional cap on the number of tags.
  final int? maxTags;

  @override
  State<SpringTagInput> createState() => _SpringTagInputState();
}

class _SpringTagInputState extends State<SpringTagInput> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _add(String raw) {
    final tag = raw.trim().replaceAll(',', '');
    _controller.clear();
    if (tag.isEmpty) return;
    if (widget.maxTags != null && widget.value.length >= widget.maxTags!) {
      return;
    }
    final exists =
        widget.value.any((t) => t.toLowerCase() == tag.toLowerCase());
    if (!exists) widget.onChanged([...widget.value, tag]);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return _fieldShell(
      context,
      palette,
      focused: _focused,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final tag in widget.value)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  gradient: palette.flood,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                        color: palette.deep.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(tag,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(width: 6),
                    PressScale(
                      onTap: () => widget.onChanged(
                          widget.value.where((t) => t != tag).toList()),
                      child: const Icon(Icons.close_rounded,
                          size: 15, color: Colors.white),
                    ),
                  ],
                ),
              ),
            SizedBox(
              width: 140,
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                onSubmitted: _add,
                onChanged: (text) {
                  if (text.endsWith(',')) _add(text);
                },
                textInputAction: TextInputAction.done,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.springInk),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  hintText: widget.hint,
                  hintStyle: TextStyle(
                      color: context.springSubInk.withValues(alpha: 0.5),
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A currency amount field with big digits and live thousand
/// grouping as you type.
///
/// Controlled through [value] and [onChanged] (a [double]).
class SpringAmountField extends StatefulWidget {
  /// Creates an amount field.
  const SpringAmountField({
    super.key,
    required this.value,
    required this.onChanged,
    this.currencySymbol = '\$',
    this.label = 'Amount',
    this.color,
  });

  /// Current amount.
  final double value;

  /// Called with the parsed amount on every keystroke.
  final ValueChanged<double> onChanged;

  /// Symbol shown in the gradient chip, e.g. `₹`, `€`, `\$`.
  final String currencySymbol;

  /// Label above the digits.
  final String label;

  /// Recolors chip, border and glow; null uses the active palette.
  final Color? color;

  @override
  State<SpringAmountField> createState() => _SpringAmountFieldState();
}

class _SpringAmountFieldState extends State<SpringAmountField> {
  late final TextEditingController _controller =
      TextEditingController(text: _format(widget.value));
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  static String _group(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  static String _format(double value) {
    if (value == 0) return '';
    final whole = value.truncate().abs().toString();
    final cents = ((value.abs() - value.abs().truncate()) * 100).round();
    return cents == 0
        ? _group(whole)
        : '${_group(whole)}.${cents.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
  }

  @override
  void didUpdateWidget(SpringAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final parsed =
        double.tryParse(_controller.text.replaceAll(',', '')) ?? 0;
    if ((widget.value - parsed).abs() > 0.005 && !_focused) {
      _controller.text = _format(widget.value);
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    final clean = text.replaceAll(RegExp(r'[^0-9.]'), '');
    final parts = clean.split('.');
    final whole = parts.first.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final fraction =
        parts.length > 1 ? parts.sublist(1).join().substring(
            0, math.min(2, parts.sublist(1).join().length)) : null;
    final formatted = fraction == null
        ? _group(whole)
        : '${_group(whole.isEmpty ? '0' : whole)}.$fraction';
    if (formatted != text) {
      _controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
    widget.onChanged(double.tryParse(clean) ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return _fieldShell(
      context,
      palette,
      focused: _focused,
      radius: 24,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            AnimatedScale(
              scale: _focused ? 1.12 : 1,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: palette.flood,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color: palette.deep.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 5)),
                  ],
                ),
                child: Center(
                  child: Text(widget.currencySymbol,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900)),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.label.toUpperCase(),
                      style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w800,
                          color: context.springSubInk)),
                  TextField(
                    controller: _controller,
                    focusNode: _focus,
                    onChanged: _onChanged,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                        color: context.springInk),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      hintText: '0',
                      hintStyle: TextStyle(
                          color: context.springSubInk.withValues(alpha: 0.4),
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A phone field with a country-code chip, live digit grouping and a
/// success check once ten digits are entered.
///
/// [onChanged] receives the formatted number including the country
/// code, e.g. `+91 98765 43210`.
class SpringPhoneField extends StatefulWidget {
  /// Creates a phone field.
  const SpringPhoneField({
    super.key,
    this.controller,
    this.onChanged,
    this.countryCode = '+91',
    this.hint = 'Phone number',
    this.color,
  });

  /// Optional external controller (holds the grouped digits).
  final TextEditingController? controller;

  /// Called with `countryCode + grouped digits` on every keystroke.
  final ValueChanged<String>? onChanged;

  /// Country code shown in the chip; `+91` groups as 5-5, others
  /// group as 3-3-4.
  final String countryCode;

  /// Placeholder text.
  final String hint;

  /// Recolors chip, border and glow; null uses the active palette.
  final Color? color;

  @override
  State<SpringPhoneField> createState() => _SpringPhoneFieldState();
}

class _SpringPhoneFieldState extends State<SpringPhoneField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  String get _digits => _controller.text.replaceAll(RegExp(r'\D'), '');

  String _grouped(String digits) {
    final sizes =
        widget.countryCode == '+91' ? const [5, 5, 5] : const [3, 3, 4, 5];
    final parts = <String>[];
    var start = 0;
    for (final size in sizes) {
      if (start >= digits.length) break;
      final end = math.min(start + size, digits.length);
      parts.add(digits.substring(start, end));
      start = end;
    }
    return parts.join(' ');
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    final capped = digits.substring(0, math.min(15, digits.length));
    final formatted = _grouped(capped);
    if (formatted != text) {
      _controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
    widget.onChanged?.call(
        formatted.isEmpty ? '' : '${widget.countryCode} $formatted');
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final complete = _digits.length >= 10;
    return _fieldShell(
      context,
      palette,
      focused: _focused,
      child: Row(
        children: [
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              gradient: palette.flood,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(widget.countryCode,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              onChanged: _onChanged,
              keyboardType: TextInputType.phone,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: context.springInk),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: widget.hint,
                hintStyle: TextStyle(
                    color: context.springSubInk.withValues(alpha: 0.5),
                    fontWeight: FontWeight.w600),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: CurvedAnimation(
                  parent: animation, curve: Curves.easeOutBack),
              child: child,
            ),
            child: complete
                ? Padding(
                    key: const ValueKey<String>('ok'),
                    padding: const EdgeInsets.only(right: 14),
                    child: Icon(Icons.check_circle_rounded,
                        color: SpringColors.success, size: 24),
                  )
                : const SizedBox(
                    key: ValueKey<String>('pending'), width: 14),
          ),
        ],
      ),
    );
  }
}

/// Premium OTP verification: six glass boxes, auto-advance, paste,
/// verifying spinner morphing to a success check, resend countdown.
class OtpVerification extends StatefulWidget {
  const OtpVerification({super.key, this.length = 6, this.onVerified, this.color});
  final int length;
  final ValueChanged<String>? onVerified;
  final Color? color;
  @override State<OtpVerification> createState() => _OtpVerificationState();
}
class _OtpVerificationState extends State<OtpVerification> {
  late final _c = List.generate(widget.length, (_) => TextEditingController());
  late final _f = List.generate(widget.length, (_) => FocusNode());
  int _state = 0; // 0 idle 1 verifying 2 verified
  @override void dispose() { for (final e in _c) { e.dispose(); } for (final e in _f) { e.dispose(); } super.dispose(); }
  void _changed(int i, String v) {
    if (v.length > 1) { for (var k=0;k<widget.length && k<v.length;k++) { _c[k].text=v[k]; } }
    if (v.isNotEmpty && i < widget.length-1) { _f[i+1].requestFocus(); }
    setState((){});
    final code=_c.map((e)=>e.text).join();
    if (code.length==widget.length) {
      setState(()=>_state=1);
      Future.delayed(const Duration(milliseconds:900),(){ if(mounted){ setState(()=>_state=2); widget.onVerified?.call(code); }});
    }
  }
  @override Widget build(BuildContext context) {
    final palette=_paletteOf(context, widget.color);
    return Column(mainAxisSize: MainAxisSize.min, children:[
      Row(mainAxisAlignment: MainAxisAlignment.center, children:[
        for(var i=0;i<widget.length;i++) Padding(padding: const EdgeInsets.symmetric(horizontal:4),
          child: AnimatedContainer(duration: const Duration(milliseconds:320), curve: Curves.easeOutBack,
            width:48,height:58,
            decoration: BoxDecoration(gradient:_c[i].text.isNotEmpty?palette.flood:null,
              color:_c[i].text.isNotEmpty?null:context.springSurface,borderRadius:BorderRadius.circular(16),
              border:Border.all(color:_f[i].hasFocus?palette.primary:context.springSubInk.withValues(alpha:.25),width:1.6)),
            child: TextField(controller:_c[i],focusNode:_f[i],textAlign:TextAlign.center,maxLength:widget.length,
              keyboardType:TextInputType.number,style:TextStyle(fontSize:22,fontWeight:FontWeight.w800,color:_c[i].text.isNotEmpty?Colors.white:context.springInk),
              decoration: const InputDecoration(counterText:'',border:InputBorder.none),onChanged:(v)=>_changed(i,v)))),
      ]),
      const SizedBox(height:14),
      AnimatedSwitcher(duration: const Duration(milliseconds:420), child:
        _state==1 ? const SizedBox(key:ValueKey('v'),width:26,height:26,child:CircularProgressIndicator(strokeWidth:3))
        : _state==2 ? Row(key:const ValueKey('ok'),mainAxisSize:MainAxisSize.min,children:[Icon(Icons.check_circle_rounded,color:palette.primary),const SizedBox(width:6),const Text('Verified',style:TextStyle(fontWeight:FontWeight.w800))])
        : const Text('Enter the 6-digit code',key:ValueKey('idle'))),
    ]);
  }
}
