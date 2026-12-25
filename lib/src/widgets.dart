
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// The Spring UI colour palette.
///
/// Every widget reads its colours from here, so a consistent brand look
/// comes for free. [AppColor] is kept as a backwards-compatible alias.
class SpringColors {
  /// Primary brand blue.
  static const Color primary = Color(0xFF4584F7);

  /// Deep brand blue, used as the gradient partner for [primary].
  static const Color deep = Color(0xFF2862BD);

  /// Main text colour.
  static const Color ink = Colors.black;

  /// Secondary text / navy colour.
  static const Color navy = Color(0xFF0B3A5D);

  /// Soft surface colour for cards and list rows.
  static const Color surface = Color(0xFFF5F5F5);

  /// Warm accent for badges, stars and highlights.
  static const Color accent = Color(0xFFF5B921);

  /// Success / confirmed colour.
  static const Color success = Color(0xFF22A35B);

  /// Danger / destructive colour.
  static const Color danger = Color(0xFFE5484D);

  /// Alias of [primary].
  static const Color primaryColor = primary;

  /// Alias of [deep].
  static const Color shadeColorTwo = deep;

  /// Alias of [ink].
  static const Color fontColor = ink;

  /// Alias of [navy].
  static const Color subFontColor = navy;

  /// Alias of [surface].
  static const Color listCardBGColor = surface;

  /// Alias of [accent].
  static const Color accentYellow = accent;

  /// Alias of [success].
  static const Color successGreen = success;

  /// Alias of [danger].
  static const Color dangerRed = danger;
}

/// Backwards-compatible alias for [SpringColors].
typedef AppColor = SpringColors;

/// Shared glass decoration tokens built from [SpringColors].
class Glass {
  static const LinearGradient flood = LinearGradient(
    colors: [SpringColors.primaryColor, SpringColors.shadeColorTwo],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BoxDecoration surface({double radius = 28}) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.78),
          Colors.white.withValues(alpha: 0.55),
        ],
      ),
      border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
      boxShadow: [
        BoxShadow(
          color: SpringColors.shadeColorTwo.withValues(alpha: 0.14),
          blurRadius: 28,
          offset: const Offset(0, 12),
        ),
      ],
    );
  }
}

/// A frosted glass layer: content behind it is blurred, with a bright rim.
class GlassBox extends StatelessWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: Glass.surface(radius: radius),
          child: child,
        ),
      ),
    );
  }
}

/// Darek button no press feel: 0.965 scale + spring pachhu + haptic tick.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.onTap, this.haptic = true});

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

/// A number that rolls like an odometer when its value changes.
class RollingNumber extends StatelessWidget {
  const RollingNumber({super.key, required this.value, required this.style});

  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.65),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack));
        return ClipRect(
          child: SlideTransition(
            position: slide,
            child: FadeTransition(opacity: animation, child: child),
          ),
        );
      },
      child: Text('$value', key: ValueKey<int>(value), style: style),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// An expanding live-status pill with ETA countdown and trip detail.
class LiveIsland extends StatefulWidget {
  const LiveIsland({super.key, this.etaMinutes = 6, this.onTap});

  final int etaMinutes;
  final VoidCallback? onTap;

  @override
  State<LiveIsland> createState() => _LiveIslandState();
}

