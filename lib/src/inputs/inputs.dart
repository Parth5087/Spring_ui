import 'dart:math' as math;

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
  final DateTime _month = DateTime(2026, 12);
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
    if (_collapsed && _lo != null && _hi != null) {
      return PressScale(
        onTap: () => setState(() => _collapsed = false),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: context.springFlood,
            boxShadow: [
              BoxShadow(
                color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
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
              Text('Dec $_lo–$_hi · $_count days',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(width: 8),
              const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
            ],
          ),
        ),
      );
    }

    return GlassBox(
      radius: 30,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        children: [
          Row(
            children: [
              Text('December',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              SizedBox(width: 6),
              Text('2026',
                  style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: context.springSubInk.withValues(alpha: 0.55))),
              const Spacer(),
              if (_count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: SpringColors.primaryColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('$_count days',
                      style: const TextStyle(
                          color: SpringColors.shadeColorTwo,
                          fontWeight: FontWeight.w800,
                          fontSize: 12)),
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
          LayoutBuilder(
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
          SizedBox(height: 8),
          Text(
            'Tap a start date, then an end date — or slide your finger to select a range.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.springSubInk, fontSize: 12),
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
    return Stack(
      alignment: Alignment.center,
      children: [
        if (inRange)
          Positioned(
            left: isStart ? 4 : 0,
            right: isEnd ? 4 : 0,
            top: 4,
            bottom: 4,
            child: Container(
              decoration: BoxDecoration(
                color: SpringColors.primaryColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.horizontal(
                  left: Radius.circular(bandLeftRound ? 999 : 0),
                  right: Radius.circular(bandRightRound ? 999 : 0),
                ),
              ),
            ),
          ),
        AnimatedScale(
          scale: isEndpoint ? 1 : 0.85,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: isEndpoint ? 1 : 0,
            duration: Duration(milliseconds: 220),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: context.springFlood,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.40),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
            ),
          ),
        ),
        Text(
          '$day',
          style: TextStyle(
            fontSize: 15,
            fontWeight:
                isEndpoint || inRange ? FontWeight.w900 : FontWeight.w600,
            color: isEndpoint
                ? Colors.white
                : (inRange ? SpringColors.shadeColorTwo : context.springInk),
          ),
        ),
      ],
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
color: context.springCard,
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
/// A star rating you slide across, filling with accent colour.
class LiquidRating extends StatefulWidget {
  const LiquidRating({super.key, this.onChanged});

  final ValueChanged<int>? onChanged;

  @override
  State<LiquidRating> createState() => _LiquidRatingState();
}

class _LiquidRatingState extends State<LiquidRating> {
  int _rating = 0;

  void _pickAt(double dx, double width) {
    final slot = width / 5;
    final value = (dx / slot).ceil().clamp(1, 5);
    if (value != _rating) {
      HapticFeedback.selectionClick();
      setState(() => _rating = value);
      widget.onChanged?.call(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _pickAt(d.localPosition.dx, 260),
              onHorizontalDragUpdate: (d) => _pickAt(d.localPosition.dx, 260),
              child: SizedBox(
                width: 260,
                height: 56,
                child: Row(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Expanded(
                        child: AnimatedScale(
                          scale: i <= _rating ? 1.18 : 1,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutBack,
                          child: Icon(
                            i <= _rating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 42,
                            color: i <= _rating
                                ? SpringColors.accentYellow
                                : context.springSubInk.withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        SizedBox(width: 12),
        RollingNumber(
          value: _rating,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
        Text('/5',
            style: TextStyle(color: context.springSubInk, fontSize: 16)),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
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
            width: 150,
            height: 72,
            padding: const EdgeInsets.all(6),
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
                width: _moving ? 82 : 60,
                height: 60,
                decoration: BoxDecoration(
color: context.springCard,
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
        Text(_value ? 'Off · Active' : 'Off · Active',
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
        final x = 24 + (c.maxWidth - 48) * _value;
        return SizedBox(
          height: 104,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: x - 38,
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
                      color: SpringColors.accentYellow,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: SpringColors.accentYellow.withValues(alpha: 0.45),
                          blurRadius: 16,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text('${(_value * 100).round()}%',
                            style: const TextStyle(
                                fontWeight: FontWeight.w900, fontSize: 17)),
                        const Text('VOLUME',
                            style: TextStyle(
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
                      _value = (_value + d.delta.dx / (c.maxWidth - 48))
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
                              color: SpringColors.accentYellow,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        Positioned(
                          left: x - 24 - 14,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                  color: SpringColors.accentYellow, width: 3),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: SpringColors.primaryColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('Ch. ${_chapter + 1} · ${_chapters[_chapter]}',
                    style: const TextStyle(
                        color: SpringColors.shadeColorTwo,
                        fontWeight: FontWeight.w900,
                        fontSize: 12)),
              ),
              const Spacer(),
              Text('2:${(58 - (_value * 40).round()).toString().padLeft(2, '0')}',
                  style: const TextStyle(fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, c) {
              final x = (c.maxWidth - 28) * _value;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (d) {
                  var v = (_value + d.delta.dx / (c.maxWidth - 28))
                      .clamp(0.0, 1.0);
                  for (var i = 0; i < _stops.length; i++) {
                    if ((v - _stops[i]).abs() < 0.045) {
                      if (_chapter != i) HapticFeedback.selectionClick();
                      v = _stops[i];
                      _chapter = i;
                    }
                  }
                  setState(() => _value = v);
                },
                child: SizedBox(
                  height: 34,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        height: 7,
                        decoration: BoxDecoration(
                          color: context.springSurface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: _value,
                        child: Container(
                          height: 7,
                          decoration: BoxDecoration(
                            gradient: context.springFlood,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      for (final stop in _stops)
                        Positioned(
                          left: (c.maxWidth - 28) * stop + 12,
                          child: Container(
                            width: 3,
                            height: 14,
                            color: context.springSubInk.withValues(alpha: 0.4),
                          ),
                        ),
                      Positioned(
                        left: x,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(
                                color: SpringColors.shadeColorTwo, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: SpringColors.shadeColorTwo
                                    .withValues(alpha: 0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < _days.length; i++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == 6 ? 0 : 7),
                  child: PressScale(
                    onTap: () => setState(() => _day = i),
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 380),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: i == _day ? context.springFlood : null,
                        color: i == _day ? null : Colors.white,
                        border: Border.all(
                            color:
                                SpringColors.primaryColor.withValues(alpha: 0.16)),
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
                          SizedBox(height: 3),
                          Text(_days[i].$2,
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: i == _day
                                      ? Colors.white
                                      : context.springInk)),
                          const SizedBox(height: 4),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == _day
                                  ? SpringColors.accentYellow
                                  : SpringColors.primaryColor
                                      .withValues(alpha: 0.35),
                            ),
                          ),
                        ],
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
              PressScale(
                onTap: () => setState(() => _slot = i),
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: i == _slot ? context.springFlood : null,
                    color: i == _slot ? null : context.springSurface,
                  ),
                  child: Text(_slots[i],
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: i == _slot
                              ? Colors.white
                              : context.springSubInk)),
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
                      ? SpringColors.primaryColor.withValues(alpha: 0.1)
                      : Colors.white,
                  border: Border.all(
                    color: i == _index
                        ? SpringColors.shadeColorTwo
                        : SpringColors.primaryColor.withValues(alpha: 0.16),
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
                                    ? SpringColors.shadeColorTwo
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
                                : FontWeight.w600)),
                    const Spacer(),
                    if (i == _index)
                      const Icon(Icons.check_circle_rounded,
                          color: SpringColors.successGreen),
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

/// Stars that lift and fill in cascade as you rate.
class StarCascade extends StatefulWidget {
  const StarCascade({super.key});

  @override
  State<StarCascade> createState() => _StarCascadeState();
}

class _StarCascadeState extends State<StarCascade> {
  int _rating = 4;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              PressScale(
                onTap: () => setState(() => _rating = i),
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 300 + i * 90),
                  curve: Curves.easeOutBack,
                  transform: Matrix4.translationValues(
                      0, i <= _rating ? -7 : 0, 0),
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: AnimatedScale(
                    scale: i <= _rating ? 1.18 : 1,
                    duration: Duration(milliseconds: 320 + i * 90),
                    curve: Curves.easeOutBack,
                    child: Icon(
                      i <= _rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 52,
                      color: i <= _rating
                          ? SpringColors.accentYellow
                          : context.springSubInk.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          child: Text(
            switch (_rating) {
              1 => '😞 Very poor',
              2 => '😐 Fair',
              3 => '🙂 Good',
              4 => '😊 Great',
              _ => '🤩 Excellent!',
            },
            key: ValueKey<int>(_rating),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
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
}

/// A creative checkbox with five selectable animation styles.
///
/// Real-use API: pass [value], [onChanged] and an optional [label].
class SpringCheckbox extends StatefulWidget {
  const SpringCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.style = SpringCheckboxStyle.liquidFill,
  });

  /// Whether the box is checked.
  final bool value;

  /// Called with the new value when tapped.
  final ValueChanged<bool> onChanged;

  /// Optional label shown beside the box.
  final String? label;

  /// Animation style.
  final SpringCheckboxStyle style;

  @override
  State<SpringCheckbox> createState() => _SpringCheckboxState();
}

class _SpringCheckboxState extends State<SpringCheckbox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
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
    return PressScale(
      onTap: () => widget.onChanged(!on),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: widget.style == SpringCheckboxStyle.taskComplete && on
              ? SpringColors.primary.withValues(alpha: 0.12)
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
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    if (widget.style == SpringCheckboxStyle.rippleSelect &&
                        t > 0 &&
                        t < 1)
                      Container(
                        width: 28 + 26 * t,
                        height: 28 + 26 * t,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: SpringColors.primary
                                .withValues(alpha: 0.55 * (1 - t)),
                            width: 2,
                          ),
                        ),
                      ),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: widget.style ==
                                      SpringCheckboxStyle.borderChase &&
                                  on
                              ? SpringColors.accent
                              : on
                                  ? SpringColors.primary
                                  : context.springSubInk
                                      .withValues(alpha: 0.45),
                          width: 2,
                        ),
                        gradient: on &&
                                widget.style !=
                                    SpringCheckboxStyle.liquidFill
                            ? context.springFlood
                            : null,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            if (widget.style ==
                                SpringCheckboxStyle.liquidFill)
                              FractionallySizedBox(
                                heightFactor: t,
                                widthFactor: 1,
                                child: DecoratedBox(
                                  decoration:
                                      BoxDecoration(gradient: context.springFlood),
                                ),
                              ),
                            Center(
                              child: Transform.scale(
                                scale: widget.style ==
                                        SpringCheckboxStyle.elasticSnap
                                    ? Curves.elasticOut.transform(t)
                                    : Curves.easeOutBack.transform(t),
                                child: Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Colors.white.withValues(alpha: t),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            if (widget.label != null) ...[
              SizedBox(width: 12),
              Text(
                widget.label!,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: context.springInk,
                  decoration:
                      widget.style == SpringCheckboxStyle.taskComplete && on
                          ? TextDecoration.lineThrough
                          : null,
                ),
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
}

/// A quantity selector with three selectable styles.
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

  /// Label for the collapsed [QuantityStepperStyle.expand] button.
  final String label;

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
    return PressScale(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.3 : 1,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: context.springFlood,
            boxShadow: [
              BoxShadow(
                color: SpringColors.deep.withValues(alpha: 0.30),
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
                color: SpringColors.primary.withValues(alpha: 0.20)),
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
          child: _open
              ? Container(
                  key: const ValueKey<String>('stepper'),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: context.springCard,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: SpringColors.primary.withValues(alpha: 0.20)),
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
                      gradient: context.springFlood,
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
}

/// A toggle switch with twenty-three selectable animation styles.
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
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: on ? context.springFlood : null,
          color: on ? null : context.springSurface,
          border: Border.all(
            color: on
                ? Colors.transparent
                : context.springSubInk.withValues(alpha: 0.25),
          ),
          boxShadow: on && style == SpringToggleStyle.powerDial
              ? [
                  BoxShadow(
                    color: SpringColors.primary.withValues(alpha: 0.55),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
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
                      turns: Tween<double>(begin: 0.6, end: 1)
                          .animate(animation),
                      child:
                          FadeTransition(opacity: animation, child: child),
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
        trackGradient = on
            ? LinearGradient(
                colors: [Color(0xFFFFB020), Color(0xFFFF7A45)])
            : null;
        trackColor = on ? null : context.springSurface;
        trackBorder = Border.all(
            color: on
                ? Colors.transparent
                : context.springSubInk.withValues(alpha: 0.25));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0),
          duration: const Duration(milliseconds: 620),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) {
            final hop = math.sin(t * math.pi) * 16;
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
            // travel 0..0.62 accelerating, then bounce-settle 0.62..1
            double pos;
            if (t < 0.62) {
              final u = t / 0.62;
              pos = math.pow(u, 2.6).toDouble(); // magnetic acceleration
            } else {
              final u = (t - 0.62) / 0.38;
              pos = 1 - math.sin(u * math.pi * 2.2) * 0.055 * (1 - u);
            }
            final dir = on ? 1.0 : -1.0;
            final shown = on ? pos : 1 - pos;
            final x = (4 + shown * (w - thumb - 8)).clamp(3.0, w - thumb - 3);
            final impact = t < 0.62 ? 0.0 : math.max(0.0, 1 - (t - 0.62) / 0.18);
            final squashX = 1 - impact * 0.22;
            final squashY = 1 + impact * 0.16;
            final poleX = on ? w - 10.0 : 10.0;
            final ringU = t < 0.62 ? 0.0 : ((t - 0.62) / 0.38).clamp(0.0, 1.0);
            final approach = t < 0.62 ? math.pow(t / 0.62, 2).toDouble() : 1.0;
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
          builder: (context, t, _) => Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: CustomPaint(painter: _BlobSplitPainter(on ? t : 1 - t, context.springPrimary, context.springDeep))),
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
        trackGradient = on ? context.springFlood : null;
        trackColor = on ? null : context.springSurface;
        trackBorder = Border.all(color: on ? Colors.transparent : context.springSubInk.withValues(alpha: 0.25));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 1150), curve: Curves.linear,
          builder: (context, t, _) {
            final travel = Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
            final shown = on ? travel : 1 - travel;
            return Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(child: CustomPaint(painter: _ConfettiPainter(t, on))),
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