class _LiveIslandState extends State<LiveIsland>
    with SingleTickerProviderStateMixin {
  bool _open = false;
  late int _secondsLeft = widget.etaMinutes * 60;
  Timer? _timer;
  late final AnimationController _routeDot = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsLeft > 0 && mounted) setState(() => _secondsLeft--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _routeDot.dispose();
    super.dispose();
  }

  String get _etaText {
    final m = _secondsLeft ~/ 60;
    final s = _secondsLeft % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () {
        setState(() => _open = !_open);
        widget.onTap?.call();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(34),
          gradient: Glass.flood,
          boxShadow: [
            BoxShadow(
              color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
                  ),
                  child: const Icon(Icons.directions_bus_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your ride is arriving',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                      Text('Route 4 · SPR-2026 · tap to expand',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(_etaText,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900)),
                    const Text('MIN · LIVE',
                        style: TextStyle(
                            color: SpringColors.accentYellow,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2)),
                  ],
                ),
              ],
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 420),
              sizeCurve: Curves.easeOutBack,
              crossFadeState:
                  _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity, height: 0),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  children: [
                    AnimatedBuilder(
                      animation: _routeDot,
                      builder: (context, _) {
                        return LayoutBuilder(
                          builder: (context, c) {
                            final x = 14 + (c.maxWidth - 28) * _routeDot.value;
                            return SizedBox(
                              height: 26,
                              child: Stack(
                                children: [
                                  Positioned(
                                    left: 14,
                                    right: 14,
                                    top: 12,
                                    child: Container(
                                      height: 3,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 6,
                                    top: 5,
                                    child: _islandDot(Icons.home_rounded),
                                  ),
                                  Positioned(
                                    right: 6,
                                    top: 5,
                                    child: _islandDot(Icons.school_rounded),
                                  ),
                                  Positioned(
                                    left: x - 9,
                                    top: 4,
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: const BoxDecoration(
                                        color: SpringColors.accentYellow,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.directions_bus_rounded,
                                          size: 11, color: SpringColors.subFontColor),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Home', style: TextStyle(color: Colors.white70, fontSize: 11)),
                        Text('2 stops away',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                        Text('School', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _islandChip('Alex', 'Driver · 4.9 ★'),
                        const SizedBox(width: 10),
                        _islandChip('Seat 3', 'Emma · protected seat'),
                        const SizedBox(width: 10),
                        _islandChip(_etaText, 'ETA countdown'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _islandDot(IconData icon) {
    return Container(
      width: 16,
      height: 16,
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: Icon(icon, size: 10, color: SpringColors.shadeColorTwo),
    );
  }

  Widget _islandChip(String title, String sub) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
            Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Segmented tabs with a draggable liquid lens and gradient flood.
class LiquidTabs extends StatefulWidget {
  const LiquidTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  State<LiquidTabs> createState() => _LiquidTabsState();
}

class _LiquidTabsState extends State<LiquidTabs> {
  double? _dragX;
  double _stretch = 1;

  void _select(int i) {
    if (i != widget.index) {
      HapticFeedback.selectionClick();
      widget.onChanged(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 999,
      padding: const EdgeInsets.all(5),
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final lensW = (slot - 4) * _stretch;
          final centre = _dragX ?? (widget.index * slot + slot / 2);
          final left = (centre - lensW / 2).clamp(0.0, c.maxWidth - lensW);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _select(
                (d.localPosition.dx / slot).floor().clamp(0, widget.labels.length - 1)),
            onHorizontalDragUpdate: (d) {
              setState(() {
                _dragX = d.localPosition.dx.clamp(slot / 2, c.maxWidth - slot / 2);
                final target = 1 + math.min(d.delta.dx.abs() * 0.02, 0.22);
                _stretch = _stretch * 0.65 + target * 0.35;
              });
              _select((d.localPosition.dx / slot)
                  .floor()
                  .clamp(0, widget.labels.length - 1));
            },
            onHorizontalDragEnd: (_) => setState(() {
              _dragX = null;
              _stretch = 1;
            }),
            onHorizontalDragCancel: () => setState(() {
              _dragX = null;
              _stretch = 1;
            }),
            child: SizedBox(
              height: 48,
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: _dragX == null
                        ? const Duration(milliseconds: 460)
                        : Duration.zero,
                    curve: Curves.easeOutCubic,
                    left: left,
                    top: 0,
                    bottom: 0,
                    width: lensW,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: Glass.flood,
                        boxShadow: [
                          BoxShadow(
                            color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < widget.labels.length; i++)
                        Expanded(
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: i == widget.index
                                    ? Colors.white
                                    : SpringColors.subFontColor.withValues(alpha: 0.65),
                              ),
                              child: Text(widget.labels[i]),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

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
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                width: 62,
                height: 72,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: _verified ? Glass.flood : null,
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
                    color: _verified ? Colors.white : SpringColors.subFontColor,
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
              : const Text(
                  'Enter the code sent to your phone',
                  key: ValueKey('hint'),
                  style: TextStyle(color: SpringColors.subFontColor),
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
            gradient: Glass.flood,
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
              const Text('December',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(width: 6),
              Text('2026',
                  style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: SpringColors.subFontColor.withValues(alpha: 0.55))),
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
                    gradient: Glass.flood,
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
                            color: SpringColors.subFontColor,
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
          const SizedBox(height: 8),
          const Text(
            'Tap a start date, then an end date — or slide your finger to select a range.',
            textAlign: TextAlign.center,
            style: TextStyle(color: SpringColors.subFontColor, fontSize: 12),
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
            duration: const Duration(milliseconds: 220),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: Glass.flood,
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
                : (inRange ? SpringColors.shadeColorTwo : SpringColors.fontColor),
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// 4) LIQUID GLASS BOTTOM NAV
// ===========================================================================
/// One item in a [LiquidGlassNavBar]: icon, label and optional badge.
class NavItem {
  const NavItem(this.icon, this.label, {this.badge = 0});
  final IconData icon;
  final String label;
  final int badge;
}

/// A clear liquid-glass bottom navigation bar with a sliding lens.
class LiquidGlassNavBar extends StatefulWidget {
  const LiquidGlassNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.compact = false,
  });

  final List<NavItem> items; // 5 item recommended
  final int index;
  final ValueChanged<int> onChanged;
  final bool compact;

  @override
  State<LiquidGlassNavBar> createState() => _LiquidGlassNavBarState();
}

class _LiquidGlassNavBarState extends State<LiquidGlassNavBar> {
  double? _dragX;
  double _stretch = 1;
  bool _pressed = false;

  void _select(int i) {
    if (i != widget.index) {
      HapticFeedback.selectionClick();
      widget.onChanged(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.compact ? 54.0 : 64.0;
    return AnimatedScale(
      scale: _pressed ? 0.985 : 1,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height / 2),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.38),
                    Colors.white.withValues(alpha: 0.16),
                  ],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.70)),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.16),
                    blurRadius: 26,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  final slot = c.maxWidth / widget.items.length;
                  final lensW = (slot - 16) * _stretch;
                  final centre = _dragX ?? (widget.index * slot + slot / 2);
                  final left = (centre - lensW / 2).clamp(4.0, c.maxWidth - lensW - 4);
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) {
                      setState(() => _pressed = true);
                      _select((d.localPosition.dx / slot)
                          .floor()
                          .clamp(0, widget.items.length - 1));
                    },
                    onTapUp: (_) => setState(() => _pressed = false),
                    onTapCancel: () => setState(() => _pressed = false),
                    onHorizontalDragStart: (d) => setState(() {
                      _pressed = true;
                      _dragX = d.localPosition.dx.clamp(slot / 2, c.maxWidth - slot / 2);
                    }),
                    onHorizontalDragUpdate: (d) {
                      setState(() {
                        _dragX =
                            d.localPosition.dx.clamp(slot / 2, c.maxWidth - slot / 2);
                        final target = 1 + math.min(d.delta.dx.abs() * 0.025, 0.28);
                        _stretch = _stretch * 0.6 + target * 0.4;
                      });
                      _select((d.localPosition.dx / slot)
                          .floor()
                          .clamp(0, widget.items.length - 1));
                    },
                    onHorizontalDragEnd: (_) => setState(() {
                      _dragX = null;
                      _stretch = 1;
                      _pressed = false;
                    }),
                    onHorizontalDragCancel: () => setState(() {
                      _dragX = null;
                      _stretch = 1;
                      _pressed = false;
                    }),
                    child: Stack(
                      children: [
                        Positioned(
                          left: 24,
                          right: 24,
                          top: 1,
                          child: Container(
                            height: 1.5,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              gradient: LinearGradient(colors: [
                                Colors.white.withValues(alpha: 0),
                                Colors.white.withValues(alpha: 0.95),
                                Colors.white.withValues(alpha: 0),
                              ]),
                            ),
                          ),
                        ),
                        AnimatedPositioned(
                          duration: _dragX == null
                              ? const Duration(milliseconds: 460)
                              : Duration.zero,
                          curve: Curves.easeOutCubic,
                          left: left,
                          top: 6,
                          bottom: 6,
                          width: lensW,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular((height - 12) / 2),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: 0.55),
                                  Colors.white.withValues(alpha: 0.26),
                                ],
                              ),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.85)),
                              boxShadow: [
                                BoxShadow(
                                  color: SpringColors.primaryColor.withValues(alpha: 0.16),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Container(
                                margin: const EdgeInsets.fromLTRB(10, 2, 10, 0),
                                height: 14,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.65),
                                      Colors.white.withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < widget.items.length; i++)
                              Expanded(
                                child: Semantics(
                                  label: widget.items[i].label,
                                  selected: i == widget.index,
                                  child: Center(
                                    child: SizedBox(
                                      width: 46,
                                      height: 46,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          AnimatedScale(
                                            scale: i == widget.index ? 1.14 : 1,
                                            duration: const Duration(milliseconds: 300),
                                            curve: Curves.easeOutBack,
                                            child: Icon(
                                              widget.items[i].icon,
                                              size: widget.compact ? 22 : 25,
                                              color: i == widget.index
                                                  ? SpringColors.shadeColorTwo
                                                  : SpringColors.subFontColor
                                                      .withValues(alpha: 0.55),
                                            ),
                                          ),
                                          if (widget.items[i].badge > 0)
                                            Positioned(
                                              top: 4,
                                              right: 4,
                                              child: Container(
                                                constraints: const BoxConstraints(
                                                    minWidth: 17, minHeight: 17),
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 4),
                                                decoration: BoxDecoration(
                                                  color: SpringColors.accentYellow,
                                                  borderRadius: BorderRadius.circular(99),
                                                  border: Border.all(
                                                      color: Colors.white, width: 1.5),
                                                ),
                                                child: Center(
                                                  child: Text(
                                                    '${widget.items[i].badge}',
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w900,
                                                      color: SpringColors.subFontColor,
                                                    ),
                                                  ),
                                                ),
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
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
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
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return PressScale(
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
                  color: SpringColors.subFontColor.withValues(alpha: 0.14),
                ),
              ),
            ),
            Positioned.fill(
              child: AnimatedOpacity(
                opacity: value ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: Glass.flood,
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
                  decoration: const BoxDecoration(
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
                          size: 15,
                          color: value
                              ? SpringColors.shadeColorTwo
                              : SpringColors.subFontColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w900),
                ),
                const Text('seats protected',
                    style: TextStyle(color: SpringColors.subFontColor, fontSize: 11)),
              ],
            ),
          ),
          _stepButton(
            icon: Icons.add_rounded,
            filled: true,
            onTap: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }

  Widget _stepButton({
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
            gradient: filled ? Glass.flood : null,
            color: filled ? null : SpringColors.listCardBGColor,
            boxShadow: filled
                ? [
                    BoxShadow(
                      color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Icon(icon, color: filled ? Colors.white : SpringColors.subFontColor),
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Pagination with a liquid lens and a floating page tooltip.
class PaginationPill extends StatelessWidget {
  const PaginationPill({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onChanged,
    this.visibleCount = 5,
  });

  final int page; // 1-based
  final int totalPages;
  final ValueChanged<int> onChanged;
  final int visibleCount;

  @override
  Widget build(BuildContext context) {
    final int start =
        (page - 1).clamp(0, math.max(0, totalPages - visibleCount)).toInt() + 1;
    final pages = [
      for (var i = 0; i < visibleCount && start + i <= totalPages; i++) start + i
    ];
    final selectedSlot = pages.indexOf(page);
    return Column(
      children: [
        SizedBox(
          height: 34,
          child: LayoutBuilder(
            builder: (context, c) {
              final barWidth = 44.0 + pages.length * 44.0 + 44.0 + 12;
              final slotCentre =
                  (c.maxWidth - barWidth) / 2 + 6 + 44 + selectedSlot * 44 + 22;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 460),
                    curve: Curves.easeOutCubic,
                    left: slotCentre - 34,
                    top: 0,
                    child: Container(
                      width: 68,
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      decoration: BoxDecoration(
                        color: SpringColors.subFontColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Page $page/$totalPages',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        GlassBox(
          radius: 999,
          padding: const EdgeInsets.all(6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _pageButton(
                Icons.chevron_left_rounded,
                page > 1 ? () => onChanged(page - 1) : null,
              ),
              Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 460),
                    curve: Curves.easeOutCubic,
                    left: selectedSlot * 44.0,
                    top: 0,
                    bottom: 0,
                    width: 44,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: Glass.flood,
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
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final p in pages)
                        PressScale(
                          onTap: () => onChanged(p),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: Text(
                                '$p',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: p == page
                                      ? Colors.white
                                      : SpringColors.subFontColor.withValues(alpha: 0.7),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              _pageButton(
                Icons.chevron_right_rounded,
                page < totalPages ? () => onChanged(page + 1) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pageButton(IconData icon, VoidCallback? onTap) {
    return PressScale(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.3 : 1,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: SpringColors.subFontColor),
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A list row that reveals delete on swipe, with undo.
class SwipeDeleteRow extends StatefulWidget {
  const SwipeDeleteRow({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onDelete,
  });

  final String title;
  final String subtitle;
  final String? trailing;
  final VoidCallback? onDelete;

  @override
  State<SwipeDeleteRow> createState() => _SwipeDeleteRowState();
}

class _SwipeDeleteRowState extends State<SwipeDeleteRow> {
  double _offset = 0;
  bool _deleted = false;

  @override
  Widget build(BuildContext context) {
    if (_deleted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: SpringColors.listCardBGColor,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            const Icon(Icons.delete_outline_rounded, color: SpringColors.dangerRed),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('Trip deleted',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            PressScale(
              onTap: () => setState(() {
                _deleted = false;
                _offset = 0;
              }),
              child: const Text('Undo',
                  style: TextStyle(
                      color: SpringColors.shadeColorTwo, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              color: SpringColors.dangerRed,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 22),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.delete_rounded, color: Colors.white),
                  SizedBox(width: 6),
                  Text('Delete',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
          ),
          GestureDetector(
            onHorizontalDragUpdate: (d) => setState(() {
              _offset = (_offset + d.delta.dx).clamp(-120.0, 0.0);
            }),
            onHorizontalDragEnd: (_) {
              if (_offset < -72) {
                HapticFeedback.mediumImpact();
                setState(() => _deleted = true);
                widget.onDelete?.call();
              } else {
                setState(() => _offset = 0);
              }
            },
            child: AnimatedContainer(
              duration: _offset == 0
                  ? const Duration(milliseconds: 380)
                  : Duration.zero,
              curve: Curves.easeOutBack,
              transform: Matrix4.translationValues(_offset, 0, 0),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: SpringColors.primaryColor.withValues(alpha: 0.12)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: SpringColors.primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.event_rounded,
                        color: SpringColors.shadeColorTwo),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 15)),
                        Text(widget.subtitle,
                            style: const TextStyle(
                                color: SpringColors.subFontColor, fontSize: 12)),
                      ],
                    ),
                  ),
                  if (widget.trailing != null)
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: SpringColors.listCardBGColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(widget.trailing!,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: SpringColors.subFontColor,
                              fontSize: 12)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// 9) GUARDIAN PROFILE CARD
// ===========================================================================
/// A profile card that spring-expands from a pill to full detail.
class GuardianProfileCard extends StatefulWidget {
  const GuardianProfileCard({super.key, this.onCallProfile});

  final VoidCallback? onCallProfile;

  @override
  State<GuardianProfileCard> createState() => _GuardianProfileCardState();
}

class _GuardianProfileCardState extends State<GuardianProfileCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 30,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          PressScale(
            onTap: () => setState(() => _open = !_open),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: Glass.flood,
                  ),
                  child: const Center(
                    child: Text('P',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jordan Lee',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w900)),
                      Text('Member · 2 seats · Route 4',
                          style: TextStyle(
                              color: SpringColors.subFontColor, fontSize: 12)),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  child: const Icon(Icons.keyboard_arrow_down_rounded,
                      color: SpringColors.subFontColor),
                ),
              ],
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 420),
            sizeCurve: Curves.easeOutBack,
            crossFadeState:
                _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      _stat('128', 'Trips'),
                      _stat('4.9 ★', 'Rating'),
                      _stat('2', 'Seats'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  PressScale(
                    onTap: widget.onCallProfile ?? () {},
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: Glass.flood,
                        boxShadow: [
                          BoxShadow(
                            color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.call_rounded, color: Colors.white, size: 19),
                          SizedBox(width: 8),
                          Text('Call driver',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: SpringColors.listCardBGColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: SpringColors.shadeColorTwo)),
            Text(label,
                style: const TextStyle(
                    color: SpringColors.subFontColor, fontSize: 11)),
          ],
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
              icon: const Icon(Icons.lock_rounded, color: SpringColors.shadeColorTwo),
              hintText: 'Password',
              hintStyle:
                  TextStyle(color: SpringColors.subFontColor.withValues(alpha: 0.5)),
              suffixIcon: IconButton(
                icon: Icon(
                  _visible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: SpringColors.subFontColor,
                ),
                onPressed: () => setState(() => _visible = !_visible),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Stack(
            children: [
              Container(height: 8, color: SpringColors.listCardBGColor),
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
                : SpringColors.subFontColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// 11) SPLIT CONFIRM
// ===========================================================================
/// A button that splits into Cancel / Confirm to prevent mistakes.
class SplitConfirm extends StatefulWidget {
  const SplitConfirm({super.key, this.onConfirm});

  final VoidCallback? onConfirm;

  @override
  State<SplitConfirm> createState() => _SplitConfirmState();
}

class _SplitConfirmState extends State<SplitConfirm> {
  int _stage = 0; // 0 = button, 1 = split, 2 = success

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, animation) => ScaleTransition(
            scale: animation,
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: switch (_stage) {
            0 => PressScale(
                key: const ValueKey(0),
                onTap: () => setState(() => _stage = 1),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 17),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: Glass.flood,
                    boxShadow: [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Text('Confirm pickup',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900)),
                ),
              ),
            1 => Row(
                key: const ValueKey(1),
                children: [
                  Expanded(
                    child: PressScale(
                      onTap: () => setState(() => _stage = 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 17),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: SpringColors.listCardBGColor,
                        ),
                        child: const Text('Cancel',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: SpringColors.subFontColor,
                                fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: PressScale(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        setState(() => _stage = 2);
                        widget.onConfirm?.call();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 17),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: Glass.flood,
                        ),
                        child: const Text('Confirm pickup',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                ],
              ),
            _ => Container(
                key: const ValueKey(2),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 17),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: SpringColors.successGreen,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_rounded, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Pickup confirmed',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
          },
        ),
        const SizedBox(height: 10),
        const Text(
          'Pick up Emma at the main gate',
          style: TextStyle(color: SpringColors.subFontColor, fontSize: 12),
        ),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A download button with progress ring and saved state.
class LiveDownloadButton extends StatefulWidget {
  const LiveDownloadButton({super.key, this.onSaved});

  final VoidCallback? onSaved;

  @override
  State<LiveDownloadButton> createState() => _LiveDownloadButtonState();
}

class _LiveDownloadButtonState extends State<LiveDownloadButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  void _start() {
    if (_progress.isAnimating) return;
    if (_progress.value >= 1) {
      _progress.reset();
      return;
    }
    _progress.forward().whenComplete(() {
      if (mounted) {
        HapticFeedback.mediumImpact();
        widget.onSaved?.call();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: _start,
      child: GlassBox(
        radius: 26,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            AnimatedBuilder(
              animation: _progress,
              builder: (context, _) {
                final done = _progress.value >= 1;
                return SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: _progress.value == 0 ? null : _progress.value,
                        strokeWidth: 5,
                        backgroundColor:
                            SpringColors.primaryColor.withValues(alpha: 0.15),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            SpringColors.shadeColorTwo),
                      ),
                      Icon(
                        done
                            ? Icons.check_rounded
                            : Icons.download_rounded,
                        color: done
                            ? SpringColors.successGreen
                            : SpringColors.shadeColorTwo,
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(width: 16),
            Expanded(
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, _) {
                  final done = _progress.value >= 1;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        done ? 'Saved ✓' : 'Download your pass',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      Text(
                        done
                            ? 'December pass saved to your device'
                            : 'December pass · PDF · 240 KB',
                        style: const TextStyle(
                            color: SpringColors.subFontColor, fontSize: 12),
                      ),
                    ],
                  );
                },
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: SpringColors.subFontColor),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// An emoji reaction dock with magnification and a floating burst.
class ReactionDock extends StatefulWidget {
  const ReactionDock({super.key, this.onChanged});

  final ValueChanged<String>? onChanged;

  @override
  State<ReactionDock> createState() => _ReactionDockState();
}

class _ReactionDockState extends State<ReactionDock>
    with SingleTickerProviderStateMixin {
  static const _emojis = ['😍', '🔥', '👏', '😂', '🎉', '❤️'];
  static const _names = ['Love', 'Fire', 'Clap', 'Laugh', 'Party', 'Heart'];
  int _selected = 0;
  double? _hoverX;

  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );
  String _burstEmoji = _emojis[0];
  int _burstSeed = 0;

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  void _spawnBurst() {
    setState(() {
      _burstEmoji = _emojis[_selected];
      _burstSeed++;
    });
    _burst.forward(from: 0);
  }

  void _pickAt(double dx, double width) {
    final slot = width / _emojis.length;
    final i = (dx / slot).floor().clamp(0, _emojis.length - 1);
    if (i != _selected) {
      HapticFeedback.selectionClick();
      setState(() => _selected = i);
      widget.onChanged?.call(_emojis[i]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final slot = c.maxWidth / _emojis.length;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              children: [
                SizedBox(
                  height: 32,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        left: slot * _selected + slot / 2 - 34,
                        top: 0,
                        child: Container(
                          width: 68,
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          decoration: BoxDecoration(
                            color: SpringColors.subFontColor,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: SpringColors.shadeColorTwo
                                    .withValues(alpha: 0.30),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Text(
                              _names[_selected],
                              key: ValueKey<int>(_selected),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                GlassBox(
                  radius: 999,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) {
                      setState(() => _hoverX = d.localPosition.dx);
                      _pickAt(d.localPosition.dx, c.maxWidth - 16);
                    },
                    onTapUp: (_) {
                      setState(() => _hoverX = null);
                      _spawnBurst();
                    },
                    onHorizontalDragUpdate: (d) {
                      setState(() => _hoverX = d.localPosition.dx);
                      _pickAt(d.localPosition.dx, c.maxWidth - 16);
                    },
                    onHorizontalDragEnd: (_) {
                      setState(() => _hoverX = null);
                      _spawnBurst();
                    },
                    onHorizontalDragCancel: () =>
                        setState(() => _hoverX = null),
                    child: SizedBox(
                      height: 58,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutCubic,
                            left: (c.maxWidth - 16) / _emojis.length *
                                    _selected +
                                4,
                            top: 2,
                            bottom: 2,
                            width: (c.maxWidth - 16) / _emojis.length - 8,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.85),
                                    Colors.white.withValues(alpha: 0.40),
                                  ],
                                ),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.95)),
                                boxShadow: [
                                  BoxShadow(
                                    color: SpringColors.primaryColor
                                        .withValues(alpha: 0.25),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              for (var i = 0; i < _emojis.length; i++)
                                Expanded(
                                  child: Builder(
                                    builder: (context) {
                                      final innerSlot =
                                          (c.maxWidth - 16) / _emojis.length;
                                      final centre =
                                          innerSlot * i + innerSlot / 2;
                                      final dist = _hoverX == null
                                          ? 999.0
                                          : (_hoverX! - centre).abs();
                                      final magnify = (1.6 -
                                              (dist / innerSlot) * 0.5)
                                          .clamp(1.0, 1.6);
                                      final scale = _hoverX != null
                                          ? magnify
                                          : (i == _selected ? 1.35 : 1.0);
                                      final lift = _hoverX != null
                                          ? (scale - 1) * -14
                                          : (i == _selected ? -5.0 : 0.0);
                                      return Center(
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                              milliseconds: 220),
                                          curve: Curves.easeOutBack,
                                          transform: Matrix4.translationValues(
                                              0, lift, 0),
                                          child: AnimatedScale(
                                            scale: scale,
                                            duration: const Duration(
                                                milliseconds: 220),
                                            curve: Curves.easeOutBack,
                                            child: Text(_emojis[i],
                                                style: const TextStyle(
                                                    fontSize: 27)),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Send a reaction · ${_emojis[_selected]}',
                  style: const TextStyle(
                      color: SpringColors.subFontColor,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
            AnimatedBuilder(
              animation: _burst,
              builder: (context, _) {
                if (_burst.value == 0 || _burst.value >= 1) {
                  return const SizedBox.shrink();
                }
                final baseX = slot * _selected + slot / 2;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var i = 0; i < 14; i++)
                      _particle(i, baseX),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _particle(int i, double baseX) {
    final seed = _burstSeed * 17 + i * 31;
    final drift = math.sin(seed * 1.7) * 90;
    final speed = 0.75 + (math.cos(seed * 2.3).abs() * 0.55);
    final delay = (i % 5) * 0.07;
    final t = ((_burst.value - delay) / (1 - delay)).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(t);
    final x = baseX + drift * eased + math.sin(t * 9 + seed) * 12;
    final y = 70 + eased * 210 * speed;
    final size = 17 + (i % 4) * 5.0;
    return Positioned(
      left: x - size / 2,
      bottom: y,
      child: Opacity(
        opacity: (1 - t).clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: math.sin(seed.toDouble()) * 0.6 * t,
          child: Text(_burstEmoji, style: TextStyle(fontSize: size)),
        ),
      ),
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
                                : SpringColors.subFontColor.withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 12),
        RollingNumber(
          value: _rating,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
        const Text('/5',
            style: TextStyle(color: SpringColors.subFontColor, fontSize: 16)),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// An avatar stack that fans out on tap.
class StudentAvatarStack extends StatefulWidget {
  const StudentAvatarStack({super.key});

  @override
  State<StudentAvatarStack> createState() => _StudentAvatarStackState();
}

class _StudentAvatarStackState extends State<StudentAvatarStack> {
  bool _open = false;
  static const _names = ['Emma', 'Liam', 'Noah', 'Sara', 'Mia', 'Ava', 'Lucas'];
  static const _shades = [
    Color(0xFF4584F7),
    Color(0xFF3570D8),
    Color(0xFF2862BD),
    Color(0xFF1D4E96),
    Color(0xFF143D73),
    Color(0xFF0B3A5D),
    Color(0xFF4584F7),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PressScale(
          onTap: () => setState(() => _open = !_open),
          child: SizedBox(
            height: 56,
            child: Stack(
              children: [
                for (var i = 0; i < 4; i++)
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 460),
                    curve: Curves.easeOutCubic,
                    left: _open ? i * 62.0 : i * 34.0,
                    child: _avatar(_names[i][0], _shades[i]),
                  ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 460),
                  curve: Curves.easeOutCubic,
                  left: _open ? 4 * 62.0 : 4 * 34.0,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: SpringColors.listCardBGColor,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Center(
                      child: Text('+3',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: SpringColors.shadeColorTwo)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Route 4 members',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        const Text('7 members · everyone is on board',
            style: TextStyle(color: SpringColors.subFontColor, fontSize: 12)),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 420),
          sizeCurve: Curves.easeOutBack,
          crossFadeState:
              _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          firstChild: const SizedBox(width: double.infinity, height: 0),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _names.length; i++)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: SpringColors.primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(_names[i],
                        style: const TextStyle(
                            color: SpringColors.shadeColorTwo,
                            fontWeight: FontWeight.w800,
                            fontSize: 12)),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _avatar(String letter, Color color) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: SpringColors.shadeColorTwo.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Center(
        child: Text(letter,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900)),
      ),
    );
  }
}

// ===========================================================================
// 16) BOOKING STEPPER
// ===========================================================================
/// A multi-step booking flow: plan, pay, done.
class BookingStepper extends StatefulWidget {
  const BookingStepper({super.key, this.onBooked});

  final VoidCallback? onBooked;

  @override
  State<BookingStepper> createState() => _BookingStepperState();
}

class _BookingStepperState extends State<BookingStepper> {
  int _step = 0; // 0 Plan, 1 Pay, 2 Done
  static const _labels = ['Plan', 'Pay', 'Done'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          children: [
            Positioned(
              left: 34,
              right: 34,
              top: 24,
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: SpringColors.primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Positioned(
              left: 34,
              top: 24,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 560),
                curve: Curves.easeOutBack,
                height: 5,
                width: _step == 0
                    ? 0
                    : (MediaQuery.sizeOf(context).width - 140) * (_step / 2),
                decoration: BoxDecoration(
                  gradient: Glass.flood,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 3; i++)
                  Column(
                    children: [
                      AnimatedScale(
                        scale: i == _step ? 1.18 : 1,
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutBack,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 380),
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: i <= _step ? Glass.flood : null,
                            color: i <= _step ? null : Colors.white,
                            border: Border.all(
                              color: i <= _step
                                  ? Colors.white
                                  : SpringColors.primaryColor.withValues(alpha: 0.3),
                              width: 2,
                            ),
                            boxShadow: i <= _step
                                ? [
                                    BoxShadow(
                                      color: SpringColors.shadeColorTwo
                                          .withValues(alpha: 0.35),
                                      blurRadius: 16,
                                      offset: const Offset(0, 7),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: i < _step || _step == 2
                                ? const Icon(Icons.check_rounded,
                                    color: Colors.white)
                                : Text('${i + 1}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 17,
                                      color: i <= _step
                                          ? Colors.white
                                          : SpringColors.subFontColor,
                                    )),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(_labels[i],
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: i <= _step
                                ? SpringColors.shadeColorTwo
                                : SpringColors.subFontColor.withValues(alpha: 0.6),
                          )),
                    ],
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        PressScale(
          onTap: () {
            if (_step < 2) {
              setState(() => _step++);
              if (_step == 2) {
                HapticFeedback.mediumImpact();
                widget.onBooked?.call();
              }
            } else {
              setState(() => _step = 0);
            }
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: _step == 2 ? null : Glass.flood,
              color: _step == 2 ? SpringColors.successGreen : null,
              boxShadow: [
                BoxShadow(
                  color: SpringColors.shadeColorTwo.withValues(alpha: 0.3),
                  blurRadius: 18,
                  offset: const Offset(0, 9),
                ),
              ],
            ),
            child: Text(
              switch (_step) {
                0 => 'Choose a plan →',
                1 => 'Continue to pay →',
                _ => 'Booked ✓ · View again',
              },
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// 17) SKELETON → TRIP CARD
// ===========================================================================
/// A shimmering skeleton that morphs into a content card.
class SkeletonTripCard extends StatefulWidget {
  const SkeletonTripCard({super.key});

  @override
  State<SkeletonTripCard> createState() => _SkeletonTripCardState();
}

class _SkeletonTripCardState extends State<SkeletonTripCard>
    with SingleTickerProviderStateMixin {
  bool _loaded = false;
  Timer? _timer;
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _timer?.cancel();
    setState(() => _loaded = false);
    _timer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _loaded = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _shimmer.dispose();
    super.dispose();
  }

  Widget _bone(double width, double height, {double radius = 10}) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, _) {
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment(-1 + _shimmer.value * 2, 0),
              end: Alignment(0 + _shimmer.value * 2, 0),
              colors: const [
                Color(0xFFE8EEF6),
                Color(0xFFF7FAFF),
                Color(0xFFE8EEF6),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 520),
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.97, end: 1).animate(animation),
              child: child,
            ),
          ),
          child: _loaded
              ? GlassBox(
                  key: const ValueKey('trip'),
                  radius: 28,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: Glass.flood,
                            ),
                            child: const Center(
                              child: Text('A',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900)),
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Emma · Route 4',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900)),
                                Text('School to home · Seat 3 reserved',
                                    style: TextStyle(
                                        color: SpringColors.subFontColor,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: SpringColors.successGreen.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.circle,
                                    size: 8, color: SpringColors.successGreen),
                                SizedBox(width: 5),
                                Text('Live',
                                    style: TextStyle(
                                        color: SpringColors.successGreen,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Your ride has left the school gate. Alex is driving; your stop is two stops away.',
                        style: TextStyle(
                            color: SpringColors.subFontColor, height: 1.45),
                      ),
                    ],
                  ),
                )
              : Container(
                  key: const ValueKey('skeleton'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                        color: SpringColors.primaryColor.withValues(alpha: 0.10)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _bone(50, 50, radius: 999),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _bone(150, 16),
                              const SizedBox(height: 8),
                              _bone(200, 12),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _bone(double.infinity, 13),
                      const SizedBox(height: 8),
                      _bone(230, 13),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 12),
        PressScale(
          onTap: _load,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.refresh_rounded,
                  size: 17, color: SpringColors.shadeColorTwo),
              SizedBox(width: 6),
              Text('Replay loading',
                  style: TextStyle(
                      color: SpringColors.shadeColorTwo,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A bento-style summary grid with an expandable hero card.
class BentoTripSummary extends StatefulWidget {
  const BentoTripSummary({super.key});

  @override
  State<BentoTripSummary> createState() => _BentoTripSummaryState();
}

class _BentoTripSummaryState extends State<BentoTripSummary> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: PressScale(
                onTap: () => setState(() => _open = !_open),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 460),
                  curve: Curves.easeOutBack,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: Glass.flood,
                    boxShadow: [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Next pickup',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      const Text('Tomorrow morning',
                          style: TextStyle(color: Colors.white, fontSize: 14)),
                      const Text('7:40 AM',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w900)),
                      const Text('At your gate · Route 4',
                          style: TextStyle(color: Colors.white, fontSize: 13)),
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 420),
                        sizeCurve: Curves.easeOutBack,
                        crossFadeState: _open
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        firstChild: const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text('Tap for more detail',
                              style: TextStyle(
                                  color: SpringColors.accentYellow,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800)),
                        ),
                        secondChild: const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'The van departs at 7:32 and reaches your gate at 7:40. Seat 3 stays reserved, with Alex driving.',
                            style: TextStyle(color: Colors.white, height: 1.45),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  _tile('Profile', 'Alex', '4.9 ★ · 12 years of experience'),
                  const SizedBox(height: 12),
                  _tile('Seats', '2 protected', 'Emma · Liam'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _tile('Van', 'SPR-2026', 'White / blue · Live GPS')),
            const SizedBox(width: 12),
            Expanded(
                child: _tile('December pass', 'Active ✓', '26 trips remaining')),
          ],
        ),
      ],
    );
  }

  Widget _tile(String label, String value, String sub) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SpringColors.listCardBGColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: SpringColors.subFontColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6)),
          const SizedBox(height: 5),
          Text(value,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w900)),
          Text(sub,
              style:
                  const TextStyle(color: SpringColors.subFontColor, fontSize: 11)),
        ],
      ),
    );
  }
}

// ===========================================================================
// 19) SLIDE TO CONFIRM
// ===========================================================================
/// Slide-to-confirm control for safe, deliberate actions.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({super.key, this.onConfirmed});

  final VoidCallback? onConfirmed;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> {
  double _drag = 0; // 0..1
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const thumb = 56.0;
        final maxX = c.maxWidth - thumb - 8;
        final x = 4 + maxX * _drag;
        return Container(
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: SpringColors.listCardBGColor,
            border: Border.all(color: SpringColors.primaryColor.withValues(alpha: 0.15)),
          ),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: x + thumb,
                child: AnimatedContainer(
                  duration: _drag == 0 || _done
                      ? const Duration(milliseconds: 420)
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: _done ? null : Glass.flood,
                    color: _done ? SpringColors.successGreen : null,
                  ),
                ),
              ),
              Center(
                child: Text(
                  _done ? 'Safe handoff confirmed ✓' : 'Slide to confirm handoff',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: _drag > 0.45 || _done
                        ? Colors.white
                        : SpringColors.subFontColor,
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: _drag == 0 || _done
                    ? const Duration(milliseconds: 420)
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                left: x,
                top: 4,
                child: GestureDetector(
                  onHorizontalDragUpdate: (d) {
                    if (_done) return;
                    setState(() => _drag = (_drag + d.delta.dx / maxX).clamp(0.0, 1.0));
                  },
                  onHorizontalDragEnd: (_) {
                    if (_drag > 0.82) {
                      HapticFeedback.mediumImpact();
                      setState(() {
                        _drag = 1;
                        _done = true;
                      });
                      widget.onConfirmed?.call();
                    } else {
                      setState(() => _drag = 0);
                    }
                  },
                  child: Container(
                    width: thumb,
                    height: thumb,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: SpringColors.shadeColorTwo.withValues(alpha: 0.30),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      _done ? Icons.check_rounded : Icons.chevron_right_rounded,
                      color: _done ? SpringColors.successGreen : SpringColors.shadeColorTwo,
                      size: 30,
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

// ===========================================================================
// ===========================================================================
/// A search button that expands into a full search field.
class QuickSearchExpand extends StatefulWidget {
  const QuickSearchExpand({super.key, this.onSearch});

  final ValueChanged<String>? onSearch;

  @override
  State<QuickSearchExpand> createState() => _QuickSearchExpandState();
}

class _QuickSearchExpandState extends State<QuickSearchExpand> {
  bool _open = false;
  final TextEditingController _controller = TextEditingController();
  final FocusNode _node = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 480),
        curve: Curves.easeOutCubic,
        width: _open ? MediaQuery.sizeOf(context).width - 40 : 56,
        height: 56,
        child: GlassBox(
          radius: 999,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              PressScale(
                onTap: () {
                  setState(() => _open = !_open);
                  if (_open) {
                    _node.requestFocus();
                  } else {
                    _controller.clear();
                    _node.unfocus();
                  }
                },
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: Glass.flood,
                  ),
                  child: Icon(
                    _open ? Icons.close_rounded : Icons.search_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
              if (_open)
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _node,
                    onChanged: widget.onSearch,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Search people or routes...',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A drag-to-reorder list with numbered gradient markers.
class ReorderStops extends StatefulWidget {
  const ReorderStops({super.key, this.onReordered});

  final ValueChanged<List<String>>? onReordered;

  @override
  State<ReorderStops> createState() => _ReorderStopsState();
}

class _ReorderStopsState extends State<ReorderStops> {
  final List<String> _stops = [
    'Emma · Home gate',
    'Liam · Maple Square',
    'Noah · Bus stop',
    'Sara · Central Park',
  ];

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: _stops.length,
      onReorder: (oldIndex, newIndex) {
        setState(() {
          if (newIndex > oldIndex) newIndex--;
          final item = _stops.removeAt(oldIndex);
          _stops.insert(newIndex, item);
        });
        HapticFeedback.selectionClick();
        widget.onReordered?.call(List.of(_stops));
      },
      itemBuilder: (context, i) {
        return Container(
          key: ValueKey<String>(_stops[i]),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: SpringColors.primaryColor.withValues(alpha: 0.14)),
            boxShadow: [
              BoxShadow(
                color: SpringColors.shadeColorTwo.withValues(alpha: 0.07),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: Glass.flood,
                ),
                child: Center(
                  child: Text('${i + 1}',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(_stops[i],
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
              ReorderableDragStartListener(
                index: i,
                child: const Icon(Icons.drag_handle_rounded,
                    color: SpringColors.subFontColor),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Two stacked cards with a rotating swap button between them.
class SwapRouteCard extends StatefulWidget {
  const SwapRouteCard({super.key, this.onSwapped});

  final ValueChanged<bool>? onSwapped;

  @override
  State<SwapRouteCard> createState() => _SwapRouteCardState();
}

class _SwapRouteCardState extends State<SwapRouteCard> {
  bool _swapped = false;

  @override
  Widget build(BuildContext context) {
    final top = _swapped
        ? ('School', 'Sunrise School · Gate 2', Icons.school_rounded)
        : ('Home', 'Home gate · 7:40 AM', Icons.home_rounded);
    final bottom = _swapped
        ? ('Home', 'Home gate · 3:15 PM', Icons.home_rounded)
        : ('School', 'Sunrise School · Gate 2', Icons.school_rounded);
    return Stack(
      alignment: Alignment.centerRight,
      children: [
        Column(
          children: [
            _place(top.$1, top.$2, top.$3, 'Pickup'),
            const SizedBox(height: 12),
            _place(bottom.$1, bottom.$2, bottom.$3, 'Drop'),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(right: 18),
          child: PressScale(
            onTap: () {
              setState(() => _swapped = !_swapped);
              widget.onSwapped?.call(_swapped);
            },
            child: AnimatedRotation(
              turns: _swapped ? 0.5 : 0,
              duration: const Duration(milliseconds: 480),
              curve: Curves.easeOutBack,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: Glass.flood,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: SpringColors.shadeColorTwo.withValues(alpha: 0.40),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.swap_vert_rounded, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _place(String title, String sub, IconData icon, String tag) {
    return GlassBox(
      radius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: SpringColors.primaryColor.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: SpringColors.shadeColorTwo),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.25),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: Column(
                key: ValueKey<String>(title + tag),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w900)),
                  Text(sub,
                      style: const TextStyle(
                          color: SpringColors.subFontColor, fontSize: 12)),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: SpringColors.listCardBGColor,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(tag,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: SpringColors.shadeColorTwo)),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A stat tile with an animated sparkline chart.
class SparklineTile extends StatefulWidget {
  const SparklineTile({
    super.key,
    required this.title,
    required this.value,
    required this.change,
    required this.points,
  });

  final String title;
  final String value;
  final String change;
  final List<double> points;

  @override
  State<SparklineTile> createState() => _SparklineTileState();
}

class _SparklineTileState extends State<SparklineTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final positive = widget.change.startsWith('+');
    return GlassBox(
      radius: 26,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(widget.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: SpringColors.subFontColor,
                        fontSize: 12)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (positive ? SpringColors.successGreen : SpringColors.dangerRed)
                      .withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(widget.change,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: positive
                            ? SpringColors.successGreen
                            : SpringColors.dangerRed)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(widget.value,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          AnimatedBuilder(
            animation: _draw,
            builder: (context, _) => CustomPaint(
              size: const Size(double.infinity, 52),
              painter: _SparklinePainter(widget.points, _draw.value),
            ),
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter(this.points, this.progress);

  final List<double> points;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final maxV = points.reduce(math.max);
    final minV = points.reduce(math.min);
    final range = (maxV - minV) == 0 ? 1.0 : maxV - minV;
    Offset at(int i) => Offset(
          size.width * i / (points.length - 1),
          size.height - 6 - (points[i] - minV) / range * (size.height - 14),
        );
    final count = math.max(2, (points.length * progress).ceil());
    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < count; i++) {
      line.lineTo(at(i).dx, at(i).dy);
    }
    final area = Path.from(line)
      ..lineTo(at(count - 1).dx, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()..color = SpringColors.primaryColor.withValues(alpha: 0.14),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = SpringColors.shadeColorTwo
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < count; i++) {
      canvas.drawCircle(at(i), 3.2, Paint()..color = Colors.white);
      canvas.drawCircle(at(i), 3.2,
          Paint()
            ..color = SpringColors.shadeColorTwo
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.progress != progress || old.points != points;
}

// ===========================================================================
// 24) PASS BALANCE + FAMILY SPLIT
// ===========================================================================
/// A balance card with contributors and a receipt breakdown.
class PassBalanceSplit extends StatefulWidget {
  const PassBalanceSplit({super.key});

  @override
  State<PassBalanceSplit> createState() => _PassBalanceSplitState();
}

class _PassBalanceSplitState extends State<PassBalanceSplit> {
  int _tripsLeft = 26;
  final List<(String, int)> _paid = [('Dad', 1500), ('Mom', 1000)];

  int get _total => _paid.fold(0, (sum, e) => sum + e.$2);

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 30,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('December pass',
              style: TextStyle(
                  color: SpringColors.subFontColor, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              RollingNumber(
                value: _tripsLeft,
                style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w900),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 9, left: 6),
                child: Text('trips remaining',
                    style: TextStyle(
                        color: SpringColors.subFontColor,
                        fontWeight: FontWeight.w700)),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: SpringColors.successGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text('Active ✓',
                    style: TextStyle(
                        color: SpringColors.successGreen,
                        fontWeight: FontWeight.w900,
                        fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              children: [
                Container(height: 10, color: SpringColors.listCardBGColor),
                AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  widthFactor: (_tripsLeft / 40).clamp(0.0, 1.0),
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      gradient: Glass.flood,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (final entry in _paid)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: Glass.flood,
                    ),
                    child: Center(
                      child: Text(entry.$1[0],
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('${entry.$1} contributed',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  Text('+\$${entry.$2}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: SpringColors.shadeColorTwo)),
                ],
              ),
            ),
          const Divider(height: 22),
          Row(
            children: [
              const Icon(Icons.receipt_long_rounded,
                  size: 18, color: SpringColors.subFontColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Named on the receipt · Total \$$_total',
                    style: const TextStyle(
                        color: SpringColors.subFontColor, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          PressScale(
            onTap: () => setState(() => _tripsLeft += 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: Glass.flood,
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 9),
                  ),
                ],
              ),
              child: const Text('Top up together · +10 trips',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Six looping micro-loaders in one glass row.
class LoaderPack extends StatelessWidget {
  const LoaderPack({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _Spin(child: _arcLoader()),
          _Spin(reverse: true, child: _dashedLoader()),
          const _OrbitDot(),
          const _SpokesLoader(),
          _Spin(child: _segmentLoader()),
          const _DotsCircle(),
        ],
      ),
    );
  }

  Widget _arcLoader() => SizedBox(
        width: 40,
        height: 40,
        child: CustomPaint(painter: _ArcPainter(0.72)),
      );

  Widget _dashedLoader() => SizedBox(
        width: 40,
        height: 40,
        child: CustomPaint(painter: _ArcPainter(0.45, dashed: true)),
      );

  Widget _segmentLoader() => SizedBox(
        width: 40,
        height: 40,
        child: CustomPaint(painter: _ArcPainter(0.25, width: 7)),
      );
}

class _Spin extends StatefulWidget {
  const _Spin({required this.child, this.reverse = false});

  final Widget child;
  final bool reverse;

  @override
  State<_Spin> createState() => _SpinState();
}

class _SpinState extends State<_Spin> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: widget.reverse
          ? Tween<double>(begin: 1, end: 0).animate(_c)
          : _c,
      child: widget.child,
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.sweep, {this.dashed = false, this.width = 4.5});

  final double sweep;
  final bool dashed;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final track = Paint()
      ..color = SpringColors.primaryColor.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas.drawCircle(size.center(Offset.zero), size.width / 2 - width / 2, track);
    final arc = Paint()
      ..color = SpringColors.shadeColorTwo
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    if (dashed) {
      for (var i = 0; i < 8; i++) {
        canvas.drawArc(rect.deflate(width / 2), i * math.pi / 4, 0.42, false, arc);
      }
    } else {
      canvas.drawArc(
          rect.deflate(width / 2), -math.pi / 2, math.pi * 2 * sweep, false, arc);
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => false;
}

class _OrbitDot extends StatefulWidget {
  const _OrbitDot();

  @override
  State<_OrbitDot> createState() => _OrbitDotState();
}

class _OrbitDotState extends State<_OrbitDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final angle = _c.value * math.pi * 2;
        return SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: SpringColors.primaryColor.withValues(alpha: 0.25),
                      width: 3),
                ),
              ),
              Transform.translate(
                offset: Offset(math.cos(angle) * 17, math.sin(angle) * 17),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: SpringColors.shadeColorTwo,
                  ),
                ),
              ),
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: SpringColors.accentYellow,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SpokesLoader extends StatefulWidget {
  const _SpokesLoader();

  @override
  State<_SpokesLoader> createState() => _SpokesLoaderState();
}

class _SpokesLoaderState extends State<_SpokesLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => SizedBox(
        width: 40,
        height: 40,
        child: CustomPaint(painter: _SpokesPainter(_c.value)),
      ),
    );
  }
}

class _SpokesPainter extends CustomPainter {
  _SpokesPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final fade = ((i / 8) - t).abs();
      final alpha = (1 - (fade > 0.5 ? 1 - fade : fade) * 1.6).clamp(0.15, 1.0);
      canvas.drawLine(
        centre + Offset(math.cos(angle) * 9, math.sin(angle) * 9),
        centre + Offset(math.cos(angle) * 17, math.sin(angle) * 17),
        Paint()
          ..color = SpringColors.shadeColorTwo.withValues(alpha: alpha)
          ..strokeWidth = 3.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_SpokesPainter old) => old.t != t;
}

class _DotsCircle extends StatefulWidget {
  const _DotsCircle();

  @override
  State<_DotsCircle> createState() => _DotsCircleState();
}

class _DotsCircleState extends State<_DotsCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => SizedBox(
        width: 40,
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (var i = 0; i < 8; i++)
              Transform.translate(
                offset: Offset(
                  math.cos(i * math.pi / 4) * 15,
                  math.sin(i * math.pi / 4) * 15,
                ),
                child: Container(
                  width: 5 + 3 * math.sin((_c.value + i / 8) * math.pi * 2).abs(),
                  height: 5 + 3 * math.sin((_c.value + i / 8) * math.pi * 2).abs(),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: SpringColors.primaryColor.withValues(alpha: 0.85),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A chat typing indicator with bouncing dots.
class TypingDots extends StatefulWidget {
  const TypingDots({super.key});

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: Glass.flood,
          ),
          child: const Center(
            child: Text('R',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18)),
          ),
        ),
        const SizedBox(width: 12),
        GlassBox(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Transform.translate(
                    offset: Offset(
                        0, -5 * math.sin((_c.value - i * 0.16) * math.pi * 2).clamp(0.0, 1.0)),
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: SpringColors.shadeColorTwo,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Text('Alex is typing...',
            style: TextStyle(color: SpringColors.subFontColor, fontSize: 12)),
      ],
    );
  }
}

// ===========================================================================
// 27) PULSE RINGS
// ===========================================================================
/// Expanding pulse rings around a live-location icon.
class PulseRings extends StatefulWidget {
  const PulseRings({super.key});

  @override
  State<PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<PulseRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 110,
          height: 110,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Stack(
              alignment: Alignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  Builder(
                    builder: (context) {
                      final t = (_c.value + i / 3) % 1.0;
                      return Container(
                        width: 46 + t * 62,
                        height: 46 + t * 62,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: SpringColors.primaryColor
                                .withValues(alpha: (1 - t) * 0.55),
                            width: 2.4,
                          ),
                        ),
                      );
                    },
                  ),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: Glass.flood,
                    boxShadow: [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.40),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.directions_bus_rounded,
                      color: Colors.white, size: 27),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Your ride is almost here',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              Text('Please wait at the gate — arriving in 2 minutes',
                  style: TextStyle(color: SpringColors.subFontColor, fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A circular countdown ring with time in the centre.
class CountdownRing extends StatefulWidget {
  const CountdownRing({super.key, this.minutes = 6});

  final int minutes;

  @override
  State<CountdownRing> createState() => _CountdownRingState();
}

class _CountdownRingState extends State<CountdownRing> {
  late int _left = widget.minutes * 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left > 0 && mounted) setState(() => _left--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.minutes * 60;
    final text = '${_left ~/ 60}:${(_left % 60).toString().padLeft(2, '0')}';
    return Row(
      children: [
        SizedBox(
          width: 104,
          height: 104,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: CircularProgressIndicator(
                  value: total == 0 ? 0 : _left / total,
                  strokeWidth: 9,
                  strokeCap: StrokeCap.round,
                  backgroundColor: SpringColors.primaryColor.withValues(alpha: 0.14),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(SpringColors.shadeColorTwo),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(text,
                      style: const TextStyle(
                          fontSize: 23, fontWeight: FontWeight.w900)),
                  const Text('MIN',
                      style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.4,
                          color: SpringColors.subFontColor,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 18),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Time until pickup',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              Text('On Route 4 — your stop is two stops away',
                  style: TextStyle(color: SpringColors.subFontColor, fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A plus button that expands into staggered actions.
class ExpandingActionBar extends StatefulWidget {
  const ExpandingActionBar({super.key, this.onAction});

  final ValueChanged<String>? onAction;

  @override
  State<ExpandingActionBar> createState() => _ExpandingActionBarState();
}

class _ExpandingActionBarState extends State<ExpandingActionBar> {
  bool _open = false;
  static const _actions = [
    (Icons.call_rounded, 'Call'),
    (Icons.chat_bubble_rounded, 'Message'),
    (Icons.navigation_rounded, 'Navigate'),
    (Icons.share_rounded, 'Share'),
  ];

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: GlassBox(
        radius: 999,
        padding: const EdgeInsets.all(6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PressScale(
              onTap: () => setState(() => _open = !_open),
              child: AnimatedRotation(
                turns: _open ? 0.125 : 0,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: Glass.flood,
                  ),
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
                ),
              ),
            ),
            for (var i = 0; i < _actions.length; i++)
              AnimatedContainer(
                duration: Duration(milliseconds: 380 + i * 60),
                curve: Curves.easeOutCubic,
                width: _open ? 62 : 0,
                child: AnimatedOpacity(
                  opacity: _open ? 1 : 0,
                  duration: Duration(milliseconds: 260 + i * 70),
                  child: PressScale(
                    onTap: _open ? () => widget.onAction?.call(_actions[i].$2) : null,
                    child: SizedBox(
                      width: 62,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_actions[i].$1, color: SpringColors.shadeColorTwo),
                          const SizedBox(height: 3),
                          Text(_actions[i].$2,
                              style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: SpringColors.subFontColor)),
                        ],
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

// ===========================================================================
// ===========================================================================
/// A festive card with snow/confetti particles and a gift reveal.
class ParticleGiftCard extends StatefulWidget {
  const ParticleGiftCard({super.key});

  @override
  State<ParticleGiftCard> createState() => _ParticleGiftCardState();
}

class _ParticleGiftCardState extends State<ParticleGiftCard>
    with SingleTickerProviderStateMixin {
  int _mode = 0;
  bool _giftOpen = false;
  late final AnimationController _fall = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Container(
            height: 190,
            width: double.infinity,
            decoration: const BoxDecoration(gradient: Glass.flood),
            child: Stack(
              children: [
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: AnimatedBuilder(
                    animation: _fall,
                    builder: (context, _) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < 12; i++)
                          Container(
                            width: 9,
                            height: 9,
                            margin: EdgeInsets.only(top: (i % 2) * 10.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: SpringColors.accentYellow.withValues(
                                alpha: 0.45 +
                                    0.55 *
                                        math
                                            .sin((_fall.value * 4 + i * 0.7) *
                                                math.pi)
                                            .abs(),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: SpringColors.accentYellow
                                      .withValues(alpha: 0.8),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (_mode != 0)
                  AnimatedBuilder(
                    animation: _fall,
                    builder: (context, _) => Stack(
                      children: [
                        for (var i = 0; i < 42; i++) _particle(i),
                      ],
                    ),
                  ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Festive Mode',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900)),
                      const Text('Snow in winter, confetti when you win',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _modeChip(0, 'Off'),
                          _modeChip(1, 'Snow ❄'),
                          _modeChip(2, 'Confetti 🎉'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        PressScale(
          onTap: () => setState(() => _giftOpen = !_giftOpen),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 560),
            transitionBuilder: (child, animation) {
              final rotate = Tween<double>(begin: math.pi / 2, end: 0)
                  .animate(CurvedAnimation(
                      parent: animation, curve: Curves.easeOutCubic));
              return AnimatedBuilder(
                animation: rotate,
                builder: (context, _) => Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(rotate.value),
                  child: child,
                ),
              );
            },
            child: _giftOpen
                ? Container(
                    key: const ValueKey('open'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 26),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      color: SpringColors.successGreen,
                    ),
                    child: const Column(
                      children: [
                        Text('🎁 5 trips FREE',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900)),
                        Text('Added to your pass',
                            style: TextStyle(color: Colors.white70)),
                      ],
                    ),
                  )
                : Container(
                    key: const ValueKey('closed'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 26),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      color: SpringColors.listCardBGColor,
                      border: Border.all(
                          color: SpringColors.accentYellow.withValues(alpha: 0.7),
                          width: 1.6),
                    ),
                    child: const Column(
                      children: [
                        Text('🎁 Gift card',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w900)),
                        Text('Tap to reveal',
                            style: TextStyle(color: SpringColors.subFontColor)),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _modeChip(int mode, String label) {
    final active = _mode == mode;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: PressScale(
        onTap: () => setState(() => _mode = mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active ? Colors.white : Colors.white.withValues(alpha: 0.22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
          ),
          child: Text(label,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12,
                color: active ? SpringColors.shadeColorTwo : Colors.white,
              )),
        ),
      ),
    );
  }

  Widget _particle(int i) {
    final seed = i * 37.0;
    final xFrac = (math.sin(seed) * 0.5 + 0.5);
    final speed = 0.55 + (i % 5) * 0.14;
    final t = (_fall.value * speed + (i % 7) / 7) % 1.0;
    final sway = math.sin(t * 8 + seed) * 14;
    final isSnow = _mode == 1;
    final colors = [
      SpringColors.accentYellow,
      Colors.white,
      const Color(0xFFFF8FA3),
      const Color(0xFF7EE2B8),
    ];
    return Positioned(
      left: xFrac * 340 + sway,
      top: -12 + t * 205,
      child: Transform.rotate(
        angle: t * 6 + seed,
        child: Container(
          width: isSnow ? 6 : 8,
          height: isSnow ? 6 : 5,
          decoration: BoxDecoration(
            shape: isSnow ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isSnow ? null : BorderRadius.circular(2),
            color: isSnow
                ? Colors.white.withValues(alpha: 0.9)
                : colors[i % colors.length],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A toggle whose knob squashes and stretches in flight.
class ToggleSquash extends StatefulWidget {
  const ToggleSquash({super.key});

  @override
  State<ToggleSquash> createState() => _ToggleSquashState();
}

class _ToggleSquashState extends State<ToggleSquash> {
  bool _on = true;
  bool _moving = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: (_on ? SpringColors.successGreen : SpringColors.dangerRed)
                .withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(_on ? '● ENABLED' : '● DISABLED',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: _on ? SpringColors.successGreen : SpringColors.dangerRed)),
        ),
        const SizedBox(height: 16),
        PressScale(
          onTap: () {
            setState(() {
              _on = !_on;
              _moving = true;
            });
            Future.delayed(const Duration(milliseconds: 380), () {
              if (mounted) setState(() => _moving = false);
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            width: 150,
            height: 72,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: _on ? Glass.flood : null,
              color: _on ? null : SpringColors.subFontColor.withValues(alpha: 0.16),
              boxShadow: _on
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
              alignment: _on ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                width: _moving ? 82 : 60,
                height: 60,
                decoration: const BoxDecoration(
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
        const SizedBox(height: 10),
        Text(_on ? 'Off · Active' : 'Off · Active',
            style: const TextStyle(color: SpringColors.subFontColor, fontSize: 12)),
      ],
    );
  }
}

/// Press-and-hold to confirm a destructive action.
class HoldToConfirm extends StatefulWidget {
  const HoldToConfirm({super.key, this.onConfirmed});

  final VoidCallback? onConfirmed;

  @override
  State<HoldToConfirm> createState() => _HoldToConfirmState();
}

class _HoldToConfirmState extends State<HoldToConfirm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _done = false;

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        if (!_done) _fill.forward();
      },
      onTapUp: (_) {
        if (_fill.value >= 1) {
          HapticFeedback.mediumImpact();
          setState(() => _done = true);
          widget.onConfirmed?.call();
        } else {
          _fill.animateBack(0,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic);
        }
      },
      onTapCancel: () => _fill.animateBack(0,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic),
      child: AnimatedBuilder(
        animation: _fill,
        builder: (context, _) => Container(
          height: 62,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: SpringColors.dangerRed.withValues(alpha: 0.55), width: 1.6),
            color: SpringColors.dangerRed.withValues(alpha: 0.06),
          ),
          child: Stack(
            children: [
              FractionallySizedBox(
                widthFactor: _done ? 1 : _fill.value,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(19),
                    color: _done
                        ? SpringColors.successGreen
                        : SpringColors.dangerRed.withValues(alpha: 0.85),
                  ),
                ),
              ),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_done ? Icons.check_rounded : Icons.delete_rounded,
                        color: _fill.value > 0.4 || _done
                            ? Colors.white
                            : SpringColors.dangerRed),
                    const SizedBox(width: 8),
                    Text(
                      _done
                          ? 'Trip Deleted'
                          : (_fill.value > 0
                              ? 'Keep holding… ${(_fill.value * 100).round()}%'
                              : 'Hold to Delete'),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: _fill.value > 0.4 || _done
                            ? Colors.white
                            : SpringColors.dangerRed,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A button that leans toward your finger as you drag.
class MagneticButton extends StatefulWidget {
  const MagneticButton({super.key});

  @override
  State<MagneticButton> createState() => _MagneticButtonState();
}

class _MagneticButtonState extends State<MagneticButton> {
  Offset _lean = Offset.zero;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onPanUpdate: (d) => setState(() {
          _lean = Offset(
            (_lean.dx + d.delta.dx * 0.35).clamp(-16.0, 16.0),
            (_lean.dy + d.delta.dy * 0.35).clamp(-10.0, 10.0),
          );
        }),
        onPanEnd: (_) => setState(() => _lean = Offset.zero),
        onPanCancel: () => setState(() => _lean = Offset.zero),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          transform: Matrix4.translationValues(_lean.dx, _lean.dy, 0),
          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: Glass.flood,
            boxShadow: [
              BoxShadow(
                color: SpringColors.shadeColorTwo.withValues(alpha: 0.40),
                blurRadius: 24,
                offset: Offset(_lean.dx * 0.6, 12 + _lean.dy * 0.6),
              ),
            ],
          ),
          child: Transform.translate(
            offset: _lean * 0.45,
            child: const Text('Get Started →',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900)),
          ),
        ),
      ),
    );
  }
}

/// Tabs with an elastic gliding pill indicator.
class TapPillGlide extends StatefulWidget {
  const TapPillGlide({super.key});

  @override
  State<TapPillGlide> createState() => _TapPillGlideState();
}

class _TapPillGlideState extends State<TapPillGlide> {
  int _index = 1;
  static const _labels = ['Design', 'Motion', 'Code', 'Ship'];

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 999,
      padding: const EdgeInsets.all(5),
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / _labels.length;
          return SizedBox(
            height: 48,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 560),
                  curve: Curves.easeOutBack,
                  left: _index * slot + 2,
                  top: 0,
                  bottom: 0,
                  width: slot - 4,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: Glass.flood,
                      boxShadow: [
                        BoxShadow(
                          color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < _labels.length; i++)
                      Expanded(
                        child: PressScale(
                          onTap: () => setState(() => _index = i),
                          child: Center(
                            child: Text(_labels[i],
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: i == _index
                                      ? Colors.white
                                      : SpringColors.subFontColor
                                          .withValues(alpha: 0.65),
                                )),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ===========================================================================
// 33) BUTTON TO PROGRESS + COPY-TO-CHECK
// ===========================================================================
/// A button that morphs into a progress bar, then success.
class ButtonToProgress extends StatefulWidget {
  const ButtonToProgress({super.key});

  @override
  State<ButtonToProgress> createState() => _ButtonToProgressState();
}

class _ButtonToProgressState extends State<ButtonToProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _p = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  int _stage = 0; // 0 button, 1 progress, 2 done

  @override
  void dispose() {
    _p.dispose();
    super.dispose();
  }

  void _start() {
    if (_stage == 1) return;
    if (_stage == 2) {
      setState(() => _stage = 0);
      _p.reset();
      return;
    }
    setState(() => _stage = 1);
    _p.forward(from: 0).whenComplete(() {
      if (mounted) {
        HapticFeedback.mediumImpact();
        setState(() => _stage = 2);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedBuilder(
          animation: _p,
          builder: (context, _) => Column(
            children: [
              if (_stage == 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Preparing your pass…',
                          style: TextStyle(color: SpringColors.subFontColor)),
                      Text('${(_p.value * 100).round()}%',
                          style: const TextStyle(fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              PressScale(
                onTap: _start,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 480),
                  curve: Curves.easeOutCubic,
                  width: double.infinity,
                  height: _stage == 1 ? 16 : 58,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: SpringColors.listCardBGColor,
                  ),
                  child: Stack(
                    children: [
                      FractionallySizedBox(
                        widthFactor: _stage == 0
                            ? 1
                            : (_stage == 2 ? 1 : _p.value.clamp(0.04, 1.0)),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: _stage == 2 ? null : Glass.flood,
                            color: _stage == 2 ? SpringColors.successGreen : null,
                          ),
                        ),
                      ),
                      if (_stage != 1)
                        Center(
                          child: Text(
                            _stage == 2 ? '✓ Deployed' : 'Deploy Build',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w900),
                          ),
                        ),
                    ],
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

/// A copy button that flips to a check when copied.
class CopyToCheck extends StatefulWidget {
  const CopyToCheck({super.key});

  @override
  State<CopyToCheck> createState() => _CopyToCheckState();
}

class _CopyToCheckState extends State<CopyToCheck> {
  bool _copied = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          const Expanded(
            child: Text('springui.dev/track/route-4',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: SpringColors.subFontColor)),
          ),
          PressScale(
            onTap: () {
              Clipboard.setData(
                  const ClipboardData(text: 'springui.dev/track/route-4'));
              setState(() => _copied = true);
              _timer?.cancel();
              _timer = Timer(const Duration(seconds: 2), () {
                if (mounted) setState(() => _copied = false);
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutBack,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: _copied ? null : Glass.flood,
                color: _copied ? SpringColors.successGreen : null,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: Row(
                  key: ValueKey<bool>(_copied),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_copied ? Icons.check_rounded : Icons.copy_rounded,
                        color: Colors.white, size: 17),
                    const SizedBox(width: 6),
                    Text(_copied ? 'Copied!' : 'Copy',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A menu that scales open from the exact tap origin.
class OriginMenu extends StatefulWidget {
  const OriginMenu({super.key});

  @override
  State<OriginMenu> createState() => _OriginMenuState();
}

class _OriginMenuState extends State<OriginMenu> {
  bool _open = false;
  Alignment _origin = Alignment.topLeft;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _menuButton(Alignment.topLeft),
            _menuButton(Alignment.topRight),
          ],
        ),
        const SizedBox(height: 12),
        AnimatedScale(
          scale: _open ? 1 : 0.6,
          alignment: _origin,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: _open ? 1 : 0,
            duration: const Duration(milliseconds: 260),
            child: Container(
              width: 230,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: SpringColors.primaryColor.withValues(alpha: 0.16)),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.18),
                    blurRadius: 26,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _menuItem(Icons.edit_rounded, 'Rename Layer', '⌘R'),
                  _menuItem(Icons.copy_rounded, 'Duplicate', '⌘D'),
                  _menuItem(Icons.palette_rounded, 'Copy Styles', '⌥C'),
                  _menuItem(Icons.delete_rounded, 'Delete', '⌫',
                      danger: true),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _menuButton(Alignment origin) {
    return PressScale(
      onTap: () => setState(() {
        _origin = origin;
        _open = !_open;
      }),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: SpringColors.listCardBGColor,
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Icon(Icons.more_horiz_rounded, color: SpringColors.subFontColor),
      ),
    );
  }

  Widget _menuItem(IconData icon, String label, String shortcut,
      {bool danger = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon,
              size: 18,
              color: danger ? SpringColors.dangerRed : SpringColors.subFontColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: danger ? SpringColors.dangerRed : SpringColors.fontColor)),
          ),
          Text(shortcut,
              style: const TextStyle(color: SpringColors.subFontColor, fontSize: 12)),
        ],
      ),
    );
  }
}

/// An accordion with spring height and exit-first collapse.
class AccordionReveal extends StatefulWidget {
  const AccordionReveal({super.key});

  @override
  State<AccordionReveal> createState() => _AccordionRevealState();
}

class _AccordionRevealState extends State<AccordionReveal> {
  int _open = 0;
  static const _items = [
    ('Spring-Driven Height',
        'Height expands smoothly while text fades in late, so nothing clips at the edges.'),
    ('Exit-First Collapse',
        'On close, the inner text exits first, then the container collapses.'),
    ('Zero Layout Jank', 'Neighbouring cards stay put — no layout jank.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < _items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassBox(
              radius: 22,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: Column(
                children: [
                  PressScale(
                    onTap: () => setState(() => _open = _open == i ? -1 : i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(_items[i].$1,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900, fontSize: 15)),
                          ),
                          AnimatedRotation(
                            turns: _open == i ? 0.5 : 0,
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutBack,
                            child: const Icon(Icons.keyboard_arrow_down_rounded,
                                color: SpringColors.subFontColor),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 460),
                    sizeCurve: Curves.easeOutCubic,
                    crossFadeState: _open == i
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    firstChild: const SizedBox(width: double.infinity, height: 0),
                    secondChild: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(_items[i].$2,
                            style: const TextStyle(
                                color: SpringColors.subFontColor, height: 1.45)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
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
                            color: SpringColors.listCardBGColor,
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
                          color: SpringColors.listCardBGColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: _value,
                        child: Container(
                          height: 7,
                          decoration: BoxDecoration(
                            gradient: Glass.flood,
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
                            color: SpringColors.subFontColor.withValues(alpha: 0.4),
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
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Intro', style: TextStyle(fontSize: 11, color: SpringColors.subFontColor)),
              Text('Hook', style: TextStyle(fontSize: 11, color: SpringColors.subFontColor)),
              Text('Demo', style: TextStyle(fontSize: 11, color: SpringColors.subFontColor)),
              Text('Outro', style: TextStyle(fontSize: 11, color: SpringColors.subFontColor)),
            ],
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A heart filled with sloshing liquid as likes grow.
class LiquidHeart extends StatefulWidget {
  const LiquidHeart({super.key});

  @override
  State<LiquidHeart> createState() => _LiquidHeartState();
}

class _LiquidHeartState extends State<LiquidHeart>
    with SingleTickerProviderStateMixin {
  bool _liked = false;
  int _likes = 248;
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PressScale(
        onTap: () {
          setState(() {
            _liked = !_liked;
            _likes += _liked ? 1 : -1;
          });
          if (_liked) {
            HapticFeedback.mediumImpact();
            _fill.forward(from: 0);
          } else {
            _fill.reverse();
          }
        },
        child: GlassBox(
          radius: 30,
          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _fill,
                builder: (context, _) => SizedBox(
                  width: 104,
                  height: 96,
                  child: CustomPaint(
                    painter: _HeartPainter(_fill.value),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: SpringColors.listCardBGColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('LIKES  $_likes',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                        fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeartPainter extends CustomPainter {
  _HeartPainter(this.t);

  final double t;

  Path _heart(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.5, h * 0.92)
      ..cubicTo(w * 0.05, h * 0.62, w * 0.02, h * 0.28, w * 0.24, h * 0.12)
      ..cubicTo(w * 0.40, h * 0.0, w * 0.5, h * 0.10, w * 0.5, h * 0.22)
      ..cubicTo(w * 0.5, h * 0.10, w * 0.60, h * 0.0, w * 0.76, h * 0.12)
      ..cubicTo(w * 0.98, h * 0.28, w * 0.95, h * 0.62, w * 0.5, h * 0.92)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final heart = _heart(size);
    canvas.drawPath(
      heart,
      Paint()..color = SpringColors.dangerRed.withValues(alpha: 0.14),
    );
    canvas.save();
    canvas.clipPath(heart);
    final level = size.height * (1 - t);
    final wave = Path()..moveTo(0, level);
    for (var x = 0.0; x <= size.width; x += 4) {
      wave.lineTo(
          x, level + math.sin(x / 14 + t * 12) * 6 * (1 - t).clamp(0.15, 1.0));
    }
    wave
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(wave, Paint()..color = SpringColors.dangerRed);
    canvas.restore();
    canvas.drawPath(
      heart,
      Paint()
        ..color = SpringColors.dangerRed
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_HeartPainter old) => old.t != t;
}

// ===========================================================================
// ===========================================================================
/// A card that morphs in place into its detail view.
class SharedMorphCard extends StatefulWidget {
  const SharedMorphCard({super.key});

  @override
  State<SharedMorphCard> createState() => _SharedMorphCardState();
}

class _SharedMorphCardState extends State<SharedMorphCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => setState(() => _open = !_open),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 560),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: _open ? Glass.flood : null,
          color: _open ? null : Colors.white,
          border: Border.all(color: SpringColors.primaryColor.withValues(alpha: 0.16)),
          boxShadow: [
            BoxShadow(
              color: SpringColors.shadeColorTwo.withValues(alpha: 0.20),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 560),
                  curve: Curves.easeOutCubic,
                  width: _open ? 74 : 54,
                  height: _open ? 74 : 54,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: _open
                        ? const LinearGradient(colors: [
                            SpringColors.accentYellow,
                            Color(0xFFFF8FA3),
                          ])
                        : Glass.flood,
                  ),
                  child: const Icon(Icons.directions_bus_rounded,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ROUTE 4',
                          style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.3,
                              fontWeight: FontWeight.w900,
                              color: _open
                                  ? Colors.white70
                                  : SpringColors.shadeColorTwo)),
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 400),
                        style: TextStyle(
                          fontSize: _open ? 25 : 18,
                          fontWeight: FontWeight.w900,
                          color: _open ? Colors.white : SpringColors.fontColor,
                        ),
                        child: const Text('Morning Trip'),
                      ),
                      Text('Alex · 7:40 AM',
                          style: TextStyle(
                              color: _open
                                  ? Colors.white70
                                  : SpringColors.subFontColor,
                              fontSize: 12)),
                    ],
                  ),
                ),
                Icon(_open ? Icons.close_rounded : Icons.chevron_right_rounded,
                    color: _open ? Colors.white : SpringColors.subFontColor),
              ],
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 500),
              sizeCurve: Curves.easeOutCubic,
              crossFadeState:
                  _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity, height: 0),
              secondChild: const Padding(
                padding: EdgeInsets.only(top: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your ride has left the school gate. Emma is in Seat 3 and home is two stops away. Live tracking is on.',
                      style: TextStyle(color: Colors.white, height: 1.5),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.play_circle_fill_rounded, color: Colors.white),
                        SizedBox(width: 8),
                        Text('View live',
                            style: TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Rubber-band overscroll with a staggered list cascade.
class OverscrollCascade extends StatefulWidget {
  const OverscrollCascade({super.key});

  @override
  State<OverscrollCascade> createState() => _OverscrollCascadeState();
}

class _OverscrollCascadeState extends State<OverscrollCascade> {
  double _pull = 0;
  int _shown = 0;
  static const _rows = [
    ('Design Tokens Updated', 'Typography & color scales', '+0ms'),
    ('Spring Physics Engine', 'Analytical harmonic solver', '+50ms'),
    ('Gesture Recognizers', 'Velocity & rubber-band math', '+100ms'),
    ('Shared Element Bounds', 'Zero-cut FLIP morphing', '+150ms'),
    ('Haptic Detent Ticks', 'Chapter snap feedback', '+200ms'),
    ('Reduced Motion Ready', 'Accessible fallback timing', '+250ms'),
  ];

  void _replay() {
    setState(() => _shown = 0);
    for (var i = 1; i <= _rows.length; i++) {
      Future.delayed(Duration(milliseconds: 50 * i), () {
        if (mounted) setState(() => _shown = i);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _replay());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onVerticalDragUpdate: (d) => setState(() {
            _pull = (_pull + d.delta.dy * 0.45).clamp(0.0, 64.0);
          }),
          onVerticalDragEnd: (_) => setState(() => _pull = 0),
          child: AnimatedContainer(
            duration: _pull == 0
                ? const Duration(milliseconds: 520)
                : Duration.zero,
            curve: Curves.easeOutBack,
            transform: Matrix4.translationValues(0, _pull, 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                  color: SpringColors.primaryColor.withValues(alpha: 0.14)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Activity Feed',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w900)),
                    ),
                    PressScale(
                      onTap: _replay,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh_rounded,
                              size: 17, color: SpringColors.shadeColorTwo),
                          SizedBox(width: 5),
                          Text('View again',
                              style: TextStyle(
                                  color: SpringColors.shadeColorTwo,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _rows.length; i++)
                  AnimatedOpacity(
                    opacity: i < _shown ? 1 : 0,
                    duration: const Duration(milliseconds: 380),
                    child: AnimatedSlide(
                      offset: i < _shown ? Offset.zero : const Offset(0.08, 0),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 9),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: SpringColors.listCardBGColor,
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: Glass.flood,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_rows[i].$1,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13)),
                                  Text(_rows[i].$2,
                                      style: const TextStyle(
                                          color: SpringColors.subFontColor,
                                          fontSize: 11)),
                                ],
                              ),
                            ),
                            Text(_rows[i].$3,
                                style: const TextStyle(
                                    color: SpringColors.shadeColorTwo,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text('Pull the card down and release — it springs back like a rubber band',
            style: TextStyle(color: SpringColors.subFontColor, fontSize: 12)),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Tabs whose content slides in the direction of travel.
class DirectionalTabs extends StatefulWidget {
  const DirectionalTabs({super.key});

  @override
  State<DirectionalTabs> createState() => _DirectionalTabsState();
}

class _DirectionalTabsState extends State<DirectionalTabs> {
  int _index = 0;
  bool _forward = true;
  static const _labels = ['Overview', 'Metrics', 'Config'];

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < _labels.length; i++)
                Expanded(
                  child: PressScale(
                    onTap: () => setState(() {
                      _forward = i > _index;
                      _index = i;
                    }),
                    child: Column(
                      children: [
                        Text(_labels[i],
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: i == _index
                                  ? SpringColors.shadeColorTwo
                                  : SpringColors.subFontColor.withValues(alpha: 0.6),
                            )),
                        const SizedBox(height: 8),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 380),
                          curve: Curves.easeOutCubic,
                          height: 3.5,
                          width: i == _index ? 54 : 0,
                          decoration: BoxDecoration(
                            gradient: Glass.flood,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 460),
            transitionBuilder: (child, animation) {
              final begin = Offset(_forward ? 0.35 : -0.35, 0);
              return ClipRect(
                child: SlideTransition(
                  position: Tween<Offset>(begin: begin, end: Offset.zero)
                      .animate(CurvedAnimation(
                          parent: animation, curve: Curves.easeOutCubic)),
                  child: FadeTransition(opacity: animation, child: child),
                ),
              );
            },
            child: SizedBox(
              key: ValueKey<int>(_index),
              width: double.infinity,
              child: switch (_index) {
                0 => const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DAILY THROUGHPUT',
                          style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w900,
                              color: SpringColors.subFontColor)),
                      SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _Bar(34), _Bar(58), _Bar(44), _Bar(72),
                          _Bar(54), _Bar(82), _Bar(66),
                        ],
                      ),
                    ],
                  ),
                1 => const Column(
                    children: [
                      _ConfigRow('Spring Transitions', true),
                      _ConfigRow('GPU Acceleration', true),
                      _ConfigRow('Debug Telemetry', false),
                    ],
                  ),
                _ => const Text(
                    'Config: all settings live here. Switch tabs and the content slides in the direction you travelled.',
                    style: TextStyle(color: SpringColors.subFontColor, height: 1.5),
                  ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar(this.height);

  final double height;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          gradient: Glass.flood,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
      ),
    );
  }
}

class _ConfigRow extends StatelessWidget {
  const _ConfigRow(this.label, this.on);

  final String label;
  final bool on;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
          Container(
            width: 46,
            height: 27,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: on ? Glass.flood : null,
              color: on ? null : SpringColors.subFontColor.withValues(alpha: 0.16),
            ),
            child: Align(
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 21,
                height: 21,
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Stacked toasts you can swipe away, with restore.
class ToastStack extends StatefulWidget {
  const ToastStack({super.key});

  @override
  State<ToastStack> createState() => _ToastStackState();
}

class _ToastStackState extends State<ToastStack> {
  final List<(String, String)> _toasts = [
    ('Deploy succeeded', 'Production live across 34 regions'),
    ('Edge cache warmed', '99.4% hit ratio · 12ms median'),
    ('Preferences saved', 'Motion values updated'),
  ];

  @override
  Widget build(BuildContext context) {
    if (_toasts.isEmpty) {
      return PressScale(
        onTap: () => setState(() {
          _toasts.addAll([
            ('Deploy succeeded', 'Production live across 34 regions'),
            ('Edge cache warmed', '99.4% hit ratio · 12ms median'),
            ('Preferences saved', 'Motion values updated'),
          ]);
        }),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: Glass.flood,
          ),
          child: const Text('Show toasts again',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        ),
      );
    }
    return SizedBox(
      height: 118,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          for (var i = _toasts.length - 1; i >= 0; i--)
            Positioned(
              top: i * 13.0,
              left: i * 14.0,
              right: i * 14.0,
              child: Dismissible(
                key: ValueKey<String>(_toasts[i].$1),
                direction: i == 0
                    ? DismissDirection.horizontal
                    : DismissDirection.none,
                onDismissed: (_) => setState(() => _toasts.removeAt(i)),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                  decoration: BoxDecoration(
                    color: SpringColors.subFontColor,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: SpringColors.subFontColor.withValues(alpha: 0.35),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.bolt_rounded,
                            color: SpringColors.accentYellow),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_toasts[i].$1,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900)),
                            Text(_toasts[i].$2,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ),
                      const Text('now',
                          style: TextStyle(color: Colors.white54, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A collapsing parallax hero header over a list.
class ParallaxHeader extends StatefulWidget {
  const ParallaxHeader({super.key});

  @override
  State<ParallaxHeader> createState() => _ParallaxHeaderState();
}

class _ParallaxHeaderState extends State<ParallaxHeader> {
  final ScrollController _scroll = ScrollController();
  double _offset = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (mounted) setState(() => _offset = _scroll.offset);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = (_offset / 150).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 300,
        color: Colors.white,
        child: Stack(
          children: [
            Transform.translate(
              offset: Offset(0, -_offset * 0.38),
              child: Transform.scale(
                scale: 1 + t * 0.12,
                child: Container(
                  height: 190,
                  width: double.infinity,
                  decoration: const BoxDecoration(gradient: Glass.flood),
                  child: Stack(
                    children: [
                      Positioned(
                        right: 26,
                        top: 22,
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 20,
                        bottom: 42,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('EXPEDITION',
                                style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10,
                                    letterSpacing: 1.6,
                                    fontWeight: FontWeight.w900)),
                            Text('Midnight Alps',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (t > 0.05)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 190 - _offset * 0.38,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: t * 7, sigmaY: t * 7),
                  child: const SizedBox.expand(),
                ),
              ),
            ListView(
              controller: _scroll,
              padding: const EdgeInsets.only(top: 168),
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('High-Altitude Ridge Trail',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900)),
                      SizedBox(height: 6),
                      Text(
                        'Scrolling the body at 1.0× while translating the hero at 0.38× creates natural optical depth.',
                        style: TextStyle(
                            color: SpringColors.subFontColor, height: 1.45),
                      ),
                      SizedBox(height: 16),
                      _StatLine('Elevation Gain', '1,420 m'),
                      _StatLine('Camp Summit', '2,410 m'),
                      _StatLine('Trail Distance', '18.4 km'),
                      SizedBox(height: 30),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(color: SpringColors.subFontColor))),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: SpringColors.shadeColorTwo)),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A snackbar with a countdown ring for undo.
class UndoCountdown extends StatefulWidget {
  const UndoCountdown({super.key});

  @override
  State<UndoCountdown> createState() => _UndoCountdownState();
}

class _UndoCountdownState extends State<UndoCountdown> {
  int _seconds = 5;
  bool _undone = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    setState(() {
      _seconds = 5;
      _undone = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_seconds > 0 && mounted) setState(() => _seconds--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          decoration: BoxDecoration(
            color: SpringColors.subFontColor,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: SpringColors.subFontColor.withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: _undone ? 1 : _seconds / 5,
                      strokeWidth: 4,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      valueColor: AlwaysStoppedAnimation<Color>(
                          _undone
                              ? SpringColors.successGreen
                              : SpringColors.accentYellow),
                    ),
                    Text(_undone ? '✓' : '$_seconds',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_undone ? 'Trip restored' : 'Trip deleted',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900)),
                    const Text('Saturday extra trip moved to trash',
                        style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ),
              PressScale(
                onTap: _undone
                    ? _start
                    : () {
                        _timer?.cancel();
                        setState(() => _undone = true);
                      },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: SpringColors.accentYellow,
                  ),
                  child: Text(_undone ? 'View again' : 'Undo',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: SpringColors.subFontColor)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text('UNDO WINDOW · ${(_seconds / 5 * 100).round()}% REMAINING',
            style: const TextStyle(
                fontSize: 11,
                letterSpacing: 1.1,
                color: SpringColors.subFontColor,
                fontWeight: FontWeight.w800)),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A Face ID style scan that unlocks with a green pill.
class FaceIdUnlock extends StatefulWidget {
  const FaceIdUnlock({super.key});

  @override
  State<FaceIdUnlock> createState() => _FaceIdUnlockState();
}

class _FaceIdUnlockState extends State<FaceIdUnlock>
    with SingleTickerProviderStateMixin {
  int _stage = 0; // 0 ready, 1 scanning, 2 unlocked
  late final AnimationController _scan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void dispose() {
    _scan.dispose();
    super.dispose();
  }

  void _start() {
    if (_stage == 1) return;
    if (_stage == 2) {
      setState(() => _stage = 0);
      return;
    }
    setState(() => _stage = 1);
    _scan.forward(from: 0).whenComplete(() {
      if (mounted) {
        HapticFeedback.mediumImpact();
        setState(() => _stage = 2);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PressScale(
        onTap: _start,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 480),
          curve: Curves.easeOutCubic,
          width: _stage == 2 ? 230 : 132,
          height: _stage == 2 ? 64 : 132,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_stage == 2 ? 999 : 38),
            gradient: _stage == 2 ? null : Glass.flood,
            color: _stage == 2 ? SpringColors.successGreen : null,
            boxShadow: [
              BoxShadow(
                color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                blurRadius: 26,
                offset: const Offset(0, 13),
              ),
            ],
          ),
          child: _stage == 2
              ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_rounded, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Unlocked',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w900)),
                  ],
                )
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(Icons.face_rounded,
                        color: Colors.white, size: 62),
                    if (_stage == 1)
                      AnimatedBuilder(
                        animation: _scan,
                        builder: (context, _) => Positioned(
                          top: 14 + _scan.value * 96,
                          left: 16,
                          right: 16,
                          child: Container(
                            height: 3.5,
                            decoration: BoxDecoration(
                              color: SpringColors.accentYellow,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color: SpringColors.accentYellow
                                      .withValues(alpha: 0.9),
                                  blurRadius: 14,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// A save/bookmark button with a magnetic tag.
class MagneticSave extends StatefulWidget {
  const MagneticSave({super.key});

  @override
  State<MagneticSave> createState() => _MagneticSaveState();
}

class _MagneticSaveState extends State<MagneticSave> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        PressScale(
          onTap: () => setState(() => _saved = !_saved),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 460),
            curve: Curves.easeOutBack,
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: _saved ? Glass.flood : null,
              color: _saved ? null : SpringColors.listCardBGColor,
              boxShadow: _saved
                  ? [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.40),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: _saved ? 1.25 : 1,
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    _saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: _saved
                        ? SpringColors.accentYellow
                        : SpringColors.subFontColor,
                  ),
                ),
                const SizedBox(width: 9),
                Text(_saved ? 'Saved' : 'Save',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _saved ? Colors.white : SpringColors.subFontColor)),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 460),
          curve: Curves.easeOutCubic,
          child: _saved
              ? Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    decoration: BoxDecoration(
                      color: SpringColors.listCardBGColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle,
                            size: 9, color: SpringColors.accentYellow),
                        SizedBox(width: 7),
                        Text('Route 4',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// A live call pill with waveform, timer and end control.
class DynamicCall extends StatefulWidget {
  const DynamicCall({super.key});

  @override
  State<DynamicCall> createState() => _DynamicCallState();
}

class _DynamicCallState extends State<DynamicCall>
    with SingleTickerProviderStateMixin {
  bool _connected = true;
  int _seconds = 1;
  Timer? _timer;
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_connected && mounted) setState(() => _seconds++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time =
        '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';
    return Column(
      children: [
        Text(_connected ? 'Alex · Connected' : 'Call ended',
            style: const TextStyle(
                color: SpringColors.successGreen, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              width: _connected ? 250 : 120,
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: SpringColors.subFontColor,
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.subFontColor.withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: _connected
                  ? Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: SpringColors.successGreen,
                          ),
                        ),
                        const SizedBox(width: 14),
                        AnimatedBuilder(
                          animation: _wave,
                          builder: (context, _) => Row(
                            children: [
                              for (var i = 0; i < 9; i++)
                                Container(
                                  width: 4,
                                  height: 8 +
                                      20 *
                                          math
                                              .sin((_wave.value + i * 0.14) *
                                                  math.pi)
                                              .abs(),
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  decoration: BoxDecoration(
                                    color: SpringColors.successGreen,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(time,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900)),
                      ],
                    )
                  : const Center(
                      child: Text('Ended',
                          style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w800)),
                    ),
            ),
            const SizedBox(width: 14),
            PressScale(
              onTap: () => setState(() {
                _connected = !_connected;
                if (_connected) _seconds = 0;
              }),
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _connected
                      ? SpringColors.dangerRed
                      : SpringColors.successGreen,
                  boxShadow: [
                    BoxShadow(
                      color: (_connected
                              ? SpringColors.dangerRed
                              : SpringColors.successGreen)
                          .withValues(alpha: 0.40),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Icon(
                  _connected ? Icons.call_end_rounded : Icons.call_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A macOS-style dock with magnification and tooltips.
class MagneticDock extends StatefulWidget {
  const MagneticDock({super.key});

  @override
  State<MagneticDock> createState() => _MagneticDockState();
}

class _MagneticDockState extends State<MagneticDock> {
  double? _hoverX;
  int _selected = 0;
  static const _icons = [
    Icons.apps_rounded,
    Icons.music_note_rounded,
    Icons.photo_rounded,
    Icons.mail_rounded,
    Icons.map_rounded,
  ];
  static const _names = ['Apps', 'Music', 'Photos', 'Mail', 'Maps'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 34,
          child: _hoverX == null
              ? const SizedBox.shrink()
              : Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                    decoration: BoxDecoration(
                      color: SpringColors.subFontColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(_names[_selected],
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
        ),
        GlassBox(
          radius: 30,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: LayoutBuilder(
            builder: (context, c) {
              final slot = c.maxWidth / _icons.length;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => setState(() {
                  _hoverX = d.localPosition.dx;
                  _selected =
                      (d.localPosition.dx / slot).floor().clamp(0, 4);
                }),
                onHorizontalDragUpdate: (d) => setState(() {
                  _hoverX = d.localPosition.dx;
                  _selected =
                      (d.localPosition.dx / slot).floor().clamp(0, 4);
                }),
                onHorizontalDragEnd: (_) => setState(() => _hoverX = null),
                child: SizedBox(
                  height: 64,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < _icons.length; i++)
                        Expanded(
                          child: Builder(
                            builder: (context) {
                              final centre = slot * i + slot / 2;
                              final dist = _hoverX == null
                                  ? 999.0
                                  : (_hoverX! - centre).abs();
                              final scale =
                                  (1.55 - (dist / slot) * 0.45).clamp(1.0, 1.55);
                              return Center(
                                child: AnimatedScale(
                                  scale: _hoverX == null ? 1 : scale,
                                  alignment: Alignment.bottomCenter,
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOutBack,
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(15),
                                      gradient:
                                          i == _selected && _hoverX != null
                                              ? Glass.flood
                                              : null,
                                      color: i == _selected && _hoverX != null
                                          ? null
                                          : SpringColors.listCardBGColor,
                                    ),
                                    child: Icon(_icons[i],
                                        color: i == _selected && _hoverX != null
                                            ? Colors.white
                                            : SpringColors.subFontColor),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// A folder that spring-launches, with pin-shortcut support.
class SpringLaunchPin extends StatefulWidget {
  const SpringLaunchPin({super.key});

  @override
  State<SpringLaunchPin> createState() => _SpringLaunchPinState();
}

class _SpringLaunchPinState extends State<SpringLaunchPin> {
  bool _launched = false;
  bool _pinned = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedScale(
          scale: _launched ? 1 : 0.55,
          alignment: Alignment.bottomCenter,
          duration: const Duration(milliseconds: 560),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: _launched ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                    color: SpringColors.primaryColor.withValues(alpha: 0.16)),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.18),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Icon(Icons.folder_rounded,
                      color: SpringColors.accentYellow, size: 34),
                  SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Files',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w900)),
                      Text('Pass, receipts and photos',
                          style: TextStyle(
                              color: SpringColors.subFontColor, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PressScale(
              onTap: () => setState(() => _launched = !_launched),
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(19),
                  gradient: Glass.flood,
                  boxShadow: [
                    BoxShadow(
                      color: SpringColors.shadeColorTwo.withValues(alpha: 0.40),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(Icons.folder_rounded,
                    color: Colors.white, size: 30),
              ),
            ),
            const SizedBox(width: 22),
            PressScale(
              onTap: () {
                HapticFeedback.mediumImpact();
                setState(() => _pinned = !_pinned);
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutBack,
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                      color: _pinned
                          ? SpringColors.accentYellow
                          : SpringColors.listCardBGColor,
                    ),
                    child: Icon(Icons.description_rounded,
                        color: _pinned
                            ? Colors.white
                            : SpringColors.subFontColor,
                        size: 30),
                  ),
                  Positioned(
                    top: -8,
                    right: -8,
                    child: AnimatedScale(
                      scale: _pinned ? 1 : 0.6,
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _pinned
                              ? SpringColors.successGreen
                              : SpringColors.shadeColorTwo,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Icon(
                            _pinned ? Icons.check_rounded : Icons.add_rounded,
                            color: Colors.white,
                            size: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          _pinned ? 'Shortcut pinned ✓' : 'Tap the folder to launch, tap a file to pin it',
          style: const TextStyle(color: SpringColors.subFontColor, fontSize: 12),
        ),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A button with a snow cap that shakes off on tap.
class SnowCapButton extends StatefulWidget {
  const SnowCapButton({super.key});

  @override
  State<SnowCapButton> createState() => _SnowCapButtonState();
}

class _SnowCapButtonState extends State<SnowCapButton> {
  bool _snow = true;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PressScale(
        onTap: () => setState(() => _snow = !_snow),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 17),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: Glass.flood,
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.38),
                    blurRadius: 22,
                    offset: const Offset(0, 11),
                  ),
                ],
              ),
              child: const Text('Shop the holidays →',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900)),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 620),
              curve: Curves.easeOutBack,
              top: _snow ? -13 : -30,
              child: AnimatedOpacity(
                opacity: _snow ? 1 : 0,
                duration: const Duration(milliseconds: 350),
                child: CustomPaint(
                  size: const Size(190, 24),
                  painter: _SnowCapPainter(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SnowCapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(4, size.height);
    for (var x = 4.0; x <= size.width - 4; x += 8) {
      final y = 7 + math.sin(x / 17) * 5 + math.cos(x / 29) * 3;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width - 4, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = SpringColors.primaryColor.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(_SnowCapPainter old) => false;
}

// ===========================================================================
// ===========================================================================
/// A board of 56 looping micro-animations in seven rows.
class MicroBoard56 extends StatefulWidget {
  const MicroBoard56({super.key});

  @override
  State<MicroBoard56> createState() => _MicroBoard56State();
}

class _MicroBoard56State extends State<MicroBoard56>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  static const _rows = [
    'LOADERS', 'DOTS', 'PULSE', 'CONTROLS', 'PROGRESS', 'TIME', 'ICONS',
  ];
  static const _icons = [
    Icons.favorite_rounded, Icons.star_rounded, Icons.bookmark_rounded,
    Icons.notifications_rounded, Icons.search_rounded, Icons.home_rounded,
    Icons.settings_rounded, Icons.share_rounded,
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: BoxDecoration(
        color: SpringColors.subFontColor,
        borderRadius: BorderRadius.circular(30),
      ),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('56 micro animations',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900)),
            const Text('LOOPS FOR YOUR NEXT UI',
                style: TextStyle(
                    color: Colors.white54,
                    fontSize: 9,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            for (var r = 0; r < _rows.length; r++) ...[
              Text(_rows[r],
                  style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 8,
                      letterSpacing: 1.8,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Row(
                children: [
                  for (var i = 0; i < 8; i++)
                    Expanded(child: _cell(r, i)),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  Widget _cell(int row, int i) {
    final t = (_c.value + i * 0.11 + row * 0.05) % 1.0;
    final pulse = 0.72 + 0.28 * math.sin(t * math.pi * 2).abs();
    Widget glyph;
    switch (row) {
      case 0: // LOADERS
        glyph = Transform.rotate(
          angle: t * math.pi * 2,
          child: SizedBox(
            width: 21,
            height: 21,
            child: CustomPaint(
                painter: _ArcPainter(0.3 + (i % 4) * 0.16, width: 2.6)),
          ),
        );
      case 1: // DOTS
        glyph = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var d = 0; d < 3; d++)
              Container(
                width: 4.5,
                height: 4.5,
                margin: const EdgeInsets.symmetric(horizontal: 1.4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(
                      alpha: 0.35 +
                          0.65 *
                              math
                                  .sin((t - d * 0.16) * math.pi * 2)
                                  .abs()),
                ),
              ),
          ],
        );
      case 2: // PULSE
        glyph = Container(
          width: 9 + t * 15,
          height: 9 + t * 15,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
                color: Colors.white.withValues(alpha: (1 - t) * 0.9),
                width: 1.8),
          ),
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: Colors.white),
            ),
          ),
        );
      case 3: // CONTROLS
        glyph = i.isEven
            ? Container(
                width: 27,
                height: 16,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: Colors.white.withValues(alpha: 0.22),
                ),
                child: Align(
                  alignment:
                      t < 0.5 ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                  ),
                ),
              )
            : Icon(
                i % 4 == 1
                    ? Icons.check_box_rounded
                    : Icons.radio_button_checked_rounded,
                color: Colors.white.withValues(alpha: pulse),
                size: 19,
              );
      case 4: // PROGRESS
        glyph = i.isEven
            ? Container(
                width: 27,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: t,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              )
            : SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  value: t,
                  strokeWidth: 2.6,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              );
      case 5: // TIME
        glyph = Transform.rotate(
          angle: t * math.pi * 2,
          child: Icon(
            i.isEven ? Icons.schedule_rounded : Icons.hourglass_top_rounded,
            color: Colors.white.withValues(alpha: pulse),
            size: 19,
          ),
        );
      default: // ICONS
        glyph = Transform.scale(
          scale: pulse,
          child: Icon(_icons[i],
              color: Colors.white.withValues(alpha: 0.55 + pulse * 0.45),
              size: 19),
        );
    }
    return Container(
      height: 37,
      margin: const EdgeInsets.symmetric(horizontal: 2.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(child: glyph),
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
        color: Colors.white,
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
          const Text('How heavy can today get?',
              style: TextStyle(color: SpringColors.subFontColor, fontSize: 12)),
          Text('\$${_amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}',
              style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                width: 54 + _limit * 34,
                height: 54 + _limit * 34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: Glass.flood,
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
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                    const Text('The closer to the limit, the harder it pushes back',
                        style: TextStyle(
                            color: SpringColors.subFontColor, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 9,
              activeTrackColor: SpringColors.accentYellow,
              inactiveTrackColor: SpringColors.listCardBGColor,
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
                  color: _set ? Colors.white : SpringColors.subFontColor,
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
class AppTextField extends StatefulWidget {
  const AppTextField({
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
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField>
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
  void didUpdateWidget(AppTextField old) {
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
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: Colors.white,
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
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      hintText: floated ? widget.hint : null,
                      hintStyle: TextStyle(
                          color: SpringColors.subFontColor.withValues(alpha: 0.45)),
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
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutBack,
                        child: Icon(widget.icon,
                            color: hasError
                                ? SpringColors.dangerRed
                                : (_focused
                                    ? SpringColors.shadeColorTwo
                                    : SpringColors.subFontColor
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
                              : SpringColors.subFontColor.withValues(alpha: 0.6)),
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
                            color: SpringColors.subFontColor.withValues(alpha: 0.6),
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

// 49) APP BUTTON
/// Visual state of an [AppButton].
enum AppButtonState { idle, loading, success }

/// A production primary button with loading and success states.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onTap,
    this.state = AppButtonState.idle,
    this.icon,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onTap;
  final AppButtonState state;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && state == AppButtonState.idle;
    return PressScale(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        height: 58,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: state == AppButtonState.success || danger
              ? null
              : (enabled ? Glass.flood : null),
          color: state == AppButtonState.success
              ? SpringColors.successGreen
              : (danger
                  ? SpringColors.dangerRed
                  : (enabled
                      ? null
                      : SpringColors.subFontColor.withValues(alpha: 0.18))),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: (danger
                            ? SpringColors.dangerRed
                            : SpringColors.shadeColorTwo)
                        .withValues(alpha: 0.38),
                    blurRadius: 22,
                    offset: const Offset(0, 11),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: switch (state) {
              AppButtonState.loading => const SizedBox(
                  key: ValueKey<String>('loading'),
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                      strokeWidth: 3, color: Colors.white),
                ),
              AppButtonState.success => const Row(
                  key: ValueKey<String>('success'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, color: Colors.white),
                    SizedBox(width: 9),
                    Text('Done',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900)),
                  ],
                ),
              AppButtonState.idle => Row(
                  key: const ValueKey<String>('idle'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: Colors.white, size: 20),
                      const SizedBox(width: 9),
                    ],
                    Text(label,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900)),
                  ],
                ),
            },
          ),
        ),
      ),
    );
  }
}

// 50) APP BOTTOM SHEET
/// Shows a modal bottom sheet with drag handle and spring motion.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: SpringColors.subFontColor.withValues(alpha: 0.45),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 46,
                height: 5,
                decoration: BoxDecoration(
                  color: SpringColors.subFontColor.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            if (title != null) ...[
              const SizedBox(height: 18),
              Text(title,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w900)),
            ],
            const SizedBox(height: 14),
            builder(context),
          ],
        ),
      ),
    ),
  );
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
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: i == _index ? Glass.flood : null,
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
                      const SizedBox(height: 9),
                      Text(_children[i].$1,
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: i == _index
                                  ? Colors.white
                                  : SpringColors.fontColor)),
                      Text(_children[i].$2,
                          style: TextStyle(
                              fontSize: 10,
                              color: i == _index
                                  ? Colors.white70
                                  : SpringColors.subFontColor)),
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
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutBack,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: selected ? Glass.flood : null,
                    color: selected
                        ? null
                        : (booked
                            ? SpringColors.subFontColor.withValues(alpha: 0.12)
                            : SpringColors.listCardBGColor),
                  ),
                  child: Center(
                    child: booked
                        ? Icon(Icons.close_rounded,
                            color: SpringColors.subFontColor.withValues(alpha: 0.45))
                        : Text('$seat',
                            style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: selected
                                    ? Colors.white
                                    : SpringColors.subFontColor)),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _Legend(SpringColors.primaryColor, 'Yours'),
              _Legend(SpringColors.listCardBGColor, 'Available'),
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
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: SpringColors.subFontColor)),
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
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: i == _day ? Glass.flood : null,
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
                                      : SpringColors.subFontColor)),
                          const SizedBox(height: 3),
                          Text(_days[i].$2,
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: i == _day
                                      ? Colors.white
                                      : SpringColors.fontColor)),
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
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: i == _slot ? Glass.flood : null,
                    color: i == _slot ? null : SpringColors.listCardBGColor,
                  ),
                  child: Text(_slots[i],
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: i == _slot
                              ? Colors.white
                              : SpringColors.subFontColor)),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// 54) LIVE ROUTE TIMELINE
/// A live route timeline with a moving marker and ETA.
class LiveRouteTimeline extends StatefulWidget {
  const LiveRouteTimeline({super.key});

  @override
  State<LiveRouteTimeline> createState() => _LiveRouteTimelineState();
}

class _LiveRouteTimelineState extends State<LiveRouteTimeline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _p = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat();
  static const _stops = [
    ('School Gate', '3:05 PM'),
    ('Maple Square', '3:12 PM'),
    ('Central Park', '3:18 PM'),
    ('Home', '3:25 PM'),
  ];

  @override
  void dispose() {
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: AnimatedBuilder(
        animation: _p,
        builder: (context, _) {
          final progress = _p.value;
          final current = (progress * _stops.length).floor().clamp(0, 3);
          return Column(
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: SpringColors.successGreen.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text('● LIVE',
                        style: TextStyle(
                            color: SpringColors.successGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 10),
                  const Text('Route 4 · Heading home',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                  const Spacer(),
                  Text('${(20 - progress * 20).ceil()} min',
                      style: const TextStyle(
                          color: SpringColors.shadeColorTwo,
                          fontWeight: FontWeight.w900,
                          fontSize: 17)),
                ],
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < _stops.length; i++)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          width: i == current ? 34 : 24,
                          height: i == current ? 34 : 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: i <= current ? Glass.flood : null,
                            color: i <= current
                                ? null
                                : SpringColors.listCardBGColor,
                          ),
                          child: Icon(
                            i < current
                                ? Icons.check_rounded
                                : (i == current
                                    ? Icons.directions_bus_rounded
                                    : Icons.location_on_rounded),
                            size: i == current ? 19 : 14,
                            color: i <= current
                                ? Colors.white
                                : SpringColors.subFontColor.withValues(alpha: 0.5),
                          ),
                        ),
                        if (i < _stops.length - 1)
                          Container(
                            width: 3.5,
                            height: 34,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: i < current
                                  ? SpringColors.primaryColor
                                  : SpringColors.listCardBGColor,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(_stops[i].$1,
                                  style: TextStyle(
                                      fontWeight: i == current
                                          ? FontWeight.w900
                                          : FontWeight.w700,
                                      color: i <= current
                                          ? SpringColors.fontColor
                                          : SpringColors.subFontColor)),
                            ),
                            Text(_stops[i].$2,
                                style: const TextStyle(
                                    color: SpringColors.subFontColor,
                                    fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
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
                          : SpringColors.subFontColor.withValues(alpha: 0.35),
                      width: 1.8,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(correct ? '✓ Unlocked' : 'Demo PIN: 1234',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: correct
                    ? SpringColors.successGreen
                    : SpringColors.subFontColor)),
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

/// An expandable price breakdown with a rolling total.
class FareBreakdown extends StatefulWidget {
  const FareBreakdown({super.key});

  @override
  State<FareBreakdown> createState() => _FareBreakdownState();
}

class _FareBreakdownState extends State<FareBreakdown> {
  bool _open = false;
  static const _rows = [
    ('Monthly pass', '\$250'),
    ('Sibling discount', '−\$25'),
    ('Tax (5%)', '\$11'),
  ];

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 26,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          PressScale(
            onTap: () => setState(() => _open = !_open),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total due',
                          style: TextStyle(
                              color: SpringColors.subFontColor, fontSize: 12)),
                      Text('\$236',
                          style: TextStyle(
                              fontSize: 27, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  child: const Icon(Icons.keyboard_arrow_down_rounded,
                      color: SpringColors.shadeColorTwo),
                ),
              ],
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 460),
            sizeCurve: Curves.easeOutCubic,
            crossFadeState:
                _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                children: [
                  for (final row in _rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                              child: Text(row.$1,
                                  style: const TextStyle(
                                      color: SpringColors.subFontColor))),
                          Text(row.$2,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  const Divider(height: 22),
                  const Row(
                    children: [
                      Expanded(
                          child: Text('December pass',
                              style: TextStyle(fontWeight: FontWeight.w900))),
                      Text('\$236',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: SpringColors.shadeColorTwo)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 57) EMPTY + ERROR STATE
/// An empty / error state with floating icon and call to action.
class EmptyErrorState extends StatefulWidget {
  const EmptyErrorState({super.key});

  @override
  State<EmptyErrorState> createState() => _EmptyErrorStateState();
}

class _EmptyErrorStateState extends State<EmptyErrorState>
    with SingleTickerProviderStateMixin {
  bool _error = false;
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 30,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _float,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, -7 * _float.value),
              child: child,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Container(
                key: ValueKey<bool>(_error),
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (_error
                          ? SpringColors.dangerRed
                          : SpringColors.primaryColor)
                      .withValues(alpha: 0.13),
                ),
                child: Icon(
                  _error
                      ? Icons.wifi_off_rounded
                      : Icons.directions_bus_rounded,
                  size: 44,
                  color: _error
                      ? SpringColors.dangerRed
                      : SpringColors.shadeColorTwo,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(_error ? 'No connection' : 'No trips today',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 7),
          Text(
            _error
                ? 'Check your connection and try again'
                : 'It is a day off — your ride returns tomorrow at 7:40 AM',
            textAlign: TextAlign.center,
            style: const TextStyle(color: SpringColors.subFontColor, height: 1.45),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 210,
            child: AppButton(
              label: _error ? 'Try again' : 'View schedule',
              icon: _error ? Icons.refresh_rounded : Icons.calendar_month_rounded,
              onTap: () => setState(() => _error = !_error),
            ),
          ),
        ],
      ),
    );
  }
}

/// An offline banner that slides in and out.
class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key});

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  bool _online = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedSlide(
          offset: Offset(0, _online ? -0.4 : 0),
          duration: const Duration(milliseconds: 480),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _online ? 0 : 1,
            duration: const Duration(milliseconds: 350),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: SpringColors.subFontColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.wifi_off_rounded, color: SpringColors.accentYellow),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('You are offline — showing the latest saved information',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        AppButton(
          label: _online ? 'Go offline' : 'Go online',
          onTap: () => setState(() => _online = !_online),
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
                  gradient: message.$2 ? Glass.flood : null,
                  color: message.$2 ? null : SpringColors.listCardBGColor,
                ),
                child: Text(message.$1,
                    style: TextStyle(
                        color: message.$2 ? Colors.white : SpringColors.fontColor,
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
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 17),
                  decoration: BoxDecoration(
                    color: SpringColors.listCardBGColor,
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
                  duration: const Duration(milliseconds: 340),
                  curve: Curves.easeOutBack,
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient:
                        _controller.text.trim().isEmpty ? null : Glass.flood,
                    color: _controller.text.trim().isEmpty
                        ? SpringColors.subFontColor.withValues(alpha: 0.16)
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

// 60) SUCCESS BADGE
/// A scalloped success badge with a confetti burst.
class SuccessBadge extends StatefulWidget {
  const SuccessBadge({super.key});

  @override
  State<SuccessBadge> createState() => _SuccessBadgeState();
}

class _SuccessBadgeState extends State<SuccessBadge>
    with SingleTickerProviderStateMixin {
  int _burst = 0;
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    _pop.forward();
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PressScale(
        onTap: () {
          setState(() => _burst++);
          _pop.forward(from: 0);
        },
        child: SizedBox(
          width: 230,
          height: 190,
          child: AnimatedBuilder(
            animation: _pop,
            builder: (context, _) {
              final t = Curves.easeOutBack.transform(
                  _pop.value.clamp(0.0, 0.55) / 0.55);
              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  for (var i = 0; i < 18; i++)
                    Positioned(
                      left: 115 +
                          math.cos(i * 2.4 + _burst) *
                              96 *
                              Curves.easeOutCubic.transform(_pop.value),
                      top: 72 +
                          math.sin(i * 2.4 + _burst) *
                              66 *
                              Curves.easeOutCubic.transform(_pop.value) +
                          _pop.value * _pop.value * 46,
                      child: Opacity(
                        opacity: (1 - _pop.value).clamp(0.0, 1.0),
                        child: Transform.rotate(
                          angle: _pop.value * 5 + i,
                          child: Container(
                            width: 8,
                            height: 13,
                            decoration: BoxDecoration(
                              color: [
                                SpringColors.primaryColor,
                                SpringColors.accentYellow,
                                SpringColors.successGreen,
                                const Color(0xFFFF8FA3),
                              ][i % 4],
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Transform.scale(
                    scale: t,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 104,
                          height: 104,
                          child: CustomPaint(
                            painter: _ScallopPainter(),
                            child: const Center(
                              child: Icon(Icons.check_rounded,
                                  color: Colors.white, size: 52),
                            ),
                          ),
                        ),
                        const SizedBox(height: 13),
                        const Text('Pass renewed!',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w900)),
                        const Text('December · 40 trips',
                            style: TextStyle(color: SpringColors.subFontColor)),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ScallopPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final path = Path();
    const points = 36;
    for (var i = 0; i <= points; i++) {
      final angle = i / points * math.pi * 2;
      final radius = size.width / 2 - (i.isEven ? 0 : 6);
      final point =
          centre + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
    }
    path.close();
    canvas.drawShadow(path, SpringColors.successGreen.withValues(alpha: 0.5), 14, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF2ECC71), SpringColors.successGreen],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_ScallopPainter old) => false;
}


/// Demo of [AppButton] cycling through its states.
class ButtonDemo extends StatefulWidget {
  const ButtonDemo();

  @override
  State<ButtonDemo> createState() => ButtonDemoState();
}

/// State for [ButtonDemo].
class ButtonDemoState extends State<ButtonDemo> {
  AppButtonState _state = AppButtonState.idle;

  void _run() {
    setState(() => _state = AppButtonState.loading);
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() => _state = AppButtonState.success);
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) setState(() => _state = AppButtonState.idle);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppButton(
            label: 'Log in',
            icon: Icons.login_rounded,
            state: _state,
            onTap: _run),
        const SizedBox(height: 12),
        const AppButton(label: 'Disabled button'),
        const SizedBox(height: 12),
        AppButton(
            label: 'Cancel trip',
            icon: Icons.cancel_rounded,
            danger: true,
            onTap: () {}),
      ],
    );
  }
}



// ===========================================================================
// ===========================================================================

/// A card with drifting aurora colour blobs under frost.
class AuroraMeshCard extends StatefulWidget {
  const AuroraMeshCard({super.key});

  @override
  State<AuroraMeshCard> createState() => _AuroraMeshCardState();
}

class _AuroraMeshCardState extends State<AuroraMeshCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: SizedBox(
        height: 210,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value * math.pi * 2;
            return Stack(
              children: [
                Container(color: SpringColors.shadeColorTwo),
                _blob(Alignment(math.sin(t) * 0.85, math.cos(t * 0.8) * 0.7),
                    SpringColors.primaryColor, 230),
                _blob(
                    Alignment(math.cos(t * 0.7) * 0.9, math.sin(t * 0.9) * 0.75),
                    const Color(0xFF7C5CFF),
                    200),
                _blob(
                    Alignment(math.sin(t * 0.6 + 2) * 0.8,
                        math.cos(t * 0.75 + 1) * 0.8),
                    SpringColors.accentYellow.withValues(alpha: 0.85),
                    150),
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 46, sigmaY: 46),
                  child: Container(color: Colors.white.withValues(alpha: 0.06)),
                ),
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text('AURORA',
                          style: TextStyle(
                              color: Colors.white70,
                              letterSpacing: 2.4,
                              fontSize: 11,
                              fontWeight: FontWeight.w900)),
                      SizedBox(height: 7),
                      Text('Premium Pass',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 29,
                              fontWeight: FontWeight.w900)),
                      Text('A living, colour-shifting card surface',
                          style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _blob(Alignment alignment, Color color, double size) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}

/// A holographic card that tilts in 3D with a moving shine.
class HoloTiltCard extends StatefulWidget {
  const HoloTiltCard({super.key});

  @override
  State<HoloTiltCard> createState() => _HoloTiltCardState();
}

class _HoloTiltCardState extends State<HoloTiltCard> {
  Offset _tilt = Offset.zero;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (d) => setState(() {
        _tilt = Offset(
          (_tilt.dx + d.delta.dx / 160).clamp(-0.42, 0.42),
          (_tilt.dy + d.delta.dy / 160).clamp(-0.42, 0.42),
        );
      }),
      onPanEnd: (_) => setState(() => _tilt = Offset.zero),
      onPanCancel: () => setState(() => _tilt = Offset.zero),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutBack,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0016)
          ..rotateX(-_tilt.dy)
          ..rotateY(_tilt.dx),
        transformAlignment: Alignment.center,
        height: 205,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            begin: Alignment(-1 + _tilt.dx * 2.2, -1),
            end: Alignment(1 + _tilt.dx * 2.2, 1),
            colors: const [
              Color(0xFF1B2A6B),
              SpringColors.shadeColorTwo,
              SpringColors.primaryColor,
              Color(0xFF7C5CFF),
              Color(0xFFFF8FA3),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: SpringColors.shadeColorTwo.withValues(alpha: 0.45),
              blurRadius: 34,
              offset: Offset(_tilt.dx * 44, 18),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: LinearGradient(
                    begin: Alignment(-1 + _tilt.dx * 3, -1),
                    end: Alignment(0.2 + _tilt.dx * 3, 1),
                    colors: [
                      Colors.white.withValues(alpha: 0.38),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shield_rounded, color: Colors.white, size: 30),
                      SizedBox(width: 10),
                      Text('Spring UI',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900)),
                      Spacer(),
                      Icon(Icons.wifi_rounded, color: Colors.white70),
                    ],
                  ),
                  Spacer(),
                  Text('• • • •  2451',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w800)),
                  SizedBox(height: 7),
                  Text('EMMA · ROUTE 4 · SEAT 3',
                      style: TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A FAB that springs its actions out in an arc.
class GooeyFabMenu extends StatefulWidget {
  const GooeyFabMenu({super.key});

  @override
  State<GooeyFabMenu> createState() => _GooeyFabMenuState();
}

class _GooeyFabMenuState extends State<GooeyFabMenu> {
  bool _open = false;
  static const _actions = [
    Icons.call_rounded,
    Icons.message_rounded,
    Icons.location_on_rounded,
    Icons.share_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          for (var i = 0; i < _actions.length; i++)
            AnimatedPositioned(
              duration: Duration(milliseconds: 520 + i * 70),
              curve: Curves.easeOutBack,
              bottom: _open ? 92 : 18,
              left: _open
                  ? MediaQuery.sizeOf(context).width / 2 - 128 + i * 68
                  : MediaQuery.sizeOf(context).width / 2 - 27,
              child: AnimatedScale(
                scale: _open ? 1 : 0.35,
                duration: Duration(milliseconds: 480 + i * 70),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(
                        color: SpringColors.primaryColor.withValues(alpha: 0.2)),
                    boxShadow: [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.18),
                        blurRadius: 18,
                        offset: const Offset(0, 9),
                      ),
                    ],
                  ),
                  child: Icon(_actions[i], color: SpringColors.shadeColorTwo),
                ),
              ),
            ),
          Positioned(
            bottom: 8,
            child: PressScale(
              onTap: () => setState(() => _open = !_open),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 460),
                curve: Curves.easeOutBack,
                width: _open ? 58 : 68,
                height: _open ? 58 : 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: Glass.flood,
                  boxShadow: [
                    BoxShadow(
                      color: SpringColors.shadeColorTwo.withValues(alpha: 0.45),
                      blurRadius: 26,
                      offset: const Offset(0, 13),
                    ),
                  ],
                ),
                child: AnimatedRotation(
                  turns: _open ? 0.375 : 0,
                  duration: const Duration(milliseconds: 460),
                  curve: Curves.easeOutBack,
                  child: const Icon(Icons.add_rounded,
                      color: Colors.white, size: 32),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A circular liquid wave fill with a percentage label.
class LiquidWaveRing extends StatefulWidget {
  const LiquidWaveRing({super.key});

  @override
  State<LiquidWaveRing> createState() => _LiquidWaveRingState();
}

class _LiquidWaveRingState extends State<LiquidWaveRing>
    with TickerProviderStateMixin {
  double _value = 0.68;
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedBuilder(
          animation: _wave,
          builder: (context, _) => SizedBox(
            width: 190,
            height: 190,
            child: CustomPaint(
              painter: _WaveRingPainter(_value, _wave.value),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${(_value * 100).round()}%',
                        style: const TextStyle(
                            fontSize: 38, fontWeight: FontWeight.w900)),
                    const Text('TRIPS LEFT',
                        style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w900,
                            color: SpringColors.subFontColor)),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: SpringColors.primaryColor,
            thumbColor: SpringColors.shadeColorTwo,
          ),
          child: Slider(
            value: _value,
            onChanged: (v) => setState(() => _value = v),
          ),
        ),
      ],
    );
  }
}

class _WaveRingPainter extends CustomPainter {
  _WaveRingPainter(this.value, this.phase);

  final double value;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    final circle = Path()
      ..addOval(Rect.fromCircle(center: centre, radius: radius));
    canvas.drawPath(circle, Paint()..color = SpringColors.listCardBGColor);
    canvas.save();
    canvas.clipPath(circle);
    for (final (alpha, shift, amp) in [(0.35, 0.0, 7.0), (0.9, 2.2, 5.0)]) {
      final level = size.height * (1 - value);
      final path = Path()..moveTo(0, level);
      for (var x = 0.0; x <= size.width; x += 4) {
        path.lineTo(
            x,
            level +
                math.sin(x / 22 + phase * math.pi * 2 + shift) * amp);
      }
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              SpringColors.primaryColor.withValues(alpha: alpha),
              SpringColors.shadeColorTwo.withValues(alpha: alpha),
            ],
          ).createShader(Offset.zero & size),
      );
    }
    canvas.restore();
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..color = SpringColors.primaryColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
  }

  @override
  bool shouldRepaint(_WaveRingPainter old) =>
      old.value != value || old.phase != phase;
}

/// A particle field that flees from your finger.
class ParticleField extends StatefulWidget {
  const ParticleField({super.key});

  @override
  State<ParticleField> createState() => _ParticleFieldState();
}

class _ParticleFieldState extends State<ParticleField>
    with SingleTickerProviderStateMixin {
  Offset? _touch;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanDown: (d) => setState(() => _touch = d.localPosition),
      onPanUpdate: (d) => setState(() => _touch = d.localPosition),
      onPanEnd: (_) => setState(() => _touch = null),
      onPanCancel: () => setState(() => _touch = null),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: 220,
          color: SpringColors.subFontColor,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: _ParticlePainter(_c.value, _touch),
              child: const Center(
                child: Text('Drag to tilt',
                    style: TextStyle(
                        color: Colors.white54, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter(this.t, this.touch);

  final double t;
  final Offset? touch;

  @override
  void paint(Canvas canvas, Size size) {
    final points = <Offset>[];
    for (var i = 0; i < 90; i++) {
      final seed = i * 37.7;
      var x = (seed * 13 % size.width) +
          math.sin(t * math.pi * 2 + seed) * 9;
      var y = (seed * 7 % size.height) +
          math.cos(t * math.pi * 2 + seed * 1.3) * 9;
      if (touch != null) {
        final d = Offset(x, y) - touch!;
        final dist = d.distance;
        if (dist < 92 && dist > 0.1) {
          final push = (92 - dist) / 92 * 52;
          x += d.dx / dist * push;
          y += d.dy / dist * push;
        }
      }
      points.add(Offset(x, y));
    }
    final line = Paint()
      ..color = SpringColors.primaryColor.withValues(alpha: 0.20)
      ..strokeWidth = 1;
    for (var i = 0; i < points.length; i++) {
      for (var j = i + 1; j < points.length; j++) {
        if ((points[i] - points[j]).distance < 54) {
          canvas.drawLine(points[i], points[j], line);
        }
      }
    }
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(
        points[i],
        i % 9 == 0 ? 3.4 : 2,
        Paint()
          ..color = i % 9 == 0
              ? SpringColors.accentYellow
              : Colors.white.withValues(alpha: 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) =>
      old.t != t || old.touch != touch;
}

/// A draggable stacked card deck with fly-off dismissal.
class StackedCardDeck extends StatefulWidget {
  const StackedCardDeck({super.key});

  @override
  State<StackedCardDeck> createState() => _StackedCardDeckState();
}

class _StackedCardDeckState extends State<StackedCardDeck> {
  int _top = 0;
  Offset _drag = Offset.zero;
  static const _cards = [
    ('Route 4', 'Emma · Seat 3', Icons.directions_bus_rounded),
    ('Route 7', 'Noah · Seat 2', Icons.route_rounded),
    ('Route 2', 'Liam · Seat 5', Icons.location_on_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 235,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var depth = 2; depth >= 0; depth--)
            Builder(
              builder: (context) {
                final card = _cards[(_top + depth) % _cards.length];
                final isTop = depth == 0;
                return AnimatedContainer(
                  duration: isTop && _drag != Offset.zero
                      ? Duration.zero
                      : const Duration(milliseconds: 520),
                  curve: Curves.easeOutBack,
                  transform: Matrix4.identity()
                    ..translate(
                        isTop ? _drag.dx : 0.0, depth * 13.0 + (isTop ? _drag.dy : 0))
                    ..rotateZ(isTop ? _drag.dx / 900 : (depth - 1) * 0.035),
                  transformAlignment: Alignment.center,
                  width: 300 - depth * 18,
                  height: 190,
                  child: GestureDetector(
                    onPanUpdate: isTop
                        ? (d) => setState(() => _drag += d.delta)
                        : null,
                    onPanEnd: isTop
                        ? (_) {
                            if (_drag.dx.abs() > 105) {
                              HapticFeedback.selectionClick();
                              setState(() => _top =
                                  (_top + 1) % _cards.length);
                            }
                            setState(() => _drag = Offset.zero);
                          }
                        : null,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        gradient: depth == 0
                            ? Glass.flood
                            : LinearGradient(colors: [
                                SpringColors.primaryColor
                                    .withValues(alpha: 1 - depth * 0.28),
                                SpringColors.shadeColorTwo
                                    .withValues(alpha: 1 - depth * 0.28),
                              ]),
                        boxShadow: [
                          BoxShadow(
                            color: SpringColors.shadeColorTwo
                                .withValues(alpha: 0.32),
                            blurRadius: 28,
                            offset: const Offset(0, 15),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(card.$3, color: Colors.white, size: 38),
                          const Spacer(),
                          Text(card.$1,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w900)),
                          Text(card.$2,
                              style: const TextStyle(color: Colors.white70)),
                          const SizedBox(height: 8),
                          const Text('← drag →',
                              style: TextStyle(
                                  color: Colors.white54, fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Text that scrambles through glyphs into the next word.
class TextScramble extends StatefulWidget {
  const TextScramble({super.key});

  @override
  State<TextScramble> createState() => _TextScrambleState();
}

class _TextScrambleState extends State<TextScramble> {
  static const _words = ['SPRING UI', 'SAFE RIDE', 'LIVE TRACK', 'ON TIME'];
  static const _chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ#%&@';
  int _word = 0;
  String _shown = _words[0];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scramble();
  }

  void _scramble() {
    final target = _words[_word];
    var frame = 0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 42), (timer) {
      frame++;
      final locked = (frame / 3).floor();
      final buffer = StringBuffer();
      for (var i = 0; i < target.length; i++) {
        if (target[i] == ' ' || i < locked) {
          buffer.write(target[i]);
        } else {
          buffer.write(_chars[(frame * 7 + i * 13) % _chars.length]);
        }
      }
      if (mounted) setState(() => _shown = buffer.toString());
      if (locked >= target.length) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () {
        setState(() => _word = (_word + 1) % _words.length);
        _scramble();
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 34),
        decoration: BoxDecoration(
          color: SpringColors.subFontColor,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          children: [
            Text(_shown,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    letterSpacing: 4,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 9),
            const Text('Tap to scramble the word',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

/// A gauge whose needle settles with spring overshoot.
class SpringGauge extends StatefulWidget {
  const SpringGauge({super.key});

  @override
  State<SpringGauge> createState() => _SpringGaugeState();
}

class _SpringGaugeState extends State<SpringGauge> {
  double _value = 0.62;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: _value),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutBack,
          builder: (context, value, _) => SizedBox(
            width: 250,
            height: 165,
            child: CustomPaint(
              painter: _GaugePainter(value),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${(value * 100).round()}',
                        style: const TextStyle(
                            fontSize: 40, fontWeight: FontWeight.w900)),
                    const Text('ON-TIME %',
                        style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w900,
                            color: SpringColors.subFontColor)),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: SpringColors.accentYellow,
            thumbColor: SpringColors.shadeColorTwo,
          ),
          child: Slider(
            value: _value,
            onChanged: (v) => setState(() => _value = v),
          ),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.value);

  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height - 12);
    final radius = size.width / 2 - 16;
    final rect = Rect.fromCircle(center: centre, radius: radius);
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = SpringColors.listCardBGColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 17
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      rect,
      math.pi,
      math.pi * value.clamp(0.0, 1.0),
      false,
      Paint()
        ..shader = Glass.flood.createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 17
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i <= 10; i++) {
      final angle = math.pi + i / 10 * math.pi;
      final outer = centre +
          Offset(math.cos(angle) * (radius + 13),
              math.sin(angle) * (radius + 13));
      final inner = centre +
          Offset(math.cos(angle) * (radius + 5),
              math.sin(angle) * (radius + 5));
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = SpringColors.subFontColor.withValues(alpha: 0.4)
          ..strokeWidth = 2,
      );
    }
    final needleAngle = math.pi + value.clamp(0.0, 1.0) * math.pi;
    final tip = centre +
        Offset(math.cos(needleAngle) * (radius - 24),
            math.sin(needleAngle) * (radius - 24));
    canvas.drawLine(
      centre,
      tip,
      Paint()
        ..color = SpringColors.accentYellow
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(centre, 11, Paint()..color = SpringColors.subFontColor);
    canvas.drawCircle(centre, 5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.value != value;
}

/// A radial menu that blooms actions in a full circle.
class RadialMenu extends StatefulWidget {
  const RadialMenu({super.key});

  @override
  State<RadialMenu> createState() => _RadialMenuState();
}

class _RadialMenuState extends State<RadialMenu> {
  bool _open = false;
  static const _actions = [
    Icons.call_rounded,
    Icons.message_rounded,
    Icons.map_rounded,
    Icons.share_rounded,
    Icons.star_rounded,
    Icons.settings_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var i = 0; i < _actions.length; i++)
            AnimatedContainer(
              duration: Duration(milliseconds: 560 + i * 55),
              curve: Curves.easeOutBack,
              transform: Matrix4.translationValues(
                _open ? math.cos(i / 6 * math.pi * 2 - math.pi / 2) * 92 : 0,
                _open ? math.sin(i / 6 * math.pi * 2 - math.pi / 2) * 92 : 0,
                0,
              ),
              child: AnimatedScale(
                scale: _open ? 1 : 0.3,
                duration: Duration(milliseconds: 520 + i * 55),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(
                        color: SpringColors.primaryColor.withValues(alpha: 0.2)),
                    boxShadow: [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 9),
                      ),
                    ],
                  ),
                  child: Icon(_actions[i], color: SpringColors.shadeColorTwo),
                ),
              ),
            ),
          PressScale(
            onTap: () => setState(() => _open = !_open),
            child: Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: Glass.flood,
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.45),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: AnimatedRotation(
                turns: _open ? 0.375 : 0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutBack,
                child:
                    const Icon(Icons.add_rounded, color: Colors.white, size: 36),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A card with a rotating gradient beam around its border.
class GradientBeamCard extends StatefulWidget {
  const GradientBeamCard({super.key});

  @override
  State<GradientBeamCard> createState() => _GradientBeamCardState();
}

class _GradientBeamCardState extends State<GradientBeamCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        padding: const EdgeInsets.all(2.4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: SweepGradient(
            startAngle: _c.value * math.pi * 2,
            endAngle: _c.value * math.pi * 2 + math.pi * 2,
            colors: const [
              SpringColors.primaryColor,
              SpringColors.accentYellow,
              Color(0xFF7C5CFF),
              SpringColors.primaryColor,
            ],
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: const Row(
            children: [
              Icon(Icons.auto_awesome_rounded,
                  color: SpringColors.accentYellow, size: 34),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Smart route suggestion',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w900)),
                    Text('Traffic is light today — you will arrive 6 minutes early',
                        style: TextStyle(color: SpringColors.subFontColor)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A flip-clock style MM:SS countdown.
class FlipClock extends StatefulWidget {
  const FlipClock({super.key});

  @override
  State<FlipClock> createState() => _FlipClockState();
}

class _FlipClockState extends State<FlipClock> {
  int _seconds = 372;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_seconds > 0 && mounted) setState(() => _seconds--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = (_seconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_seconds % 60).toString().padLeft(2, '0');
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _digit(minutes[0]),
            const SizedBox(width: 8),
            _digit(minutes[1]),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 9),
              child: Text(':',
                  style: TextStyle(
                      fontSize: 38, fontWeight: FontWeight.w900)),
            ),
            _digit(seconds[0]),
            const SizedBox(width: 8),
            _digit(seconds[1]),
          ],
        ),
        const SizedBox(height: 13),
        const Text('UNTIL YOUR RIDE ARRIVES',
            style: TextStyle(
                fontSize: 10,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w900,
                color: SpringColors.subFontColor)),
      ],
    );
  }

  Widget _digit(String digit) {
    return Container(
      width: 58,
      height: 76,
      decoration: BoxDecoration(
        color: SpringColors.subFontColor,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: SpringColors.subFontColor.withValues(alpha: 0.32),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 460),
            transitionBuilder: (child, animation) => RotationXTransition(
              animation: animation,
              child: child,
            ),
            child: Text(digit,
                key: ValueKey<String>(digit),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w900)),
          ),
          Container(
            height: 1.6,
            color: Colors.white.withValues(alpha: 0.16),
          ),
        ],
      ),
    );
  }
}

/// A rotateX transition used by [FlipClock] digits.
class RotationXTransition extends StatelessWidget {
  const RotationXTransition({
    super.key,
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.004)
          ..rotateX((1 - animation.value) * -math.pi / 2),
        child: Opacity(opacity: animation.value, child: child),
      ),
      child: child,
    );
  }
}

/// A button with an organically morphing blob shape.
class MorphBlobButton extends StatefulWidget {
  const MorphBlobButton({super.key});

  @override
  State<MorphBlobButton> createState() => _MorphBlobButtonState();
}

class _MorphBlobButtonState extends State<MorphBlobButton>
    with SingleTickerProviderStateMixin {
  bool _alt = false;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PressScale(
        onTap: () => setState(() => _alt = !_alt),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 620),
              curve: Curves.easeOutCubic,
              width: 215,
              height: 205,
              decoration: BoxDecoration(
                gradient: _alt
                    ? const LinearGradient(colors: [
                        Color(0xFF7C5CFF),
                        Color(0xFFFF8FA3),
                      ])
                    : Glass.flood,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(88 + t * 42),
                  topRight: Radius.circular(128 - t * 44),
                  bottomLeft: Radius.circular(122 - t * 38),
                  bottomRight: Radius.circular(84 + t * 46),
                ),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.42),
                    blurRadius: 34,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.directions_bus_rounded,
                        color: Colors.white, size: 46),
                    SizedBox(height: 9),
                    Text('Book Trip',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}


// ===========================================================================
// ===========================================================================

/// An add-to-cart button with a fly-to-cart animation.
class AddToCartFly extends StatefulWidget {
  const AddToCartFly({super.key});

  @override
  State<AddToCartFly> createState() => _AddToCartFlyState();
}

class _AddToCartFlyState extends State<AddToCartFly>
    with SingleTickerProviderStateMixin {
  int _count = 2;
  late final AnimationController _fly = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 680),
  );

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: SpringColors.accentYellow.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Center(
                    child: Text('🎧', style: TextStyle(fontSize: 32))),
              ),
              const SizedBox(width: 15),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Wireless Headphones',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w900)),
                    Text('\$49 · Free delivery',
                        style: TextStyle(color: SpringColors.subFontColor)),
                  ],
                ),
              ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: SpringColors.listCardBGColor,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: const Icon(Icons.shopping_cart_rounded,
                        color: SpringColors.subFontColor),
                  ),
                  Positioned(
                    top: -8,
                    right: -8,
                    child: AnimatedScale(
                      scale: _fly.isAnimating ? 1.35 : 1,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 25,
                        height: 25,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: SpringColors.dangerRed,
                        ),
                        child: Center(
                          child: Text('$_count',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          AnimatedBuilder(
            animation: _fly,
            builder: (context, _) {
              if (!_fly.isAnimating) return const SizedBox.shrink();
              final t = Curves.easeInOutCubic.transform(_fly.value);
              return Positioned(
                left: 30 + t * 235,
                top: 16 - math.sin(t * math.pi) * 58,
                child: Transform.scale(
                  scale: 1 - t * 0.55,
                  child: const Text('🎧', style: TextStyle(fontSize: 34)),
                ),
              );
            },
          ),
          const SizedBox(height: 84),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AppButton(
              label: 'Add to Cart',
              icon: Icons.add_shopping_cart_rounded,
              onTap: () {
                _fly.forward(from: 0).whenComplete(() {
                  if (mounted) {
                    HapticFeedback.mediumImpact();
                    setState(() => _count++);
                  }
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A notification bell with pendulum swing and badge pop.
class BellRing extends StatefulWidget {
  const BellRing({super.key});

  @override
  State<BellRing> createState() => _BellRingState();
}

class _BellRingState extends State<BellRing>
    with SingleTickerProviderStateMixin {
  int _count = 3;
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PressScale(
        onTap: () {
          _ring.forward(from: 0);
          setState(() => _count++);
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: SpringColors.subFontColor,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.subFontColor.withValues(alpha: 0.4),
                    blurRadius: 26,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: AnimatedBuilder(
                animation: _ring,
                builder: (context, child) => Transform.rotate(
                  angle: math.sin(_ring.value * math.pi * 6) *
                      0.42 *
                      (1 - _ring.value),
                  alignment: Alignment.topCenter,
                  child: child,
                ),
                child: const Icon(Icons.notifications_rounded,
                    color: SpringColors.accentYellow, size: 46),
              ),
            ),
            Positioned(
              top: -9,
              right: -9,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: Container(
                  key: ValueKey<int>(_count),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: SpringColors.dangerRed,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 2.4),
                  ),
                  child: Text('$_count',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w900)),
                ),
              ),
            ),
          ],
        ),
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
                                    : SpringColors.subFontColor
                                        .withValues(alpha: 0.35),
                                width: 2.2,
                              ),
                            ),
                          ),
                          AnimatedScale(
                            scale: i == _index ? 1 : 0,
                            duration: const Duration(milliseconds: 460),
                            curve: Curves.easeOutBack,
                            child: Container(
                              width: 15,
                              height: 15,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: Glass.flood,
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
          const SizedBox(height: 18),
          Row(
            children: [
              const Icon(Icons.volume_down_rounded,
                  color: SpringColors.subFontColor),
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
              const Icon(Icons.volume_up_rounded,
                  color: SpringColors.subFontColor),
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
                          : SpringColors.subFontColor.withValues(alpha: 0.35),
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

/// A looping battery charge animation with percentage.
class BatteryCharge extends StatefulWidget {
  const BatteryCharge({super.key});

  @override
  State<BatteryCharge> createState() => _BatteryChargeState();
}

class _BatteryChargeState extends State<BatteryCharge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final value = Curves.easeInOut.transform(_c.value);
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 230,
                  height: 104,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                        color: SpringColors.subFontColor.withValues(alpha: 0.35),
                        width: 3),
                  ),
                  child: Stack(
                    children: [
                      FractionallySizedBox(
                        widthFactor: value.clamp(0.04, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(colors: [
                              value < 0.3
                                  ? SpringColors.dangerRed
                                  : SpringColors.successGreen,
                              SpringColors.accentYellow,
                            ]),
                          ),
                        ),
                      ),
                      const Center(
                        child: Icon(Icons.bolt_rounded,
                            color: Colors.white, size: 42),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 12,
                  height: 44,
                  decoration: BoxDecoration(
                    color: SpringColors.subFontColor.withValues(alpha: 0.35),
                    borderRadius:
                        const BorderRadius.horizontal(right: Radius.circular(7)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('${(value * 100).round()}% Charging',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w900)),
          ],
        );
      },
    );
  }
}

/// An infinite scrolling marquee ticker.
class MarqueeTicker extends StatefulWidget {
  const MarqueeTicker({super.key});

  @override
  State<MarqueeTicker> createState() => _MarqueeTickerState();
}

class _MarqueeTickerState extends State<MarqueeTicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  static const _items = [
    '✦ PREMIUM UI',
    '✦ SMOOTH ANIMATION',
    '✦ LIQUID GLASS',
    '✦ SPRING PHYSICS',
    '✦ HAPTIC FEEDBACK',
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 62,
        color: SpringColors.subFontColor,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => OverflowBox(
            maxWidth: double.infinity,
            alignment: Alignment.centerLeft,
            child: Transform.translate(
              offset: Offset(-_c.value * 620, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var repeat = 0; repeat < 3; repeat++)
                    for (final item in _items)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 17),
                        child: Text(item,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w900)),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Avatars orbiting a centre on two rings.
class OrbitAvatars extends StatefulWidget {
  const OrbitAvatars({super.key});

  @override
  State<OrbitAvatars> createState() => _OrbitAvatarsState();
}

class _OrbitAvatarsState extends State<OrbitAvatars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat();

  static const _people = ['🧒', '👧', '👦', '👩', '👨', '🧕'];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 255,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final angle = _c.value * math.pi * 2;
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 205,
                height: 205,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: SpringColors.primaryColor.withValues(alpha: 0.3),
                    width: 1.6,
                  ),
                ),
              ),
              Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: SpringColors.accentYellow.withValues(alpha: 0.55),
                    width: 1.6,
                  ),
                ),
              ),
              Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: Glass.flood,
                ),
                child: const Icon(Icons.groups_rounded,
                    color: Colors.white, size: 36),
              ),
              for (var i = 0; i < _people.length; i++)
                Transform.translate(
                  offset: Offset(
                    math.cos(angle + i * math.pi / 3) *
                        (i.isEven ? 102 : 64),
                    math.sin(angle + i * math.pi / 3) *
                        (i.isEven ? 102 : 64),
                  ),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                          color: SpringColors.primaryColor.withValues(alpha: 0.25),
                          width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: SpringColors.shadeColorTwo.withValues(alpha: 0.16),
                          blurRadius: 14,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Center(
                        child: Text(_people[i],
                            style: const TextStyle(fontSize: 24))),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// A surface that ripples from every tap point.
class RippleTapSurface extends StatefulWidget {
  const RippleTapSurface({super.key});

  @override
  State<RippleTapSurface> createState() => _RippleTapSurfaceState();
}

class _RippleTapSurfaceState extends State<RippleTapSurface>
    with TickerProviderStateMixin {
  final List<(Offset, AnimationController)> _ripples = [];

  void _tap(TapDownDetails details) {
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    setState(() => _ripples.add((details.localPosition, controller)));
    controller.forward().whenComplete(() {
      controller.dispose();
      if (mounted) {
        setState(() => _ripples.removeWhere((r) => r.$2 == controller));
      }
    });
  }

  @override
  void dispose() {
    for (final ripple in _ripples) {
      ripple.$2.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _tap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: 215,
          decoration: const BoxDecoration(gradient: Glass.flood),
          child: Stack(
            children: [
              for (final ripple in _ripples)
                AnimatedBuilder(
                  animation: ripple.$2,
                  builder: (context, _) {
                    final t = ripple.$2.value;
                    return Positioned(
                      left: ripple.$1.dx - 150 * t,
                      top: ripple.$1.dy - 150 * t,
                      child: Container(
                        width: 300 * t,
                        height: 300 * t,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: (1 - t) * 0.75),
                            width: 2.4,
                          ),
                          color: Colors.white.withValues(alpha: (1 - t) * 0.13),
                        ),
                      ),
                    );
                  },
                ),
              const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.waves_rounded, color: Colors.white, size: 42),
                    SizedBox(height: 10),
                    Text('Tap anywhere',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A warp-speed starfield painted with streaking stars.
class StarfieldWarp extends StatefulWidget {
  const StarfieldWarp({super.key});

  @override
  State<StarfieldWarp> createState() => _StarfieldWarpState();
}

class _StarfieldWarpState extends State<StarfieldWarp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 225,
        color: const Color(0xFF050B1E),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: _StarfieldPainter(_c.value),
            child: const Center(
              child: Text('WARP',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      letterSpacing: 9,
                      fontWeight: FontWeight.w900)),
            ),
          ),
        ),
      ),
    );
  }
}

class _StarfieldPainter extends CustomPainter {
  _StarfieldPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < 130; i++) {
      final seed = i * 47.3;
      final angle = seed % (math.pi * 2);
      final depth = (seed % 1 + t) % 1;
      final radius = depth * depth * size.width * 0.62;
      final point =
          centre + Offset(math.cos(angle) * radius, math.sin(angle) * radius * 0.62);
      final tail = centre +
          Offset(math.cos(angle) * radius * 0.82,
              math.sin(angle) * radius * 0.62 * 0.82);
      canvas.drawLine(
        tail,
        point,
        Paint()
          ..color = Colors.white.withValues(alpha: depth * 0.9)
          ..strokeWidth = 0.8 + depth * 2.2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_StarfieldPainter old) => old.t != t;
}

/// A card lit by a spotlight that follows your finger.
class SpotlightCard extends StatefulWidget {
  const SpotlightCard({super.key});

  @override
  State<SpotlightCard> createState() => _SpotlightCardState();
}

class _SpotlightCardState extends State<SpotlightCard> {
  Offset _spot = const Offset(0.5, 0.5);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => GestureDetector(
        onPanUpdate: (d) => setState(() {
          _spot = Offset(
            (d.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0),
            (d.localPosition.dy / 215).clamp(0.0, 1.0),
          );
        }),
        child: Container(
          height: 215,
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            color: SpringColors.subFontColor,
            gradient: RadialGradient(
              center: Alignment(_spot.dx * 2 - 1, _spot.dy * 2 - 1),
              radius: 0.95,
              colors: [
                SpringColors.primaryColor.withValues(alpha: 0.85),
                SpringColors.subFontColor,
              ],
            ),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(Icons.flashlight_on_rounded,
                  color: SpringColors.accentYellow, size: 36),
              SizedBox(height: 13),
              Text('Spotlight',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.w900)),
              Text('The light follows your finger',
                  style: TextStyle(color: Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rotating multi-arm fractal spiral.
class FractalSpiral extends StatefulWidget {
  const FractalSpiral({super.key});

  @override
  State<FractalSpiral> createState() => _FractalSpiralState();
}

class _FractalSpiralState extends State<FractalSpiral>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => SizedBox(
          width: 235,
          height: 235,
          child: CustomPaint(painter: _SpiralPainter(_c.value)),
        ),
      ),
    );
  }
}

class _SpiralPainter extends CustomPainter {
  _SpiralPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    for (var arm = 0; arm < 6; arm++) {
      final path = Path();
      for (var i = 0; i <= 90; i++) {
        final p = i / 90;
        final angle = arm * math.pi / 3 + p * math.pi * 3.4 + t * math.pi * 2;
        final radius = p * size.width * 0.46;
        final point = centre +
            Offset(math.cos(angle) * radius, math.sin(angle) * radius);
        i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = [
            SpringColors.primaryColor,
            SpringColors.accentYellow,
            const Color(0xFF7C5CFF),
          ][arm % 3]
              .withValues(alpha: 0.82)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawCircle(centre, 9, Paint()..color = SpringColors.shadeColorTwo);
  }

  @override
  bool shouldRepaint(_SpiralPainter old) => old.t != t;
}

// 85) BREATHING AI ORB
/// A breathing AI orb cycling Listening / Thinking / Speaking.
class BreathingOrb extends StatefulWidget {
  const BreathingOrb({super.key});

  @override
  State<BreathingOrb> createState() => _BreathingOrbState();
}

class _BreathingOrbState extends State<BreathingOrb>
    with SingleTickerProviderStateMixin {
  int _state = 0;
  static const _labels = ['Listening...', 'Thinking...', 'Speaking...'];
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => setState(() => _state = (_state + 1) % 3),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final breath = Curves.easeInOut.transform(_c.value);
              return SizedBox(
                width: 205,
                height: 205,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Container(
                        width: 112 + i * 34 + breath * (16 + i * 9),
                        height: 112 + i * 34 + breath * (16 + i * 9),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: SpringColors.primaryColor
                                .withValues(alpha: 0.34 - i * 0.1),
                            width: 1.7,
                          ),
                        ),
                      ),
                    Container(
                      width: 104 + breath * 15,
                      height: 104 + breath * 15,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: const Alignment(-0.35, -0.4),
                          colors: [
                            Colors.white,
                            SpringColors.primaryColor,
                            SpringColors.shadeColorTwo,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: SpringColors.primaryColor
                                .withValues(alpha: 0.55),
                            blurRadius: 38 + breath * 22,
                          ),
                        ],
                      ),
                      child: Icon(
                        _state == 0
                            ? Icons.mic_rounded
                            : (_state == 1
                                ? Icons.psychology_rounded
                                : Icons.graphic_eq_rounded),
                        color: Colors.white,
                        size: 42,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            child: Text(_labels[_state],
                key: ValueKey<int>(_state),
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w900)),
          ),
          const Text('Tap to change state',
              style: TextStyle(color: SpringColors.subFontColor, fontSize: 12)),
        ],
      ),
    );
  }
}

/// A scrubbable voice waveform with play and pause.
class VoiceWaveform extends StatefulWidget {
  const VoiceWaveform({super.key});

  @override
  State<VoiceWaveform> createState() => _VoiceWaveformState();
}

class _VoiceWaveformState extends State<VoiceWaveform> {
  double _progress = 0.38;
  bool _playing = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      if (_playing && mounted) {
        setState(() => _progress = (_progress + 0.008) % 1);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          PressScale(
            onTap: () => setState(() => _playing = !_playing),
            child: Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: Glass.flood,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  key: ValueKey<bool>(_playing),
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => setState(() =>
                    _progress = (d.localPosition.dx / constraints.maxWidth)
                        .clamp(0.0, 1.0)),
                onHorizontalDragUpdate: (d) => setState(() =>
                    _progress = (d.localPosition.dx / constraints.maxWidth)
                        .clamp(0.0, 1.0)),
                child: SizedBox(
                  height: 62,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 34; i++)
                        Expanded(
                          child: Container(
                            height: 10 +
                                42 *
                                    (0.3 +
                                        0.7 *
                                            math
                                                .sin(i * 1.7)
                                                .abs()),
                            margin: const EdgeInsets.symmetric(horizontal: 1.6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: i / 34 <= _progress
                                  ? SpringColors.shadeColorTwo
                                  : SpringColors.primaryColor
                                      .withValues(alpha: 0.25),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 13),
          Text('0:${(42 * _progress).round().toString().padLeft(2, '0')}',
              style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

/// Rotating circular text around a centre badge.
class CircularTextBadge extends StatefulWidget {
  const CircularTextBadge({super.key});

  @override
  State<CircularTextBadge> createState() => _CircularTextBadgeState();
}

class _CircularTextBadgeState extends State<CircularTextBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 205,
        height: 205,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Transform.rotate(
                angle: _c.value * math.pi * 2,
                child: CustomPaint(
                  size: const Size(205, 205),
                  painter: _CircularTextPainter('PREMIUM • ANIMATION • WIDGETS • '),
                ),
              ),
            ),
            Container(
              width: 82,
              height: 82,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: Glass.flood,
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: Colors.white, size: 38),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircularTextPainter extends CustomPainter {
  _CircularTextPainter(this.text);

  final String text;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 17;
    for (var i = 0; i < text.length; i++) {
      final angle = i / text.length * math.pi * 2 - math.pi / 2;
      canvas.save();
      canvas.translate(
        centre.dx + math.cos(angle) * radius,
        centre.dy + math.sin(angle) * radius,
      );
      canvas.rotate(angle + math.pi / 2);
      final painter = TextPainter(
        text: TextSpan(
          text: text[i],
          style: const TextStyle(
            color: SpringColors.shadeColorTwo,
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CircularTextPainter old) => old.text != text;
}

/// A dot grid that pulls and grows near your finger.
class MagneticDotGrid extends StatefulWidget {
  const MagneticDotGrid({super.key});

  @override
  State<MagneticDotGrid> createState() => _MagneticDotGridState();
}

class _MagneticDotGridState extends State<MagneticDotGrid> {
  Offset? _touch;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanDown: (d) => setState(() => _touch = d.localPosition),
      onPanUpdate: (d) => setState(() => _touch = d.localPosition),
      onPanEnd: (_) => setState(() => _touch = null),
      onPanCancel: () => setState(() => _touch = null),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: 220,
          color: Colors.white,
          child: CustomPaint(
            painter: _DotGridPainter(_touch),
            child: const Center(
              child: Text('Drag to tilt',
                  style: TextStyle(
                      color: SpringColors.subFontColor,
                      fontWeight: FontWeight.w800)),
            ),
          ),
        ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  _DotGridPainter(this.touch);

  final Offset? touch;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 27.0;
    for (var x = gap; x < size.width; x += gap) {
      for (var y = gap; y < size.height; y += gap) {
        var point = Offset(x, y);
        var radius = 2.6;
        var color = SpringColors.primaryColor.withValues(alpha: 0.38);
        if (touch != null) {
          final d = touch! - point;
          final dist = d.distance;
          if (dist < 105 && dist > 0.1) {
            final pull = (105 - dist) / 105;
            point += d / dist * pull * 17;
            radius += pull * 4.6;
            color = Color.lerp(SpringColors.primaryColor,
                SpringColors.accentYellow, pull)!;
          }
        }
        canvas.drawCircle(point, radius, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter old) => old.touch != touch;
}

/// A button with a periodic shine sweep.
class ShineSweepButton extends StatefulWidget {
  const ShineSweepButton({super.key});

  @override
  State<ShineSweepButton> createState() => _ShineSweepButtonState();
}

class _ShineSweepButtonState extends State<ShineSweepButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () {},
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 64,
          decoration: const BoxDecoration(gradient: Glass.flood),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(
                  (_c.value / 0.45).clamp(0.0, 1.0));
              return Stack(
                children: [
                  Positioned(
                    left: -90 + t * 520,
                    top: -30,
                    child: Transform.rotate(
                      angle: 0.5,
                      child: Container(
                        width: 62,
                        height: 130,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: 0.55),
                            Colors.white.withValues(alpha: 0),
                          ]),
                        ),
                      ),
                    ),
                  ),
                  const Center(
                    child: Text('✨ Unlock Premium',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w900)),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A drag-open drawer with elastic snap.
class ElasticDrawer extends StatefulWidget {
  const ElasticDrawer({super.key});

  @override
  State<ElasticDrawer> createState() => _ElasticDrawerState();
}

class _ElasticDrawerState extends State<ElasticDrawer> {
  double _pull = 0;
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final width = _open ? 248.0 : 74 + _pull;
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 225,
        color: SpringColors.listCardBGColor,
        child: Stack(
          children: [
            const Center(
              child: Text('Main content',
                  style: TextStyle(
                      color: SpringColors.subFontColor,
                      fontWeight: FontWeight.w800)),
            ),
            AnimatedContainer(
              duration: _pull == 0
                  ? const Duration(milliseconds: 560)
                  : Duration.zero,
              curve: Curves.easeOutBack,
              width: width.clamp(74.0, 248.0),
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: Glass.flood,
                borderRadius:
                    BorderRadius.horizontal(right: Radius.circular(30)),
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (d) => setState(() {
                  _pull = (_pull + d.delta.dx).clamp(0.0, 190.0);
                }),
                onHorizontalDragEnd: (_) => setState(() {
                  _open = _pull > 85;
                  _pull = 0;
                }),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.menu_rounded,
                          color: Colors.white, size: 30),
                      const SizedBox(height: 24),
                      if (_open || _pull > 70) ...[
                        _drawerItem(Icons.home_rounded, 'Home'),
                        _drawerItem(Icons.person_rounded, 'Profile'),
                        _drawerItem(Icons.settings_rounded, 'Settings'),
                      ] else
                        const RotatedBox(
                          quarterTurns: 3,
                          child: Text('DRAG →',
                              style: TextStyle(
                                  color: Colors.white70,
                                  letterSpacing: 2,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 13),
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

/// Slot-machine rolling digits for amounts.
class SlotOdometer extends StatefulWidget {
  const SlotOdometer({super.key});

  @override
  State<SlotOdometer> createState() => _SlotOdometerState();
}

class _SlotOdometerState extends State<SlotOdometer> {
  int _value = 12480;

  @override
  Widget build(BuildContext context) {
    final digits = _value.toString().padLeft(5, '0');
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('\$',
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900)),
            const SizedBox(width: 8),
            for (var i = 0; i < digits.length; i++)
              SizedBox(
                width: 43,
                height: 66,
                child: AnimatedSwitcher(
                  duration: Duration(milliseconds: 520 + i * 90),
                  transitionBuilder: (child, animation) => ClipRect(
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, -0.9),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                          parent: animation, curve: Curves.easeOutBack)),
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                  ),
                  child: Text(digits[i],
                      key: ValueKey<String>('${digits[i]}-$i-$_value'),
                      style: const TextStyle(
                          fontSize: 52, fontWeight: FontWeight.w900)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 15),
        SizedBox(
          width: 220,
          child: AppButton(
            label: '+ Add \$25',
            icon: Icons.add_rounded,
            onTap: () => setState(() => _value += 1250),
          ),
        ),
      ],
    );
  }
}

/// Confetti fired from both bottom corners.
class ConfettiCannon extends StatefulWidget {
  const ConfettiCannon({super.key});

  @override
  State<ConfettiCannon> createState() => _ConfettiCannonState();
}

class _ConfettiCannonState extends State<ConfettiCannon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 235,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              size: const Size(double.infinity, 235),
              painter: _ConfettiPainter(_c.value),
            ),
          ),
          AppButton(
            label: '🎉 Celebrate',
            onTap: () {
              HapticFeedback.mediumImpact();
              _c.forward(from: 0);
            },
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0) return;
    final colours = [
      SpringColors.primaryColor,
      SpringColors.accentYellow,
      SpringColors.successGreen,
      const Color(0xFFFF8FA3),
      const Color(0xFF7C5CFF),
    ];
    for (var i = 0; i < 80; i++) {
      final leftSide = i.isEven;
      final seed = i * 29.7;
      final angle = -math.pi / 2 + ((seed % 70) - 35) * math.pi / 180 +
          (leftSide ? -0.45 : 0.45);
      final speed = 190 + seed % 150;
      final start = Offset(leftSide ? 8 : size.width - 8, size.height - 58);
      final point = start +
          Offset(
            math.cos(angle) * speed * t,
            math.sin(angle) * speed * t + 310 * t * t,
          );
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(t * 9 + seed);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-4, -7, 8, 14),
          const Radius.circular(2.5),
        ),
        Paint()
          ..color = colours[i % colours.length]
              .withValues(alpha: (1 - t * 0.75).clamp(0.0, 1.0)),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// Double-tap to like, with a big heart pop.
class DoubleTapHeart extends StatefulWidget {
  const DoubleTapHeart({super.key});

  @override
  State<DoubleTapHeart> createState() => _DoubleTapHeartState();
}

class _DoubleTapHeartState extends State<DoubleTapHeart>
    with SingleTickerProviderStateMixin {
  bool _liked = false;
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
  );

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTap: () {
        HapticFeedback.mediumImpact();
        setState(() => _liked = true);
        _pop.forward(from: 0);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: 240,
          decoration: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFB56B), Color(0xFFFF6B9D), Color(0xFF7C5CFF)],
          ).createShaderBox(),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('🌅', style: TextStyle(fontSize: 76)),
                  SizedBox(height: 10),
                  Text('Double-tap to like',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 17)),
                ],
              ),
              AnimatedBuilder(
                animation: _pop,
                builder: (context, _) {
                  if (!_pop.isAnimating && _pop.value == 0) {
                    return const SizedBox.shrink();
                  }
                  final t = _pop.value;
                  final scale = t < 0.35
                      ? Curves.easeOutBack.transform(t / 0.35)
                      : 1 - (t - 0.7).clamp(0.0, 0.3) / 0.3 * 0.25;
                  return Opacity(
                    opacity: t < 0.7 ? 1 : 1 - (t - 0.7) / 0.3,
                    child: Transform.scale(
                      scale: scale * 1.15,
                      child: const Icon(Icons.favorite_rounded,
                          color: Colors.white, size: 112),
                    ),
                  );
                },
              ),
              Positioned(
                left: 18,
                bottom: 16,
                child: Row(
                  children: [
                    Icon(
                      _liked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: _liked ? SpringColors.dangerRed : Colors.white,
                    ),
                    const SizedBox(width: 7),
                    Text(_liked ? '1,249' : '1,248',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

extension on LinearGradient {
  BoxDecoration createShaderBox() => BoxDecoration(gradient: this);
}

/// An animated donut chart with tap-to-replay.
class DonutChart extends StatefulWidget {
  const DonutChart({super.key});

  @override
  State<DonutChart> createState() => _DonutChartState();
}

class _DonutChartState extends State<DonutChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  static const _parts = [
    ('Trips', 0.46, SpringColors.primaryColor),
    ('Pass', 0.31, SpringColors.accentYellow),
    ('Extra', 0.23, Color(0xFF7C5CFF)),
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => _c.forward(from: 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => SizedBox(
              width: 190,
              height: 190,
              child: CustomPaint(
                painter: _DonutPainter(
                    Curves.easeOutCubic.transform(_c.value), _parts),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('\$842',
                          style: TextStyle(
                              fontSize: 25, fontWeight: FontWeight.w900)),
                      Text('TOTAL',
                          style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.w900,
                              color: SpringColors.subFontColor)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final part in _parts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: part.$3,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${part.$1}  ${(part.$2 * 100).round()}%',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.t, this.parts);

  final double t;
  final List<(String, double, Color)> parts;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
        center: Offset(size.width / 2, size.height / 2),
        radius: size.width / 2 - 17);
    var start = -math.pi / 2;
    for (final part in parts) {
      final sweep = part.$2 * math.pi * 2 * t;
      canvas.drawArc(
        rect,
        start + 0.035,
        (sweep - 0.07).clamp(0.0, math.pi * 2),
        false,
        Paint()
          ..color = part.$3
          ..style = PaintingStyle.stroke
          ..strokeWidth = 30
          ..strokeCap = StrokeCap.round,
      );
      start += part.$2 * math.pi * 2;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.t != t;
}

/// Bars that grow in stagger, with tap tooltips.
class BarChartGrow extends StatefulWidget {
  const BarChartGrow({super.key});

  @override
  State<BarChartGrow> createState() => _BarChartGrowState();
}

class _BarChartGrowState extends State<BarChartGrow> {
  int _selected = 5;
  static const _values = [42, 68, 51, 83, 62, 96, 74];
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Trips this week',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text('${_values[_selected]} trips',
                    key: ValueKey<int>(_selected),
                    style: const TextStyle(
                        color: SpringColors.shadeColorTwo,
                        fontSize: 17,
                        fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 165,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < _values.length; i++)
                  Expanded(
                    child: PressScale(
                      onTap: () => setState(() => _selected = i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AnimatedOpacity(
                            opacity: i == _selected ? 1 : 0,
                            duration: const Duration(milliseconds: 300),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: SpringColors.subFontColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text('${_values[i]}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900)),
                            ),
                          ),
                          const SizedBox(height: 8),
                          AnimatedContainer(
                            duration: Duration(milliseconds: 650 + i * 80),
                            curve: Curves.easeOutBack,
                            width: 30,
                            height: _values[i] * 1.18,
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(11)),
                              gradient: i == _selected
                                  ? Glass.flood
                                  : LinearGradient(colors: [
                                      SpringColors.primaryColor
                                          .withValues(alpha: 0.42),
                                      SpringColors.primaryColor
                                          .withValues(alpha: 0.22),
                                    ]),
                            ),
                          ),
                          const SizedBox(height: 9),
                          Text(_days[i],
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: i == _selected
                                      ? FontWeight.w900
                                      : FontWeight.w600,
                                  color: SpringColors.subFontColor)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A heatmap calendar whose cells pop in sequence.
class HeatmapCalendar extends StatelessWidget {
  const HeatmapCalendar({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('December activity',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 35,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 7,
              crossAxisSpacing: 7,
            ),
            itemBuilder: (context, i) {
              final level = (i * 37 % 5) / 4;
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: Duration(milliseconds: 420 + i * 28),
                curve: Curves.easeOutBack,
                builder: (context, value, child) =>
                    Transform.scale(scale: value, child: child),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: i == 24
                        ? SpringColors.accentYellow
                        : SpringColors.primaryColor
                            .withValues(alpha: 0.12 + level * 0.78),
                  ),
                  child: i == 24
                      ? const Center(
                          child: Text('25',
                              style: TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w900)))
                      : null,
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          const Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Less  ',
                  style: TextStyle(fontSize: 11, color: SpringColors.subFontColor)),
              _HeatDot(0.15),
              _HeatDot(0.4),
              _HeatDot(0.65),
              _HeatDot(0.95),
              Text('  More',
                  style: TextStyle(fontSize: 11, color: SpringColors.subFontColor)),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeatDot extends StatelessWidget {
  const _HeatDot(this.alpha);

  final double alpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      margin: const EdgeInsets.symmetric(horizontal: 2.5),
      decoration: BoxDecoration(
        color: SpringColors.primaryColor.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

/// Story rings with rotating gradient; tap to mark seen.
class GradientAvatarRing extends StatefulWidget {
  const GradientAvatarRing({super.key});

  @override
  State<GradientAvatarRing> createState() => _GradientAvatarRingState();
}

class _GradientAvatarRingState extends State<GradientAvatarRing>
    with SingleTickerProviderStateMixin {
  bool _seen = false;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (emoji, name) in [('🧒', 'Emma'), ('👧', 'Liam'), ('👦', 'Noah')])
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            child: PressScale(
              onTap: () => setState(() => _seen = true),
              child: Column(
                children: [
                  AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) => Container(
                      width: 82,
                      height: 82,
                      padding: const EdgeInsets.all(3.4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _seen
                            ? null
                            : SweepGradient(
                                startAngle: _c.value * math.pi * 2,
                                endAngle: _c.value * math.pi * 2 + math.pi * 2,
                                colors: const [
                                  SpringColors.accentYellow,
                                  Color(0xFFFF6B9D),
                                  Color(0xFF7C5CFF),
                                  SpringColors.accentYellow,
                                ],
                              ),
                        color: _seen
                            ? SpringColors.subFontColor.withValues(alpha: 0.22)
                            : null,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: Center(
                            child: Text(emoji,
                                style: const TextStyle(fontSize: 36))),
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(name,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// An AI thinking indicator with shimmering text.
class AiThinking extends StatefulWidget {
  const AiThinking({super.key});

  @override
  State<AiThinking> createState() => _AiThinkingState();
}

class _AiThinkingState extends State<AiThinking>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Transform.rotate(
              angle: _c.value * math.pi * 2,
              child: const Icon(Icons.auto_awesome_rounded,
                  color: SpringColors.accentYellow, size: 30),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  begin: Alignment(-1 + _c.value * 2.6, 0),
                  end: Alignment(-0.2 + _c.value * 2.6, 0),
                  colors: [
                    SpringColors.subFontColor.withValues(alpha: 0.45),
                    SpringColors.shadeColorTwo,
                    SpringColors.subFontColor.withValues(alpha: 0.45),
                  ],
                ).createShader(bounds),
                child: const Text('AI is thinking…',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900)),
              ),
            ),
          ),
          const TypingDots(),
        ],
      ),
    );
  }
}

/// A pull-to-refresh orb that stretches and spins.
class PullRefreshOrb extends StatefulWidget {
  const PullRefreshOrb({super.key});

  @override
  State<PullRefreshOrb> createState() => _PullRefreshOrbState();
}

class _PullRefreshOrbState extends State<PullRefreshOrb>
    with SingleTickerProviderStateMixin {
  double _pull = 0;
  bool _refreshing = false;
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragUpdate: (d) {
        if (!_refreshing) {
          setState(() => _pull = (_pull + d.delta.dy * 0.55).clamp(0.0, 92.0));
        }
      },
      onVerticalDragEnd: (_) {
        if (_pull > 58) {
          setState(() {
            _refreshing = true;
            _pull = 58;
          });
          _spin.repeat();
          Future.delayed(const Duration(milliseconds: 1500), () {
            if (mounted) {
              _spin.stop();
              setState(() {
                _refreshing = false;
                _pull = 0;
              });
            }
          });
        } else {
          setState(() => _pull = 0);
        }
      },
      child: Container(
        height: 215,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: SpringColors.primaryColor.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            AnimatedContainer(
              duration: _pull == 0 || _refreshing
                  ? const Duration(milliseconds: 520)
                  : Duration.zero,
              curve: Curves.easeOutBack,
              height: 34 + _pull,
              child: Center(
                child: AnimatedBuilder(
                  animation: _spin,
                  builder: (context, child) => Transform.rotate(
                    angle: _refreshing
                        ? _spin.value * math.pi * 2
                        : _pull / 92 * math.pi * 1.6,
                    child: child,
                  ),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: _pull > 58 || _refreshing ? Glass.flood : null,
                      color: _pull > 58 || _refreshing
                          ? null
                          : SpringColors.listCardBGColor,
                    ),
                    child: Icon(Icons.refresh_rounded,
                        color: _pull > 58 || _refreshing
                            ? Colors.white
                            : SpringColors.subFontColor),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            const Expanded(
              child: Center(
                child: Text('Pull down to refresh',
                    style: TextStyle(
                        color: SpringColors.subFontColor,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A glowing neon route with travelling dots on a dark panel.
class NeonRoute extends StatefulWidget {
  const NeonRoute({super.key});

  @override
  State<NeonRoute> createState() => _NeonRouteState();
}

class _NeonRouteState extends State<NeonRoute>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 235,
        color: const Color(0xFF07142E),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: _NeonRoutePainter(_c.value),
            child: const Padding(
              padding: EdgeInsets.all(22),
              child: Align(
                alignment: Alignment.topLeft,
                child: Text('NEON ROUTE',
                    style: TextStyle(
                        color: Colors.white70,
                        letterSpacing: 2.4,
                        fontSize: 11,
                        fontWeight: FontWeight.w900)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NeonRoutePainter extends CustomPainter {
  _NeonRoutePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.1, size.height * 0.82)
      ..cubicTo(size.width * 0.3, size.height * 0.35,
          size.width * 0.42, size.height * 0.88, size.width * 0.58,
          size.height * 0.55)
      ..cubicTo(size.width * 0.72, size.height * 0.28,
          size.width * 0.8, size.height * 0.62, size.width * 0.9,
          size.height * 0.3);
    for (final (width, alpha) in [(15.0, 0.16), (8.0, 0.3), (3.6, 1.0)]) {
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF38E1FF).withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }
    final metric = path.computeMetrics().first;
    for (var i = 0; i < 4; i++) {
      final pos = (t + i * 0.25) % 1;
      final tangent = metric.getTangentForOffset(metric.length * pos);
      if (tangent != null) {
        canvas.drawCircle(
          tangent.position,
          13,
          Paint()..color = SpringColors.accentYellow.withValues(alpha: 0.24),
        );
        canvas.drawCircle(
            tangent.position, 5.5, Paint()..color = SpringColors.accentYellow);
      }
    }
    for (final pos in [0.0, 1.0]) {
      final tangent = metric.getTangentForOffset(metric.length * pos);
      if (tangent != null) {
        canvas.drawCircle(
            tangent.position, 10, Paint()..color = Colors.white);
        canvas.drawCircle(tangent.position, 5,
            Paint()..color = SpringColors.shadeColorTwo);
      }
    }
  }

  @override
  bool shouldRepaint(_NeonRoutePainter old) => old.t != t;
}

// ===========================================================================
// ===========================================================================
