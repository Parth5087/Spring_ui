import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/glass.dart';
import '../core/spring_accessibility.dart';
import '../core/spring_haptics.dart';
import '../core/spring_motion.dart';
import '../theme/spring_palettes.dart';

// ---------------------------------------------------------------------------
// System wiring helpers (private; public API, demo order and mechanisms
// unchanged). Haptics go through [SpringHaptics] so one config controls
// strength and drag ticks are throttled. [_springA11y] gives a tappable
// surface a button role, label, selected / toggled / disabled state and
// keyboard activation: [SpringFocusable] supplies the labelled button
// node, focus ring and Enter/Space handling, and the outer [Semantics]
// merges selected / toggled / value into that node. [touchTarget]
// enforces the 48px minimum through [SpringTouchTarget] without
// resizing the painted control; dense calendar grids keep their exact
// geometry (their slide hit-math depends on it) and rely on the
// semantics + focus instead. [_SpringAdjustable] is the slider-style
// variant for dials, drums and drag surfaces: arrow keys adjust, and
// the semantics carry value / increased / decreased values.
// ---------------------------------------------------------------------------
bool _isLite(BuildContext context) =>
    context.springQuality == SpringMotionQuality.lite;

bool _reduceMotion(BuildContext context) =>
    context.springMotion.shouldReduceMotion(context);

/// Designed duration scaled by the motion theme; zero when motion
/// should be reduced, so tween-based widgets settle instantly.
Duration _motionDuration(BuildContext context, Duration base) =>
    _reduceMotion(context)
        ? Duration.zero
        : context.springMotion.durationFor(base);

Widget _springA11y({
  required String label,
  required Widget child,
  VoidCallback? onActivate,
  bool? selected,
  bool? toggled,
  bool enabled = true,
  String? value,
  bool touchTarget = false,
}) {
  return Semantics(
    selected: selected,
    toggled: toggled,
    value: value,
    child: SpringFocusable(
      label: label,
      enabled: enabled,
      onActivate: enabled ? onActivate : null,
      child: touchTarget ? SpringTouchTarget(child: child) : child,
    ),
  );
}

class _SpringAdjustable extends StatelessWidget {
  const _SpringAdjustable({
    required this.label,
    required this.value,
    required this.increasedValue,
    required this.decreasedValue,
    required this.onIncrease,
    required this.onDecrease,
    required this.child,
  });

  final String label;
  final String value;
  final String increasedValue;
  final String decreasedValue;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      slider: true,
      value: value,
      increasedValue: increasedValue,
      decreasedValue: decreasedValue,
      child: SpringFocusable(
        label: label,
        onActivate: onIncrease,
        onIncrease: onIncrease,
        onDecrease: onDecrease,
        child: child,
      ),
    );
  }
}

/// Shared motion vocabulary for every picker in this file, so all
/// 29 gallery demos settle with the same physical feel:
///
/// * [_anticipateSpring] dips slightly against the direction of
///   travel first (anticipation), then overshoots the target and
///   settles back (follow-through). Used for tap-driven glides:
///   the lens, orbit, sun, water level and sky.
/// * [_springSettle] only overshoots, for snaps and scale pops
///   where a reverse dip would read as a mistake.
///
/// Drag-following motion never uses these: while the finger is
/// down the value tracks it 1:1, and the spring only takes over
/// on release.
const Curve _anticipateSpring = Cubic(0.55, -0.14, 0.22, 1.12);
const Curve _springSettle = Cubic(0.34, 1.30, 0.64, 1);

/// Two-layer contact shadow: a tight dark contact line where the
/// element meets the surface, plus a soft ambient pool under it.
/// [lift] 0..1 grows and softens both as the element rises, so a
/// lifting card's shadow spreads instead of staying stamped on.
List<BoxShadow> _contactShadow(Color tint, double lift) {
  final t = lift.clamp(0.0, 1.0);
  return [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.16 - 0.06 * t),
      blurRadius: 3 + 3 * t,
      offset: Offset(0, 1 + 2 * t),
    ),
    BoxShadow(
      color: tint.withValues(alpha: 0.28 + 0.14 * t),
      blurRadius: 10 + 12 * t,
      offset: Offset(0, 4 + 7 * t),
    ),
  ];
}

/// Date & time picker styles, each mechanically distinct and grouped
/// date first, then schedule, then time in the example gallery:
/// slide/tap range calendar, spinning 3D drums, horizontal week strip,
/// month grid, quick chips, slot grid, weekday repeat toggles and a
/// realistic analog clock dial with hour, minute and ticking second
/// hands.
enum SpringDateTimeStyle {
  rangeGlass, wheelDate, clockDial, timeWheel, weekStrip,
  monthYear, duration, quickChips, slotGrid, alarmRepeat,
  // Best-of research additions, grouped date / schedule / time in the
  // gallery: capsule morph, lens glide, page curl, arch week, moon
  // cylinder drum, drag timeline, liquid ruler, sky arc,
  // hour-minute morph, flip clock and odometer.
  capsuleMorph, lensGlide, pageCurl, tearOff, spiralFlip,
  orbitDate, origamiMonth, archWeek, cylinderDrum,
  dragTimeline, rulerDial, skyArc, sundial, waterClock,
  hourMinuteMorph, flipClock, odometer,
}

/// A premium animated date/time picker. Palette-aware (every selected
/// state reads `context.springFlood` / `context.springPrimary`, so the
/// ambient [SpringPaletteScope] or the optional [color] override drives
/// it), correct in both themes, and tap + drag both work where sensible.
///
/// Motion notes: cells rise in with a stagger, endpoints pop with a
/// spring and a pulse ring, drums are real 3D wheels with depth fade,
/// clock hands sweep the shortest path and the second hand ticks like
/// a quartz movement. Selection always lerps gradient-to-gradient
/// (never gradient-to-flat-colour), nothing fades to zero or
/// disappears, and no empty space is reserved for hidden states.
class SpringDateTimePicker extends StatefulWidget {
  const SpringDateTimePicker({
    super.key,
    required this.style,
    this.color,
    this.onChanged,
    this.durations = const [0.5, 1, 1.5, 2],
  });
  final SpringDateTimeStyle style;
  final Color? color;
  final ValueChanged<DateTime>? onChanged;

  /// Booking lengths offered by the drag timeline, in hours. Pass
  /// your own list, e.g. `durations: [0.5, 1, 2, 3]`.
  final List<double> durations;
  @override
  State<SpringDateTimePicker> createState() => _SpringDateTimePickerState();
}

class _SpringDateTimePickerState extends State<SpringDateTimePicker>
    with SingleTickerProviderStateMixin {
  int _day = 16;
  int _month = 11; // December, 0-based
  int _year = 2026;
  int _rangeStart = 12;
  int _rangeEnd = 17;
  // Tap-tap state: after the first tap the range is open and the
  // next tap closes it; a tap on a closed range starts a new one.
  bool _rangePickingEnd = false;
  int? _rangeAnchor;
  int _hour = 10;
  int _minute = 30;
  bool _pm = false;
  int _durationH = 1;
  int _durationM = 30;
  int _slot = 3;
  int _yearDir = 1;
  bool _monthTouched = false;
  int _bellSwing = 0;
  final Set<int> _repeat = {0, 1, 2, 3, 4};
  // Cumulative hand angles: always take the shortest sweep, so
  // 11 -> 12 glides forward instead of spinning back around.
  double _handAngle = (10 % 12) / 12 * math.pi * 2 - math.pi / 2;
  double _minuteAngle = 30 / 60 * math.pi * 2 - math.pi / 2;
  // Real clock selection: the dial edits hour first, then minute.
  bool _dialMinuteMode = false;
  // Quartz second hand: one tick per second with a small overshoot.
  AnimationController? _seconds;
  final ScrollController _weekScroll = ScrollController(initialScrollOffset: 192);
  static const _months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  static const _monthsFull = ['January','February','March','April','May','June','July','August','September','October','November','December'];
  static const _week = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
  static const _weekFull = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
  static const _slots = ['09:00','09:30','10:00','10:30','11:00','11:30','12:00','12:30','14:00','14:30','15:00','15:30'];
  // Realistic booking detail: a couple of slots are already full.
  static const _fullSlots = {1, 8};

  @override
  void initState() {
    super.initState();
    if (widget.style == SpringDateTimeStyle.clockDial) {
      _seconds = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 60),
      )..repeat();
    }
  }

  @override
  void didUpdateWidget(SpringDateTimePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.style == SpringDateTimeStyle.clockDial &&
        _seconds == null) {
      _seconds = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 60),
      )..repeat();
    } else if (widget.style != SpringDateTimeStyle.clockDial) {
      _seconds?.dispose();
      _seconds = null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The quartz second hand is ambient decoration: stop its ticker
    // under reduced motion or lite quality instead of repainting
    // every frame for a hand nobody asked to move.
    final seconds = _seconds;
    if (seconds != null) {
      if (_reduceMotion(context) || _isLite(context)) {
        if (seconds.isAnimating) seconds.stop();
      } else if (!seconds.isAnimating) {
        seconds.repeat();
      }
    }
  }

  @override
  void dispose() {
    _seconds?.dispose();
    _weekScroll.dispose();
    super.dispose();
  }

  int get _daysInMonth => DateTime(_year, _month + 2, 0).day;
  void _clampDay() { if (_day > _daysInMonth) _day = _daysInMonth; }
  void _emit() => widget.onChanged?.call(DateTime(_year, _month + 1, _day.clamp(1, _daysInMonth), _pm ? (_hour % 12) + 12 : _hour % 12, _minute));
  void _emitDuration() {
    final end = DateTime(_year, _month + 1, _day, 10, 30)
        .add(Duration(hours: _durationH, minutes: _durationM));
    widget.onChanged?.call(end);
  }
  void _pickDay(int d) { SpringHaptics.selection(); setState(() => _day = d.clamp(1, _daysInMonth)); _emit(); }
  String get _timeLabel => '$_hour:${_minute.toString().padLeft(2, '0')} ${_pm ? 'PM' : 'AM'}';
  String get _weekdayLabel =>
      _weekFull[DateTime(_year, _month + 1, _day.clamp(1, _daysInMonth)).weekday - 1];

  /// Clean glass card: thin rim, one soft shadow (no streaks).
  BoxDecoration _card(BuildContext context, {double radius = 24}) => BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: context.springIsDark
              ? Colors.white.withValues(alpha: 0.14)
              : context.springPrimary.withValues(alpha: 0.10),
          width: 0.8,
        ),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: context.springIsDark ? 0.28 : 0.06), blurRadius: 16, offset: const Offset(0, 6))],
      );

  /// Always a gradient (flood / tint / surface pair) so AnimatedContainer
  /// lerps gradient-to-gradient and never muddies through a flat colour.
  LinearGradient _cellGradient(BuildContext context, bool selected, bool inRange) {
    if (selected) return context.springFlood;
    if (inRange) {
      final tint = context.springPrimary.withValues(alpha: context.springIsDark ? 0.30 : 0.16);
      return LinearGradient(colors: [tint, tint]);
    }
    final surface = context.springSurface;
    return LinearGradient(colors: [surface, surface]);
  }

  /// Staggered entrance: rise + grow with a spring, no fading, so a
  /// grid assembles itself instead of appearing flat.
  Widget _rise(int index, Widget child) {
    final delay = math.min(index, 18) * 28;
    return Builder(builder: (context) {
      final reduced = _reduceMotion(context);
      return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: _motionDuration(
          context, Duration(milliseconds: 520 + delay)),
      curve: Interval(delay / (520 + delay), 1, curve: Curves.easeOutBack),
      builder: (context, t, c) => Transform.translate(
        offset: Offset(0, (1 - t) * 16),
        child: Transform.rotate(
          // Alternate a whisper of counter-rotation so the grid
          // assembles like dealt cards, not stamped tiles.
          angle: (1 - t) * (index.isEven ? 0.035 : -0.035),
          alignment: Alignment.bottomCenter,
          child: Transform.scale(
            scale: 0.88 + 0.12 * t,
            alignment: Alignment.bottomCenter,
            child: c,
          ),
        ),
      ),
      child: child,
      );
    });
  }

  /// Pulse ring around a freshly picked endpoint: expands once and
  /// settles as a thin rim, never blinking out of existence.
  Widget _pulseRing(BuildContext context, Object pulseKey, Widget child) {
    Widget ring(double delay, double grow, double strength) {
      return TweenAnimationBuilder<double>(
        key: ValueKey('$pulseKey-$delay'),
        tween: Tween(begin: 0, end: 1),
        duration: _motionDuration(
            context, const Duration(milliseconds: 760)),
        // The echo ring leaves a beat after the first, like a
        // ripple's second crest.
        curve: Interval(delay, 1, curve: Curves.easeOutCubic),
        builder: (context, t, _) => Container(
          width: 34 + grow * t,
          height: 34 + grow * t,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: context.springPrimary.withValues(
                  alpha: strength * (1 - t) + 0.10),
              width: 2 - 1.2 * t,
            ),
          ),
        ),
      );
    }

    return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      // Rings are pure decoration; the cell inside carries the
      // button semantics. Lite quality drops the echo ring.
      SpringDecorative(child: ring(0, 14, 0.55)),
      if (!_isLite(context))
        SpringDecorative(child: ring(0.22, 22, 0.30)),
      child,
    ]);
  }

  Widget _cell(
    BuildContext context,
    String text,
    bool selected,
    VoidCallback onTap, {
    bool inRange = false,
    double height = 44,
    bool enabled = true,
    bool check = false,
    String? semanticLabel,
    bool touchTarget = false,
  }) {
    void activate() {
      SpringHaptics.selection();
      onTap();
    }

    return _springA11y(
      label: semanticLabel ?? text,
      selected: selected,
      enabled: enabled,
      value: enabled ? null : 'Unavailable',
      onActivate: activate,
      touchTarget: touchTarget,
      child: GestureDetector(
      onTap: enabled ? activate : null,
      child: AnimatedScale(
        // In-range cells lift a touch too, so a range reads as one
        // raised ribbon between its two endpoints.
        scale: selected ? 1.06 : (inRange ? 1.02 : 1),
        duration: _motionDuration(context, const Duration(milliseconds: 380)),
        curve: _springSettle,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic,
          height: height, alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: _cellGradient(context, selected, inRange),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? Colors.white.withValues(alpha: 0.35)
                  : context.springSubInk.withValues(alpha: 0.10),
              width: selected ? 1.2 : 0.8,
            ),
            boxShadow: selected
                ? _contactShadow(context.springDeep, 0.7)
                : inRange
                    ? _contactShadow(context.springDeep, 0.25)
                    : const [],
          ),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 260),
            style: TextStyle(
              color: !enabled
                  ? context.springSubInk.withValues(alpha: 0.45)
                  : selected ? Colors.white : context.springInk,
              fontWeight: FontWeight.w800, fontSize: 14,
              decoration: enabled ? null : TextDecoration.lineThrough,
              decorationColor: context.springSubInk.withValues(alpha: 0.5),
            ),
            child: check && selected
                ? Row(mainAxisSize: MainAxisSize.min, children: [
                    const SpringDecorative(
                        child: Icon(Icons.check_rounded,
                            size: 14, color: Colors.white)),
                    const SizedBox(width: 3),
                    Flexible(
                        child: Text(text,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis)),
                  ])
                : Text(text, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis),
          ),
        ),
      ),
      ),
    );
  }

  /// Value pill rolls (slide + scale) on change — never fades out.
  Widget _header(BuildContext context, String title, String value) => Row(children: [
        Expanded(child: Text(title, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.springInk, fontWeight: FontWeight.w900, fontSize: 16))),
        const SizedBox(width: 8),
        // One pill whose width morphs; only its label rolls, old text
        // fully out before new text in (never overlapping). Announced
        // once as a single value, not digit by digit; Flexible keeps
        // narrow widths and large text from overflowing the row.
        Flexible(child: Align(alignment: Alignment.centerRight, child: Semantics(
          label: value,
          child: ExcludeSemantics(child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99),
                border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 0.8),
                boxShadow: _contactShadow(context.springDeep, 0.45)),
            child: AnimatedSize(duration: _motionDuration(context, const Duration(milliseconds: 380)),
                curve: _springSettle, alignment: Alignment.centerRight,
                child: FittedBox(fit: BoxFit.scaleDown, child: SpringRollingText(value,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)))))),
        ))),
      ]);

  Widget _drum(List<String> items, int index, ValueChanged<int> onPick, {double width = 76, required String label}) =>
      _SpringDrum(items: items, index: index, onPick: onPick, width: width, label: label);

  /// Sliding AM/PM segmented control: one pill glides under the labels,
  /// sun and moon morph with the selection.
  Widget _amPm(BuildContext context) {
    return Container(
      width: 188, height: 48,
      decoration: BoxDecoration(color: context.springSurface, borderRadius: BorderRadius.circular(99),
          border: Border.all(color: context.springSubInk.withValues(alpha: 0.10), width: 0.8)),
      child: Stack(children: [
        AnimatedAlign(
          duration: _motionDuration(context, const Duration(milliseconds: 460)), curve: _anticipateSpring,
          alignment: _pm ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(width: 92, height: 44, margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 0.8),
                  boxShadow: _contactShadow(context.springDeep, 0.5))),
        ),
        Row(children: [
          for (final pm in const [false, true])
            Expanded(child: _springA11y(
              label: pm ? 'PM' : 'AM',
              selected: _pm == pm,
              onActivate: () { SpringHaptics.selection(); setState(() => _pm = pm); _emit(); },
              child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () { SpringHaptics.selection(); setState(() => _pm = pm); _emit(); },
              child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                AnimatedRotation(
                  turns: _pm == pm ? 0 : 0.5,
                  duration: const Duration(milliseconds: 520),
                  curve: _springSettle,
                  child: Icon(pm ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                      size: 16, color: _pm == pm ? Colors.white : context.springSubInk),
                ),
                const SizedBox(width: 5),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 260),
                  style: TextStyle(color: _pm == pm ? Colors.white : context.springSubInk, fontWeight: FontWeight.w900, fontSize: 14),
                  child: Text(pm ? 'PM' : 'AM'),
                ),
              ])),
            ))),
        ]),
      ]),
    );
  }

  void _rangeTap(int d) {
    SpringHaptics.selection();
    setState(() {
      if (!_rangePickingEnd) {
        _rangeStart = d;
        _rangeEnd = d;
        _rangePickingEnd = true;
      } else {
        if (d < _rangeStart) {
          _rangeEnd = _rangeStart;
          _rangeStart = d;
        } else {
          _rangeEnd = d;
        }
        _rangePickingEnd = false;
      }
      _day = d;
    });
    _emit();
  }

  /// Date under a point in the range grid. December 2026 starts on a
  /// Tuesday, so with a Monday-first header day 1 sits in column 1.
  int? _rangeDayAt(Offset local, double width) {
    const rowH = 48.0; // 42 cell + 6 gap
    final col = (local.dx / (width / 7)).floor();
    final row = (local.dy / rowH).floor();
    if (col < 0 || col > 6 || row < 0 || row > 4) return null;
    final d = row * 7 + col; // col 1 on row 0 is day 1
    if (d < 1 || d > 31) return null;
    return d;
  }

  /// Slide selection: the finger-down date anchors the range and the
  /// slide extends it in either direction, across rows. Horizontal
  /// drag only, so vertical page scroll never selects.
  void _rangeSlideStart(Offset local, double width) {
    final d = _rangeDayAt(local, width);
    if (d == null) return;
    SpringHaptics.selection();
    setState(() {
      _rangeAnchor = d;
      _rangeStart = d;
      _rangeEnd = d;
      _rangePickingEnd = false;
      _day = d;
    });
  }

  void _rangeSlide(Offset local, double width) {
    final d = _rangeDayAt(local, width);
    final anchor = _rangeAnchor;
    if (d == null || anchor == null) return;
    final lo = d < anchor ? d : anchor;
    final hi = d < anchor ? anchor : d;
    if (lo == _rangeStart && hi == _rangeEnd) return;
    SpringHaptics.selection();
    setState(() {
      _rangeStart = lo;
      _rangeEnd = hi;
      _day = d;
    });
    _emit();
  }

  double _shortestDelta(double target, double current) {
    var delta = (target - current) % (math.pi * 2);
    if (delta > math.pi) delta -= math.pi * 2;
    return delta;
  }

  // Hour hand sits between numerals by the minutes, like a real clock.
  double get _hourTarget =>
      ((_hour % 12) + _minute / 60) / 12 * math.pi * 2 - math.pi / 2;

  void _dialPick(Offset local) {
    const c = Offset(110, 110);
    final v = local - c;
    if (v.distance < 18) return; // dead zone around the hub
    var a = math.atan2(v.dy, v.dx) + math.pi / 2;
    if (a < 0) a += math.pi * 2;
    if (_dialMinuteMode) {
      // Real clock: turning the minute hand carries the hour hand.
      // Crossing 12 toggles AM/PM, exactly like winding a watch.
      final m = (a / (math.pi * 2) * 60).round() % 60;
      var deltaMin = m - _minute;
      if (deltaMin > 30) deltaMin -= 60;
      if (deltaMin < -30) deltaMin += 60;
      if (deltaMin == 0) return;
      if (m % 5 == 0) SpringHaptics.selection();
      var total = (_hour % 12) * 60 + _minute + deltaMin;
      var pm = _pm;
      if (total >= 720) { total -= 720; pm = !pm; }
      if (total < 0) { total += 720; pm = !pm; }
      setState(() {
        _pm = pm;
        _hour = total ~/ 60 == 0 ? 12 : total ~/ 60;
        _minute = total % 60;
        _minuteAngle += deltaMin / 60 * math.pi * 2;
        _handAngle += _shortestDelta(_hourTarget, _handAngle);
      });
      _emit();
      return;
    }
    final h = (a / (math.pi * 2) * 12).round() % 12;
    final next = h == 0 ? 12 : h;
    if (next == _hour) return;
    SpringHaptics.selection();
    setState(() {
      _hour = next;
      _handAngle += _shortestDelta(_hourTarget, _handAngle);
    });
    _emit();
  }

  void _pickMinute(int m) {
    SpringHaptics.selection();
    final target = m / 60 * math.pi * 2 - math.pi / 2;
    var delta = (target - _minuteAngle) % (math.pi * 2);
    if (delta > math.pi) delta -= math.pi * 2;
    setState(() { _minute = m; _minuteAngle += delta;
      _handAngle += _shortestDelta(_hourTarget, _handAngle); });
    _emit();
  }

  /// Rolling footer text announced once as a whole, not per digit.
  Widget _announced(String text, {TextStyle? style}) => Semantics(
        label: text,
        child: ExcludeSemantics(
          // The rolling row cannot wrap; scale it down instead of
          // overflowing on narrow widths or large text.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SpringRollingText(text, style: style),
          ),
        ),
      );

  /// Keyboard / screen-reader step for the clock dial: one hour, or
  /// five minutes with the same carry and AM/PM flip as dragging the
  /// minute hand across 12.
  void _stepDial(int dir) {
    SpringHaptics.selection();
    if (_dialMinuteMode) {
      var total = (_hour % 12) * 60 + _minute + dir * 5;
      var pm = _pm;
      if (total >= 720) { total -= 720; pm = !pm; }
      if (total < 0) { total += 720; pm = !pm; }
      setState(() {
        _pm = pm;
        _hour = total ~/ 60 == 0 ? 12 : total ~/ 60;
        _minute = total % 60;
        _minuteAngle += dir * 5 / 60 * math.pi * 2;
        _handAngle += _shortestDelta(_hourTarget, _handAngle);
      });
    } else {
      setState(() {
        _hour = (_hour % 12 + dir) % 12;
        if (_hour <= 0) _hour += 12;
        _handAngle += _shortestDelta(_hourTarget, _handAngle);
      });
    }
    _emit();
  }

  /// One clock hand: tapered, counterweight tail, soft shadow, and a
  /// spring sweep to its new angle.
  Widget _hand(BuildContext context, double angle, double length, double width, Color color, {bool tail = true, int ms = 340}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: angle),
      duration: _motionDuration(context, Duration(milliseconds: ms)),
      // A whisper of gear backlash: the hand overshoots its notch
      // and settles back, like a real movement taking up slack.
      curve: _springSettle,
      builder: (context, a, child) => Transform.rotate(angle: a, child: child),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          width: length,
          height: width,
          margin: EdgeInsets.only(right: 110 - length + (tail ? 14 : 0)),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.horizontal(
              left: Radius.circular(width),
              right: Radius.circular(width / 2),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.30),
                blurRadius: 4,
                offset: const Offset(1, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, child: Builder(builder: (context) {
      switch (widget.style) {
        case SpringDateTimeStyle.rangeGlass:
          return GlassBox(radius: 24, padding: const EdgeInsets.all(16), child: Column(children: [
            _header(context, 'December 2026', _rangePickingEnd ? 'Pick end date' : _rangeEnd == _rangeStart ? '1 day' : '${_rangeEnd - _rangeStart} nights'),
            const SizedBox(height: 14),
            Row(children: [for (final d in _week) Expanded(child: Center(child: Text(d, style: TextStyle(color: context.springSubInk, fontSize: 11, fontWeight: FontWeight.w800))))]),
            const SizedBox(height: 8),
            LayoutBuilder(builder: (context, c) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragDown: (d) => _rangeSlideStart(d.localPosition, c.maxWidth),
              onHorizontalDragUpdate: (d) => _rangeSlide(d.localPosition, c.maxWidth),
              onHorizontalDragEnd: (_) { _rangeAnchor = null; _emit(); },
              onHorizontalDragCancel: () { _rangeAnchor = null; _emit(); },
              child: Column(children: [
                for (var row = 0; row < 5; row++) Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [
                  for (var col = 0; col < 7; col++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: () {
                    final d = row * 7 + col; // Dec 1 2026 is a Tuesday
                    if (d < 1 || d > 31) return const SizedBox(height: 42);
                    final sel = d == _rangeStart || d == _rangeEnd;
                    final cell = _cell(context, '$d', sel, () => _rangeTap(d),
                        inRange: d > _rangeStart && d < _rangeEnd, height: 42,
                        semanticLabel: d == _rangeStart
                            ? 'December $d, range start'
                            : d == _rangeEnd
                                ? 'December $d, range end'
                                : d > _rangeStart && d < _rangeEnd
                                    ? 'December $d, in range'
                                    : 'December $d');
                    return _rise(d, sel ? _pulseRing(context, 'range-$d-$_rangeStart-$_rangeEnd', cell) : cell);
                  }())),
                ])),
              ]),
            )),
            _announced(
                _rangePickingEnd ? 'Dec $_rangeStart → tap the end date' : 'Dec $_rangeStart → Dec $_rangeEnd',
                style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900)),
          ]));
        case SpringDateTimeStyle.wheelDate:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Pick a date', '$_day ${_months[_month]} $_year'),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _drum([for (var i = 1; i <= _daysInMonth; i++) '$i'], _day.clamp(1, _daysInMonth) - 1, (i) => _pickDay(i + 1), width: 60, label: 'Day'),
              const SizedBox(width: 8),
              _drum(_months, _month, (i) { setState(() { _month = i; _clampDay(); }); _emit(); }, width: 78, label: 'Month'),
              const SizedBox(width: 8),
              _drum([for (var i = 2024; i <= 2030; i++) '$i'], _year - 2024, (i) { setState(() { _year = 2024 + i; _clampDay(); }); _emit(); }, width: 78, label: 'Year'),
            ]),
            const SizedBox(height: 4),
            _announced('$_weekdayLabel, $_day ${_monthsFull[_month]} $_year',
                style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900, fontSize: 13)),
          ]));
        case SpringDateTimeStyle.weekStrip:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'This week', 'Dec $_day'),
            const SizedBox(height: 14),
            SingleChildScrollView(controller: _weekScroll, scrollDirection: Axis.horizontal, physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Row(children: [
                for (var i = 0; i < 14; i++) Padding(padding: const EdgeInsets.only(right: 8), child: _rise(i, _springA11y(
                  label: '${_weekFull[(i + 3) % 7]} December ${i + 10}',
                  selected: i + 10 == _day,
                  onActivate: () => _pickDay(i + 10),
                  child: GestureDetector(
                  onTap: () => _pickDay(i + 10),
                  // Fixed height: the selected day lifts, tilts and grows
                  // inside its slot, so the strip never reserves space.
                  child: AnimatedContainer(duration: const Duration(milliseconds: 480), curve: _springSettle,
                    width: 56, height: 92, padding: const EdgeInsets.symmetric(vertical: 10),
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..multiply(Matrix4.translationValues(0, i + 10 == _day ? -5 : 0, 0))
                      ..multiply(Matrix4.rotationX(i + 10 == _day ? -0.10 : 0)),
                    transformAlignment: Alignment.bottomCenter,
                    decoration: BoxDecoration(gradient: _cellGradient(context, i + 10 == _day, false),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: i + 10 == _day
                            ? Colors.white.withValues(alpha: 0.35)
                            : context.springSubInk.withValues(alpha: 0.10), width: 0.8),
                        boxShadow: i + 10 == _day
                            ? _contactShadow(context.springDeep, 0.85)
                            : _contactShadow(context.springDeep, 0.15)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 300),
                        style: TextStyle(color: i + 10 == _day ? Colors.white : context.springSubInk, fontSize: 11, fontWeight: FontWeight.w800),
                        child: Text(_week[(i + 3) % 7])),
                      const SizedBox(height: 4),
                      AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 300),
                        style: TextStyle(color: i + 10 == _day ? Colors.white : context.springInk,
                            fontSize: i + 10 == _day ? 23 : 20, fontWeight: FontWeight.w900),
                        child: Text('${i + 10}')),
                      const SizedBox(height: 5),
                      // Dot stretches into a bar on the selected day.
                      AnimatedContainer(duration: const Duration(milliseconds: 420), curve: _springSettle,
                          width: i + 10 == _day ? 20 : 6, height: 5,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(99),
                              color: i + 10 == _day ? Colors.white : context.springPrimary.withValues(alpha: 0.25))),
                    ])),
                )))),
              ])),
          ]));
        case SpringDateTimeStyle.monthYear:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Month & year', '${_months[_month]} $_year'),
            const SizedBox(height: 14),
            for (var row = 0; row < 3; row++) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
              for (var col = 0; col < 4; col++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _rise(row * 4 + col, TweenAnimationBuilder<double>(
                  // Selected month flips like a calendar page.
                  key: ValueKey('month-${row * 4 + col}-${_month == row * 4 + col}'),
                  tween: Tween(begin: _monthTouched && _month == row * 4 + col ? 1 : 0, end: 0),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, c) => Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0016)
                      ..rotateX(t * 1.15),
                    // Shade deepens edge-on and lifts as the cell
                    // lands flat, so the flip reads as paper.
                    child: Stack(children: [
                      c!,
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(
                                  alpha: 0.20 *
                                      math.sin(math.pi * (1 - t))
                                          .clamp(0.0, 1.0)),
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  child: _cell(context, _months[row * 4 + col], _month == row * 4 + col,
                      () { setState(() { _monthTouched = true; _month = row * 4 + col; _clampDay(); }); _emit(); },
                      semanticLabel: _monthsFull[row * 4 + col]),
                )))),
            ])),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(tooltip: 'Previous year', onPressed: _year <= 2024 ? null : () { SpringHaptics.selection(); setState(() { _year--; _yearDir = -1; _clampDay(); }); _emit(); },
                  icon: Icon(Icons.chevron_left_rounded, color: context.springPrimary)),
              Semantics(label: 'Year $_year', child: ExcludeSemantics(child: SpringRollingText('$_year',
                  direction: _yearDir.toDouble(),
                  style: TextStyle(color: context.springInk, fontSize: 20, fontWeight: FontWeight.w900)))),
              IconButton(tooltip: 'Next year', onPressed: _year >= 2030 ? null : () { SpringHaptics.selection(); setState(() { _year++; _yearDir = 1; _clampDay(); }); _emit(); },
                  icon: Icon(Icons.chevron_right_rounded, color: context.springPrimary)),
            ]),
          ]));
        case SpringDateTimeStyle.quickChips:
          const labels = ['Today', 'Tomorrow', 'This weekend', 'Next week'];
          const days = [16, 17, 20, 23];
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _header(context, 'When?', 'Dec $_day'),
            const SizedBox(height: 14),
            LayoutBuilder(builder: (context, c) => Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < labels.length; i++) _rise(i, SizedBox(width: (c.maxWidth - 8) / 2,
                child: _springA11y(
                  label: '${labels[i]}, December ${days[i]}',
                  selected: _day == days[i],
                  onActivate: () => _pickDay(days[i]),
                  child: GestureDetector(
                  onTap: () => _pickDay(days[i]),
                  child: AnimatedScale(
                    scale: _day == days[i] ? 1.045 : 1,
                    duration: const Duration(milliseconds: 380), curve: _springSettle,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic,
                      height: 52, padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        gradient: _cellGradient(context, _day == days[i], false),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _day == days[i]
                            ? Colors.white.withValues(alpha: 0.35)
                            : context.springSubInk.withValues(alpha: 0.10), width: 0.8),
                        boxShadow: _day == days[i]
                            ? _contactShadow(context.springDeep, 0.65)
                            : _contactShadow(context.springDeep, 0.12),
                      ),
                      alignment: Alignment.center,
                      child: Text(labels[i],
                          maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: _day == days[i] ? Colors.white : context.springInk,
                              fontWeight: FontWeight.w800, fontSize: 14)),
                    ),
                  ),
                )),
              )),
            ])),
          ]));

        case SpringDateTimeStyle.slotGrid:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Available slots', _slots[_slot]),
            const SizedBox(height: 14),
            for (var row = 0; row < 3; row++) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
              for (var col = 0; col < 4; col++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _rise(row * 4 + col, _cell(context, _slots[row * 4 + col], _slot == row * 4 + col,
                      () {
                        final t = _slots[row * 4 + col].split(':');
                        setState(() {
                          _slot = row * 4 + col;
                          _hour = int.parse(t[0]) % 12 == 0 ? 12 : int.parse(t[0]) % 12;
                          _minute = int.parse(t[1]);
                          _pm = int.parse(t[0]) >= 12;
                        });
                        _emit();
                      },
                      height: 42, enabled: !_fullSlots.contains(row * 4 + col),
                      semanticLabel: _fullSlots.contains(row * 4 + col)
                          ? '${_slots[row * 4 + col]}, full'
                          : 'Slot ${_slots[row * 4 + col]}')))),
            ])),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              SpringDecorative(child: Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: context.springAccent))),
              const SizedBox(width: 6),
              Flexible(child: Text('Strikethrough slots are full', maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.springSubInk, fontSize: 12, fontWeight: FontWeight.w700))),
            ]),
          ]));
        case SpringDateTimeStyle.alarmRepeat:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Alarm', _timeLabel),
            const SizedBox(height: 10),
            // Bell swings with a decaying pendulum whenever repeat changes.
            TweenAnimationBuilder<double>(
              key: ValueKey('bell-$_bellSwing'),
              tween: Tween(begin: 0, end: 1),
              duration: _motionDuration(context, const Duration(milliseconds: 760)),
              curve: Curves.linear,
              builder: (context, t, child) => Transform.translate(
                // The clapper lags the swing: a small sideways
                // follow-through under the rotation.
                offset: Offset(
                    math.sin(t * math.pi * 4 - 0.9) *
                        3.5 *
                        (1 - t),
                    0),
                child: Transform.rotate(
                  angle: math.sin(t * math.pi * 4) *
                      0.22 *
                      (1 - t) *
                      (1 - t),
                  alignment: Alignment.topCenter,
                  child: Transform.scale(
                    scale: 1 + 0.10 * math.sin(math.pi * t),
                    child: child,
                  ),
                ),
              ),
              child: SpringDecorative(child: Icon(Icons.notifications_active_rounded,
                  size: 30, color: context.springPrimary)),
            ),
            const SizedBox(height: 12),
            Row(children: [
              for (var i = 0; i < 7; i++) Expanded(child: Center(child: _rise(i, _springA11y(
                label: 'Repeat on ${_weekFull[i]}',
                toggled: _repeat.contains(i),
                touchTarget: true,
                onActivate: () { SpringHaptics.selection(); setState(() { _repeat.contains(i) ? _repeat.remove(i) : _repeat.add(i); _bellSwing++; }); _emit(); },
                child: GestureDetector(
                onTap: () { SpringHaptics.selection(); setState(() { _repeat.contains(i) ? _repeat.remove(i) : _repeat.add(i); _bellSwing++; }); _emit(); },
                child: AnimatedScale(scale: _repeat.contains(i) ? 1.10 : 1,
                  duration: const Duration(milliseconds: 400), curve: _springSettle,
                  child: AnimatedContainer(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic,
                    width: 40, height: 40, alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        gradient: _cellGradient(context, _repeat.contains(i), false),
                        border: Border.all(color: _repeat.contains(i)
                            ? Colors.white.withValues(alpha: 0.35)
                            : context.springSubInk.withValues(alpha: 0.10), width: 0.8),
                        boxShadow: _repeat.contains(i)
                            ? _contactShadow(context.springDeep, 0.6)
                            : _contactShadow(context.springDeep, 0.1)),
                    child: Text(_week[i][0], style: TextStyle(color: _repeat.contains(i) ? Colors.white : context.springInk, fontWeight: FontWeight.w900))))))))),
            ]),
            const SizedBox(height: 12),
            _announced(
                _repeat.length == 7
                    ? 'Every day'
                    : _repeat.containsAll({0, 1, 2, 3, 4}) &&
                            _repeat.length == 5
                        ? 'Weekdays'
                        : _repeat.containsAll({5, 6}) &&
                                _repeat.length == 2
                            ? 'Weekends'
                            : _repeat.isEmpty
                                ? 'One time only'
                                : '${_repeat.length} days a week',
                style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900)),
          ]));
        case SpringDateTimeStyle.clockDial:
          final dialBase = (_pm ? 720 : 0) + (_hour % 12) * 60 + _minute;
          final dialStep = _dialMinuteMode ? 5 : 60;
          String dialFmt(int t) {
            final total = ((t % 1440) + 1440) % 1440;
            final h = total ~/ 60 % 12 == 0 ? 12 : total ~/ 60 % 12;
            return '$h:${(total % 60).toString().padLeft(2, '0')} ${total >= 720 ? 'PM' : 'AM'}';
          }
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Pick a time', _timeLabel),
            const SizedBox(height: 14),
            _SpringAdjustable(
              label: _dialMinuteMode ? 'Minute hand' : 'Hour hand',
              value: _timeLabel,
              increasedValue: dialFmt(dialBase + dialStep),
              decreasedValue: dialFmt(dialBase - dialStep),
              onIncrease: () => _stepDial(1),
              onDecrease: () => _stepDial(-1),
              child: GestureDetector(
              onTapDown: (d) => _dialPick(d.localPosition),
              onPanStart: (d) => _dialPick(d.localPosition),
              onPanUpdate: (d) => _dialPick(d.localPosition),
              // Like a real time picker: releasing the hour hand
              // moves selection on to the minute hand.
              onTapUp: (_) { if (!_dialMinuteMode) setState(() => _dialMinuteMode = true); },
              onPanEnd: (_) {
                if (!_dialMinuteMode) {
                  setState(() => _dialMinuteMode = true);
                }
              },
              child: SizedBox(width: 220, height: 220, child: Stack(alignment: Alignment.center, children: [
                // Bezel: metallic ring with a soft top light.
                Container(decoration: BoxDecoration(shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: context.springIsDark
                          ? [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0.05), Colors.white.withValues(alpha: 0.14)]
                          : [Colors.white, context.springSurface, Colors.white],
                    ),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: context.springIsDark ? 0.40 : 0.12), blurRadius: 18, offset: const Offset(0, 8))])),
                Container(width: 204, height: 204, decoration: BoxDecoration(shape: BoxShape.circle,
                    color: context.springOpaqueCard,
                    border: Border.all(color: context.springPrimary.withValues(alpha: 0.22), width: 0.8))),
                // Minute ticks around the rim, longer on the hours.
                for (var i = 0; i < 60; i++) Positioned(
                  left: 110 + 94 * math.cos(i / 60 * math.pi * 2) - (i % 5 == 0 ? 1.5 : 1),
                  top: 110 + 94 * math.sin(i / 60 * math.pi * 2) - (i % 5 == 0 ? 1.5 : 1),
                  child: Container(width: i % 5 == 0 ? 3 : 2, height: i % 5 == 0 ? 3 : 2,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                          color: context.springPrimary.withValues(alpha: i % 5 == 0 ? 0.60 : 0.22)))),
                // Hour numbers pop as the hand lands on them.
                for (var i = 1; i <= 12; i++) Positioned(
                  left: 110 + 76 * math.cos(i / 12 * math.pi * 2 - math.pi / 2) - 15,
                  top: 110 + 76 * math.sin(i / 12 * math.pi * 2 - math.pi / 2) - 15,
                  child: AnimatedScale(
                    scale: i == _hour ? 1.20 : 1,
                    duration: const Duration(milliseconds: 420), curve: _springSettle,
                    child: AnimatedContainer(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic,
                      width: 30, height: 30, alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                          gradient: _cellGradient(context, i == _hour, false),
                          border: Border.all(color: i == _hour
                              ? Colors.white.withValues(alpha: 0.35)
                              : context.springSubInk.withValues(alpha: 0.10), width: 0.8)),
                      child: Text('$i', style: TextStyle(color: i == _hour ? Colors.white : context.springInk, fontWeight: FontWeight.w900, fontSize: 13))))),
                // Minute hand (long, slim) under the hour hand (short, bold).
                // Minute hand tracks minute-by-minute with almost
                // no lag; the hour hand glides behind it.
                _hand(context, _minuteAngle, 86, _dialMinuteMode ? 6 : 4,
                    context.springPrimary.withValues(alpha: _dialMinuteMode ? 1 : 0.85), ms: 90),
                _hand(context, _handAngle, 58, _dialMinuteMode ? 6 : 8,
                    _dialMinuteMode ? context.springDeep.withValues(alpha: 0.75) : context.springDeep, ms: 180),
                // Quartz second hand: ticks each second with overshoot.
                if (_seconds != null)
                  AnimatedBuilder(
                    animation: _seconds!,
                    builder: (context, _) {
                      final total = _seconds!.value * 60;
                      final whole = total.floor();
                      final frac = total - whole;
                      final tick = Curves.easeOutBack.transform(math.min(frac * 3.0, 1.0));
                      final angle = (whole + tick) / 60 * math.pi * 2 - math.pi / 2;
                      return Transform.rotate(
                        angle: angle,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            width: 92, height: 2,
                            margin: const EdgeInsets.only(right: 34),
                            decoration: BoxDecoration(
                              color: context.springAccent,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                // Glass reflection arc across the top of the dial.
                IgnorePointer(child: RepaintBoundary(child: SpringDecorative(child: CustomPaint(
                  size: const Size(220, 220),
                  painter: _DialGlassPainter(context.springIsDark),
                )))),
                Container(width: 16, height: 16, decoration: BoxDecoration(gradient: context.springFlood, shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.2),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.30), blurRadius: 5, offset: const Offset(0, 2))])),
              ])),
            )),
            const SizedBox(height: 12),
            // Hour / Minute selector: both hands are set on the dial
            // itself; this only chooses which hand the drag moves.
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              SizedBox(width: 92, child: _cell(context, 'Hour', !_dialMinuteMode,
                  () => setState(() => _dialMinuteMode = false), height: 38,
                  semanticLabel: 'Set hour hand', touchTarget: true)),
              const SizedBox(width: 8),
              SizedBox(width: 92, child: _cell(context, 'Minute', _dialMinuteMode,
                  () => setState(() => _dialMinuteMode = true), height: 38,
                  semanticLabel: 'Set minute hand', touchTarget: true)),
            ]),
            const SizedBox(height: 8),
            _announced(
                _dialMinuteMode
                    ? 'Turn minute hand · hour follows'
                    : 'Drag the hour hand · then minutes',
                style: TextStyle(color: context.springPrimary,
                    fontWeight: FontWeight.w900, fontSize: 13)),
            const SizedBox(height: 10),
            _amPm(context),
          ]));
        case SpringDateTimeStyle.timeWheel:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Time', _timeLabel),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _drum([for (var i = 1; i <= 12; i++) '$i'], _hour - 1, (i) { setState(() => _hour = i + 1); _emit(); }, width: 60, label: 'Hour'),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('colon-$_minute'),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutBack,
                    builder: (context, t, child) => Transform.scale(scale: 0.7 + 0.3 * t, child: child),
                    child: SpringDecorative(child: Text(':', style: TextStyle(color: context.springPrimary, fontSize: 28, fontWeight: FontWeight.w900))),
                  )),
              _drum([for (var i = 0; i < 60; i += 5) i.toString().padLeft(2, '0')], _minute ~/ 5, (i) { setState(() => _minute = i * 5); _emit(); }, width: 60, label: 'Minute'),
              const SizedBox(width: 8),
              _drum(const ['AM', 'PM'], _pm ? 1 : 0, (i) { setState(() => _pm = i == 1); _emit(); }, width: 60, label: 'AM or PM'),
            ]),
            _announced('${_pm ? (_hour == 12 ? 'Midday' : 'Evening') : (_hour == 12 ? 'Midnight' : 'Morning')} · $_timeLabel',
                style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900, fontSize: 13)),
          ]));
        case SpringDateTimeStyle.duration:
          final fraction = ((_durationH * 60 + _durationM) / 720).clamp(0.0, 1.0);
          final endTotal = 10 * 60 + 30 + _durationH * 60 + _durationM;
          final endH24 = (endTotal ~/ 60) % 24;
          final endH = endH24 % 12 == 0 ? 12 : endH24 % 12;
          final endLabel = '$endH:${(endTotal % 60).toString().padLeft(2, '0')} ${endH24 >= 12 ? 'PM' : 'AM'}';
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Duration', '${_durationH}h ${_durationM}m'),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _drum([for (var i = 0; i <= 12; i++) '${i}h'], _durationH, (i) { setState(() { _durationH = i; if (i == 12) _durationM = 0; }); _emitDuration(); }, width: 72, label: 'Duration hours'),
              const SizedBox(width: 8),
              _drum(
                  [for (var i = 0; i < 60; i += 5) '${i}m'],
                  _durationM ~/ 5,
                  (i) {
                    setState(() =>
                        _durationM = _durationH == 12 ? 0 : i * 5);
                    _emitDuration();
                  },
                  width: 72,
                  label: 'Duration minutes'),
            ]),
            const SizedBox(height: 6),
            // Gradient fill glides with a knob riding its leading edge
            // (min sliver keeps the bar visible at zero).
            Semantics(
              label: 'Duration $_durationH hours $_durationM minutes',
              child: ExcludeSemantics(child: LayoutBuilder(builder: (context, c) => Stack(clipBehavior: Clip.none, children: [
              Container(height: 8, decoration: BoxDecoration(color: context.springSurface, borderRadius: BorderRadius.circular(99))),
              AnimatedContainer(duration: const Duration(milliseconds: 440), curve: _springSettle,
                  height: 8, width: math.max(14.0, c.maxWidth * fraction),
                  decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99))),
              AnimatedPositioned(duration: const Duration(milliseconds: 440), curve: _springSettle,
                  left: math.max(14.0, c.maxWidth * fraction) - 9, top: -5,
                  child: Container(width: 18, height: 18,
                      decoration: BoxDecoration(shape: BoxShape.circle, gradient: context.springFlood,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: _contactShadow(context.springDeep, 0.55)))),
            ])))),

            const SizedBox(height: 12),
            _announced('Starts 10:30 AM · ends $endLabel',
                style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900, fontSize: 13)),
          ]));
        case SpringDateTimeStyle.capsuleMorph:
        case SpringDateTimeStyle.lensGlide:
        case SpringDateTimeStyle.pageCurl:
        case SpringDateTimeStyle.tearOff:
        case SpringDateTimeStyle.spiralFlip:
        case SpringDateTimeStyle.orbitDate:
        case SpringDateTimeStyle.origamiMonth:
        case SpringDateTimeStyle.archWeek:
        case SpringDateTimeStyle.cylinderDrum:
        case SpringDateTimeStyle.dragTimeline:
        case SpringDateTimeStyle.rulerDial:
        case SpringDateTimeStyle.skyArc:
        case SpringDateTimeStyle.sundial:
        case SpringDateTimeStyle.waterClock:
        case SpringDateTimeStyle.hourMinuteMorph:
        case SpringDateTimeStyle.flipClock:
        case SpringDateTimeStyle.odometer:
          return _BestDateTimePicker(
            key: ValueKey(widget.style),
            style: widget.style,
            onChanged: widget.onChanged,
            durations: widget.durations,
          );
      }
    }));
  }
}

/// Soft diagonal glass reflection over the clock dial: one bright arc
/// band, no streaks or chips.
class _DialGlassPainter extends CustomPainter {
  const _DialGlassPainter(this.dark);
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        rect.topLeft,
        Offset(size.width * 0.75, size.height * 0.55),
        [
          Colors.white.withValues(alpha: dark ? 0.14 : 0.35),
          Colors.white.withValues(alpha: 0.0),
        ],
      );
    canvas.save();
    canvas.clipPath(Path()..addOval(rect.deflate(9)));
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DialGlassPainter old) => old.dark != dark;
}

/// One spinning drum. Owns its [FixedExtentScrollController] for its
/// whole life (recreating it per build reset the wheel), magnifies the
/// centred item, fades items into the depth at both ends like a real
/// wheel, and glides to externally-driven index changes.
class _SpringDrum extends StatefulWidget {
  const _SpringDrum({required this.items, required this.index, required this.onPick, required this.width, required this.label});
  final List<String> items;
  final int index;
  final ValueChanged<int> onPick;
  final double width;

  /// Name announced for the drum, e.g. 'Day' or 'Minute'.
  final String label;
  @override
  State<_SpringDrum> createState() => _SpringDrumState();
}

class _SpringDrumState extends State<_SpringDrum> {
  late final FixedExtentScrollController _controller =
      FixedExtentScrollController(initialItem: widget.index);
  bool _fromScroll = false;

  @override
  void didUpdateWidget(_SpringDrum old) {
    super.didUpdateWidget(old);
    if (widget.index != old.index && !_fromScroll && _controller.hasClients) {
      _controller.animateToItem(widget.index,
          duration: _motionDuration(context, const Duration(milliseconds: 520)),
          curve: _springSettle);
    }
    _fromScroll = false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = widget.index.clamp(0, widget.items.length - 1);
    void step(int dir) {
      final next = (index + dir).clamp(0, widget.items.length - 1);
      if (next != index) widget.onPick(next);
    }

    final lens = Container(height: 50, decoration: BoxDecoration(
        color: context.springPrimary.withValues(alpha: context.springIsDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.springPrimary.withValues(alpha: 0.38), width: 0.8)));
    return _SpringAdjustable(
      label: widget.label,
      value: widget.items[index],
      increasedValue: widget.items[(index + 1).clamp(0, widget.items.length - 1)],
      decreasedValue: widget.items[(index - 1).clamp(0, widget.items.length - 1)],
      onIncrease: () => step(1),
      onDecrease: () => step(-1),
      child: RepaintBoundary(child: SizedBox(width: widget.width, height: 156, child: Stack(alignment: Alignment.center, children: [
      // Clean glass selection lens: thin rim, no shadow streak.
      // Lens is inset from the drum edges so neighbouring drums'
      // lenses never touch or overlap.
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: _contactShadow(context.springDeep, 0.35),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            // Lite quality skips the backdrop blur; the tinted lens
            // surface alone still reads as the selection band.
            child: _isLite(context)
                ? lens
                : BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                    child: lens,
                  ),
          ),
        ),
      ),
      // Depth fade: items roll away into shadow at both ends of the
      // wheel instead of stopping flat.
      ShaderMask(
        shaderCallback: (rect) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
          stops: [0.0, 0.24, 0.76, 1.0],
        ).createShader(rect),
        blendMode: BlendMode.dstIn,
        child: ListWheelScrollView.useDelegate(
          itemExtent: 50,
          physics: const FixedExtentScrollPhysics(),
          controller: _controller,
          diameterRatio: 1.35,
          magnification: 1.14,
          useMagnifier: true,
          overAndUnderCenterOpacity: 0.40,
          onSelectedItemChanged: (i) {
            SpringHaptics.selection();
            _fromScroll = true;
            widget.onPick(i);
          },
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: widget.items.length,
            builder: (context, i) => Center(child: Text(widget.items[i],
              maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: i == widget.index ? context.springPrimary : context.springSubInk,
                  fontSize: 19, fontWeight: FontWeight.w900))),
          ),
        ),
      ),
    ]))),
    );
  }
}

/// Best-of research styles, kept in their own state so the original
/// twelve pickers above stay untouched. Every style is mechanically
/// distinct: a capsule morphs into a calendar, a glass lens glides
/// between dates, the month page flips like real paper, the week
/// arches, the moon changes phase,
/// a cylinder drum magnifies, a timeline block drags, a ruler dial
/// sloshes, the sky follows the hour, clock faces morph hour to
/// minute, digits flip and odometer columns roll.
class _BestDateTimePicker extends StatefulWidget {
  const _BestDateTimePicker(
      {super.key,
      required this.style,
      this.onChanged,
      this.durations = const [0.5, 1, 1.5, 2]});
  final SpringDateTimeStyle style;
  final ValueChanged<DateTime>? onChanged;
  final List<double> durations;
  @override
  State<_BestDateTimePicker> createState() => _BestDateTimePickerState();
}

class _BestDateTimePickerState extends State<_BestDateTimePicker>
    with TickerProviderStateMixin {
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _monthsFull = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  static const _week = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _weekFull = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  int _day = 16;
  bool _capsuleOpen = false;
  int _month = 11;
  int _year = 2026;
  int _flipFromYear = 2026;
  int _flipFromDay = 16;
  int _monthDir = 1;
  // Real page flip: the outgoing (next) or incoming (previous) month
  // page rotates in 3D around the left spine while the other month
  // sits underneath, so the turn reads like turning a calendar page.
  late final AnimationController _flip;
  int _flipFrom = 11;
  bool _flipping = false;
  bool _flipDragged = false;
  double _flipDragDx = 0;
  int _archSel = 3;
  double _archPos = 3;
  bool _archDragging = false;
  double _drumPos = 15;
  double _blockStart = 9.5;
  double _blockLen = 1.5;
  int _shake = 0;
  bool _inBusy = false;
  // Hour Minute Morph cumulative hand angles. The hour hand is a
  // real clock hour hand: 10:30 sits halfway between 10 and 11, and
  // turning the minute hand one full turn moves it only one hour
  // notch (1/12 turn), continuously and in the same direction.
  double _morphHourAngle = (10.5 / 12) * math.pi * 2 - math.pi / 2;
  double _morphMinuteAngle = (30 / 60) * math.pi * 2 - math.pi / 2;
  double _rulerMin = 630;
  double _slosh = 0;
  double _skyHour = 10.5;
  bool _minuteMode = false;
  int _hour = 10;
  int _minute = 30;
  bool _pm = false;
  int _flipMin = 630;
  int _odoMin = 90;
  int _odoDir = 1;
  bool _drumDragging = false;
  bool _blockDragging = false;
  bool _rulerDragging = false;
  bool _skyDragging = false;
  // Tear-off desk calendar: drag the sheet down past the perforation
  // and it rips away, revealing next month underneath.
  late final AnimationController _tear;
  bool _tearDragging = false;
  int _tearTick = 0;
  // Sundial: sun travels the top arc 6 AM to 6 PM, the gnomon shadow
  // sweeps the stone dial and reads the time.
  double _sunHour = 10.5;
  bool _sunDragging = false;
  int _sunTick = 21;
  // Ambient sundial life: drifting clouds, turning rays, twinkling
  // stars. Only runs for the sundial style.
  late final AnimationController _ambient;
  // Spiral wall calendar leaf, origami fold, orbit ring position
  // and water-clock level.
  late final AnimationController _spiral;
  late final AnimationController _origami;
  double _orbitPos = 15;
  bool _orbitDragging = false;
  double _waterHour = 10.5;
  bool _waterDragging = false;
  int _waterTick = 21;
  double _waterSlosh = 0;
  bool _origamiOpen = false;

  List<double> get _durations {
    final seen = <double>{};
    final valid = widget.durations
        .where((d) => d.isFinite && d > 0 && d <= 12 && seen.add(d))
        .toList();
    return valid.isEmpty ? const [1.5] : valid;
  }

  void _syncBlock() {
    final total = (_blockStart * 60).round();
    _hour = (total ~/ 60) % 12 == 0 ? 12 : (total ~/ 60) % 12;
    _minute = total % 60;
    _pm = total >= 720;
  }

  void _emit() {
    widget.onChanged?.call(DateTime(_year, _month + 1,
        _day.clamp(1, DateTime(_year, _month + 2, 0).day),
        _pm ? (_hour % 12) + 12 : _hour % 12, _minute));
  }

  /// Clean glass card: thin rim, one soft shadow (no streaks).
  @override
  void initState() {
    super.initState();
    if (!_durations.contains(_blockLen)) {
      _blockLen = _durations.first;
    }
    _flip = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 980));
    _tear = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 880));
    _ambient = AnimationController(
        vsync: this, duration: const Duration(seconds: 16));
    _spiral = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    _origami = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1150));
    if (widget.style == SpringDateTimeStyle.sundial ||
        widget.style == SpringDateTimeStyle.waterClock ||
        widget.style == SpringDateTimeStyle.orbitDate) {
      _ambient.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ambient life (clouds, stars, bubbles) is decoration: stop its
    // ticker under reduced motion or lite quality, and scale the
    // page/sheet controller durations by the motion theme.
    final ambientStyle = widget.style == SpringDateTimeStyle.sundial ||
        widget.style == SpringDateTimeStyle.waterClock ||
        widget.style == SpringDateTimeStyle.orbitDate;
    if (ambientStyle && !_reduceMotion(context) && !_isLite(context)) {
      if (!_ambient.isAnimating) _ambient.repeat();
    } else if (_ambient.isAnimating) {
      _ambient.stop();
    }
    _flip.duration =
        _motionDuration(context, const Duration(milliseconds: 980));
    _tear.duration =
        _motionDuration(context, const Duration(milliseconds: 880));
    _spiral.duration =
        _motionDuration(context, const Duration(milliseconds: 1100));
    _origami.duration =
        _motionDuration(context, const Duration(milliseconds: 1150));
  }

  @override
  void didUpdateWidget(_BestDateTimePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_durations.contains(_blockLen)) {
      _blockLen = _durations.first;
      _blockStart = _blockStart.clamp(7.0, 19.0 - _blockLen);
      if (_blockStart < 13 && _blockStart + _blockLen > 12) {
        _blockStart = 13;
      }
      _syncBlock();
    }
  }

  @override
  void dispose() {
    _flip.dispose();
    _tear.dispose();
    _ambient.dispose();
    _spiral.dispose();
    _origami.dispose();
    super.dispose();
  }

  int _daysIn(int month, [int? year]) => DateTime(year ?? _year, month + 2, 0).day;

  /// Starts turning the page toward [dir] (+1 next month, -1 previous).
  /// The target month becomes current at once (header/footer/emit agree
  /// with where the page lands); the flip itself is driven by [_flip]
  /// 0 -> 1, either by the arrow animation or the finger drag.
  void _beginFlip(int dir) {
    _flipFrom = _month;
    _flipFromYear = _year;
    _flipFromDay = _day;
    final total = _year * 12 + _month + dir;
    _year = total ~/ 12;
    _month = total % 12;
    _monthDir = dir;
    if (_day > _daysIn(_month)) _day = _daysIn(_month);
    _flipping = true;
    _flip.value = 0;
  }

  void _finishFlip({required bool commit}) {
    if (!mounted) return;
    setState(() {
      if (!commit) {
        _month = _flipFrom;
        _year = _flipFromYear;
        _day = _flipFromDay;
      }
      _flipping = false;
      _flipDragged = false;
      _flipDragDx = 0;
      _flip.value = 0;
    });
    if (commit) _emit();
  }

  void _turnPage(int dir) {
    if (_flipping) return;
    SpringHaptics.selection();
    if (_reduceMotion(context)) {
      setState(() {
        _beginFlip(dir);
        _flipping = false;
      });
      _emit();
      return;
    }
    setState(() => _beginFlip(dir));
    _flip
        .animateTo(1,
            duration: _motionDuration(
                context, const Duration(milliseconds: 1050)),
            // The page first lifts a hair against the turn
            // (anticipation), then sweeps over the spine.
            curve: const Cubic(0.5, -0.06, 0.15, 1.04))
        .whenComplete(() => _finishFlip(commit: true));
  }


  BoxDecoration _card(BuildContext context, {double radius = 24}) =>
      BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: context.springIsDark
              ? Colors.white.withValues(alpha: 0.14)
              : context.springPrimary.withValues(alpha: 0.10),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withValues(alpha: context.springIsDark ? 0.28 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          )
        ],
      );

  LinearGradient _grad(BuildContext context, bool selected, bool inRange) {
    if (selected) return context.springFlood;
    if (inRange) {
      final tint = context.springPrimary
          .withValues(alpha: context.springIsDark ? 0.30 : 0.16);
      return LinearGradient(colors: [tint, tint]);
    }
    final surface = context.springSurface;
    return LinearGradient(colors: [surface, surface]);
  }

  Widget _header(BuildContext context, String title, String value) =>
      Row(children: [
        Expanded(
          child: Text(title,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: context.springInk,
                  fontWeight: FontWeight.w900,
                  fontSize: 16)),
        ),
        const SizedBox(width: 8),
        // One pill whose width morphs; only its label rolls, old text
        // fully out before new text in (never overlapping). Announced
        // once as a single value; Flexible keeps narrow widths and
        // large text from overflowing the row.
        Flexible(
            child: Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                    label: value,
                    child: ExcludeSemantics(
                        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            gradient: context.springFlood,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.35), width: 0.8),
            boxShadow: _contactShadow(context.springDeep, 0.45),
          ),
          child: AnimatedSize(
            duration: _motionDuration(
                context, const Duration(milliseconds: 380)),
            curve: _springSettle,
            alignment: Alignment.centerRight,
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SpringRollingText(value,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 13))),
          ),
        ))))),
      ]);

  /// Footer value announced once as a whole, not per rolling digit.
  Widget _foot(BuildContext context, String text) => Semantics(
        label: text,
        child: ExcludeSemantics(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SpringRollingText(
              text,
              style: TextStyle(
                  color: context.springPrimary,
                  fontWeight: FontWeight.w900,
                  fontSize: 13),
            ),
          ),
        ),
      );

  Widget _dayCell(BuildContext context, int d, bool selected, bool inRange,
      VoidCallback onTap,
      {bool clear = false, bool interactive = true, String? semanticLabel, bool? semanticSelected}) {
    void activate() {
      SpringHaptics.selection();
      onTap();
    }

    final cell = GestureDetector(
      onTap: activate,
      child: AnimatedScale(
        scale: selected ? 1.07 : (inRange ? 1.02 : 1),
        duration: _motionDuration(context, const Duration(milliseconds: 380)),
        curve: _springSettle,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: clear && !selected
              ? const LinearGradient(
                  colors: [Colors.transparent, Colors.transparent])
              : _grad(context, selected, inRange),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? Colors.white.withValues(alpha: 0.35)
                  : context.springSubInk.withValues(alpha: 0.10),
              width: selected ? 1.2 : 0.8,
            ),
            boxShadow: selected
                ? _contactShadow(context.springDeep, 0.7)
                : const [],
          ),
          child: Text('$d',
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: selected ? Colors.white : context.springInk,
                  fontWeight: FontWeight.w800,
                  fontSize: 14)),
        ),
      ),
    );
    // Non-interactive copies (the page underneath, the show-through
    // back) stay out of semantics and focus entirely, so a screen
    // reader never meets the same month twice.
    if (!interactive) return ExcludeSemantics(child: cell);
    return _springA11y(
      label: semanticLabel ?? 'December $d',
      selected: semanticSelected ?? selected,
      value: inRange && !selected ? 'In range' : null,
      onActivate: activate,
      child: cell,
    );
  }

  /// December 2026 grid (day 1 is a Tuesday, Monday-first header).
  /// [overlay] paints above the cells, e.g. the liquid ribbon.
  Widget _decGrid(BuildContext context,
      {required Widget Function(int d) cell, Widget? overlay}) {
    return LayoutBuilder(builder: (context, c) {
      final grid = Column(children: [
        Row(children: [
          for (final d in _week)
            Expanded(
              child: Center(
                child: Text(d,
                    style: TextStyle(
                        color: context.springSubInk,
                        fontSize: 11,
                        fontWeight: FontWeight.w800)),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        for (var row = 0; row < 5; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: (row * 7 + col) < 1 || (row * 7 + col) > 31
                        ? const SizedBox(height: 42)
                        : cell(row * 7 + col),
                  ),
                ),
            ]),
          ),
      ]);
      if (overlay == null) return grid;
      // Ribbon paints behind the cells so day numbers stay sharp.
      return Stack(children: [Positioned.fill(child: overlay), grid]);
    });
  }

  Offset _cellCenter(int d, double width) {
    final idx = d; // day 1 -> column 1, row 0
    final col = idx % 7;
    final row = idx ~/ 7;
    return Offset((col + 0.5) * width / 7, 22 + row * 48 + 21);
  }

  String get _timeLabel =>
      '$_hour:${_minute.toString().padLeft(2, '0')} ${_pm ? 'PM' : 'AM'}';

  static String _fmtMin(double mins) {
    final total = mins.round() % 1440;
    final h24 = total ~/ 60;
    final h = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h:${(total % 60).toString().padLeft(2, '0')} ${h24 >= 12 ? 'PM' : 'AM'}';
  }

  @override
  Widget build(BuildContext context) {
    switch (widget.style) {
      case SpringDateTimeStyle.capsuleMorph:
        return _capsule(context);
      case SpringDateTimeStyle.lensGlide:
        return _lens(context);
      case SpringDateTimeStyle.pageCurl:
        return _pageCurl(context);
      case SpringDateTimeStyle.tearOff:
        return _tearOff(context);
      case SpringDateTimeStyle.spiralFlip:
        return _spiralFlip(context);
      case SpringDateTimeStyle.orbitDate:
        return _orbitDate(context);
      case SpringDateTimeStyle.origamiMonth:
        return _origamiMonth(context);
      case SpringDateTimeStyle.archWeek:
        return _arch(context);
      case SpringDateTimeStyle.cylinderDrum:
        return _cylinder(context);
      case SpringDateTimeStyle.dragTimeline:
        return _timeline(context);
      case SpringDateTimeStyle.rulerDial:
        return _ruler(context);
      case SpringDateTimeStyle.skyArc:
        return _sky(context);
      case SpringDateTimeStyle.sundial:
        return _sundial(context);
      case SpringDateTimeStyle.waterClock:
        return _waterClock(context);
      case SpringDateTimeStyle.hourMinuteMorph:
        return _hourMinute(context);
      case SpringDateTimeStyle.flipClock:
        return _flipClock(context);
      case SpringDateTimeStyle.odometer:
        return _odometer(context);
      default:
        return const SizedBox.shrink();
    }
  }

  /// A glass capsule swells and morphs open into a calendar, then
  /// drains back into the capsule on Done.
  Widget _capsule(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _springA11y(
          label: '$_day December 2026',
          toggled: _capsuleOpen,
          value: _capsuleOpen ? 'Calendar open' : 'Calendar closed',
          onActivate: () {
            SpringHaptics.selection();
            setState(() => _capsuleOpen = !_capsuleOpen);
          },
          child: GestureDetector(
          onTap: () {
            SpringHaptics.selection();
            setState(() => _capsuleOpen = !_capsuleOpen);
          },
          child: AnimatedContainer(
            duration: _motionDuration(context, const Duration(milliseconds: 560)),
            curve: _anticipateSpring,
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              gradient: _capsuleOpen
                  ? LinearGradient(colors: [
                      context.springPrimary.withValues(alpha: 0.18),
                      context.springPrimary.withValues(alpha: 0.08),
                    ])
                  : context.springFlood,
              borderRadius: BorderRadius.circular(_capsuleOpen ? 20 : 99),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.35), width: 0.8),
              boxShadow: _contactShadow(
                  context.springDeep, _capsuleOpen ? 0.3 : 0.65),
            ),
            child: Row(children: [
              Icon(Icons.calendar_month_rounded,
                  color: _capsuleOpen ? context.springPrimary : Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text('$_day December 2026',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: _capsuleOpen
                            ? context.springInk
                            : Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16)),
              ),
              AnimatedRotation(
                turns: _capsuleOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 460),
                curve: _springSettle,
                child: Icon(Icons.keyboard_arrow_down_rounded,
                    color:
                        _capsuleOpen ? context.springPrimary : Colors.white),
              ),
            ]),
          ),
        )),
        AnimatedSize(
          duration: _motionDuration(context, const Duration(milliseconds: 620)),
          curve: _springSettle,
          alignment: Alignment.topCenter,
          child: _capsuleOpen
              ? Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Column(children: [
                    _decGrid(
                      context,
                      cell: (d) => _dayCell(context, d, d == _day, false,
                          () {
                        setState(() => _day = d);
                        _emit();
                      }),
                    ),
                    _springA11y(
                      label: 'Done',
                      touchTarget: true,
                      onActivate: () =>
                          setState(() => _capsuleOpen = false),
                      child: GestureDetector(
                      onTap: () =>
                          setState(() => _capsuleOpen = false),
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: context.springFlood,
                          borderRadius: BorderRadius.circular(99),
                          boxShadow: _contactShadow(
                              context.springDeep, 0.55),
                        ),
                        child: const Text('Done',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900)),
                      ),
                    )),
                  ]),
                )
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }

  /// One clear glass lens glides and stretches between dates; the
  /// date under it reads larger and sharp.
  Widget _lens(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'December 2026', 'Dec $_day'),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (context, c) {
          final cellW = c.maxWidth / 7;
          final centre = _cellCenter(_day, c.maxWidth);
          return Stack(children: [
            _decGrid(
              context,
              cell: (d) => _dayCell(context, d, false, false, () {
                setState(() => _day = d);
                _emit();
              }, semanticSelected: d == _day),
            ),
            AnimatedPositioned(
              duration: _motionDuration(context, const Duration(milliseconds: 640)),
              curve: _anticipateSpring,
              left: (centre.dx - cellW * 0.58)
                  .clamp(0.0, c.maxWidth - cellW * 1.16),
              top: (centre.dy - 25).clamp(14.0, 262.0 - 50),
              width: cellW * 1.16,
              height: 50,
              child: IgnorePointer(
                child: RepaintBoundary(child: SpringDecorative(
                // Squash-and-settle on arrival: the lens lands
                // stretched from its glide, then rounds out.
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('lens-land-$_day'),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 640),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, child) => Transform.scale(
                    scaleX: 1 + 0.10 * (1 - t),
                    scaleY: 1 - 0.06 * (1 - t),
                    child: child,
                  ),
                  child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    boxShadow:
                        _contactShadow(context.springDeep, 0.5),
                  ),
                  child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: BackdropFilter(
                    // Lite quality drops the lens blur to a whisper.
                    filter: ui.ImageFilter.blur(
                        sigmaX: _isLite(context) ? 0.01 : 3,
                        sigmaY: _isLite(context) ? 0.01 : 3),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.springPrimary
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                            color: context.springPrimary, width: 1.4),
                      ),
                      child: Text('$_day',
                          style: TextStyle(
                              color: context.springIsDark
                                  ? Colors.white
                                  : context.springDeep,
                              fontWeight: FontWeight.w900,
                              fontSize: 20)),
                    ),
                  ),
                  ),
                  ),
                ),
                )),
              ),
            ),
          ]);
        }),
        _foot(context,
            '${_weekFull[DateTime(2026, 12, _day).weekday - 1]} · $_day December'),
      ]),
    );
  }

  /// One month as a paper page: week header plus a fixed six-row
  /// grid, so every month page is exactly the same size while it
  /// turns. [back] renders the reverse of the sheet — the same grid
  /// showing through faintly under a paper tint.
  Widget _monthPage(BuildContext context, int month,
      {bool interactive = false, bool back = false, int? year}) {
    final offset = DateTime(year ?? _year, month + 1, 1).weekday - 1;
    final days = _daysIn(month, year);
    final dark = context.springIsDark;
    final page = Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: 0.16)
              : context.springPrimary.withValues(alpha: 0.14),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.34 : 0.10),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(children: [
        Row(children: [
          for (final d in _week)
            Expanded(
              child: Center(
                child: Text(d,
                    style: TextStyle(
                        color: context.springSubInk,
                        fontSize: 11,
                        fontWeight: FontWeight.w800)),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        for (var row = 0; row < 6; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: (row * 7 + col - offset) < 1 ||
                            (row * 7 + col - offset) > days
                        ? const SizedBox(height: 42)
                        : _dayCell(
                            context,
                            row * 7 + col - offset,
                            interactive &&
                                row * 7 + col - offset == _day,
                            false, () {
                            if (!interactive) return;
                            setState(
                                () => _day = row * 7 + col - offset);
                            _emit();
                          },
                            interactive: interactive,
                            semanticLabel:
                                '${_monthsFull[month]} ${row * 7 + col - offset}'),
                  ),
                ),
            ]),
          ),
      ]),
    );
    if (!back) {
      return interactive ? page : ExcludeSemantics(child: page);
    }
    // Reverse of the sheet: print shows through faintly, paper tint
    // on top. The 3D rotation mirrors it, exactly like a real page.
    return ExcludeSemantics(
        child: Stack(children: [
      page,
      Positioned.fill(
        child: IgnorePointer(
          child: Container(
            decoration: BoxDecoration(
              color: (dark ? const Color(0xFF1C1C22) : Colors.white)
                  .withValues(alpha: 0.84),
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ),
    ]));
  }

  /// The month page turns like real paper: drag it (or tap an arrow)
  /// and the whole page flips in 3D around the left spine — front
  /// face, edge-on at halfway, then the faint show-through back —
  /// revealing the next month underneath, with a moving cast shadow.
  /// Releasing a short drag lets the page fall back to where it was.
  Widget _pageCurl(BuildContext context) {
    final dark = context.springIsDark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        Row(children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: () => _turnPage(-1),
            icon: Icon(Icons.chevron_left_rounded,
                color: context.springPrimary),
          ),
          Expanded(
            child: Semantics(
              label: '${_monthsFull[_month]} $_year',
              child: ExcludeSemantics(
                child: SpringRollingText('${_monthsFull[_month]} $_year',
                    axis: Axis.horizontal,
                    direction: _monthDir.toDouble(),
                    style: TextStyle(
                        color: context.springInk,
                        fontWeight: FontWeight.w900,
                        fontSize: 17)),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: () => _turnPage(1),
            icon: Icon(Icons.chevron_right_rounded,
                color: context.springPrimary),
          ),
        ]),
        const SizedBox(height: 6),
        LayoutBuilder(builder: (context, c) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) {
              _flipDragDx = 0;
              _flipDragged = false;
            },
            onHorizontalDragUpdate: (d) {
              if (_reduceMotion(context)) return;
              _flipDragDx += d.delta.dx;
              if (!_flipping && _flipDragDx.abs() > 10) {
                // Finger has grabbed the page: start the turn in the
                // drag direction and follow the finger from here.
                SpringHaptics.selection();
                setState(() {
                  _beginFlip(_flipDragDx < 0 ? 1 : -1);
                  _flipDragged = true;
                });
              }
              if (_flipping && _flipDragged) {
                _flip.value =
                    (_flipDragDx.abs() / (c.maxWidth * 0.85))
                        .clamp(0.0, 1.0);
              }
            },
            onHorizontalDragEnd: (d) {
              if (!_flipping || !_flipDragged) return;
              final v = d.primaryVelocity ?? 0;
              final flung = _monthDir > 0 ? v < -220 : v > 220;
              final commit = flung || _flip.value > 0.35;
              final remaining = commit
                  ? (1 - _flip.value)
                  : _flip.value;
              _flip
                  .animateTo(commit ? 1 : 0,
                      duration: _motionDuration(
                          context,
                          Duration(
                              milliseconds:
                                  (200 + 820 * remaining).round())),
                      // Paper slap: the leaf overshoots flat by a
                      // degree and settles, either way it lands.
                      curve: const Cubic(0.45, 0, 0.15, 1.06))
                  .whenComplete(() => _finishFlip(commit: commit));
            },
            onHorizontalDragCancel: () {
              if (_flipping && _flipDragged) {
                _flip
                    .animateTo(0,
                        duration: _motionDuration(context,
                            const Duration(milliseconds: 320)),
                        curve: Curves.easeOutCubic)
                    .whenComplete(() => _finishFlip(commit: false));
              }
            },
            child: AnimatedBuilder(
              animation: _flip,
              builder: (context, _) {
                if (!_flipping) {
                  return _monthPage(context, _month,
                      interactive: true);
                }
                final t = _flip.value;
                // Next month: the old page turns away around the left
                // spine. Previous month: the incoming page turns in
                // from the left, back face first.
                final turningMonth =
                    _monthDir > 0 ? _flipFrom : _month;
                final underMonth =
                    _monthDir > 0 ? _month : _flipFrom;
                final angle = _monthDir > 0
                    ? -math.pi * t
                    : -math.pi * (1 - t);
                final showBack = angle.abs() > math.pi / 2;
                final lift =
                    math.sin(math.pi * t).clamp(0.0, 1.0);
                return Stack(clipBehavior: Clip.none, children: [
                  // Month underneath, shaded by the turning page.
                  RepaintBoundary(
                      child: _monthPage(context, underMonth, year: _monthDir > 0 ? _year : _flipFromYear)),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            colors: [
                              Colors.black
                                  .withValues(alpha: 0.30 * lift),
                              Colors.black.withValues(alpha: 0),
                            ],
                            stops: const [0, 0.55],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Spine contact shadow: darkest at the binding,
                  // widening as the leaf stands edge-on.
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 10 + 30 * lift,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black
                                  .withValues(alpha: 0.26 * lift),
                              Colors.black.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // The turning page itself: ONE whole calendar page
                  // rotating around the left spine, exactly like
                  // turning a real calendar leaf. A single rigid
                  // sheet (not sliced copies) keeps the motion
                  // perfectly smooth; light and shade travel across
                  // it and the faint show-through back appears past
                  // edge-on, mirrored like real paper.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: Transform(
                          alignment: Alignment.centerLeft,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0009)
                            ..rotateY(angle),
                          child: Stack(children: [
                            _monthPage(context, turningMonth,
                                back: showBack,
                                year: _monthDir > 0
                                    ? _flipFromYear
                                    : _year),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius:
                                        BorderRadius.circular(18),
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withValues(
                                            alpha: (dark ? 0.10 : 0.18) *
                                                lift),
                                        Colors.black.withValues(
                                            alpha: 0.26 * lift),
                                      ],
                                      stops: const [0, 1],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ]);
              },
            ),
          );
        }),
        _foot(context,
            'Drag the page to flip · $_day ${_months[_month]}'),
      ]),
    );
  }

  /// One sheet of the tear-off pad for [month]: warm paper in both
  /// themes (a real desk pad does not turn navy at night), a big
  /// month title, circular day cells with no boxes, and a pull
  /// handle on the live sheet. [lift] deepens the shadow as the
  /// sheet bends away from the pad.
  Widget _tearSheet(BuildContext context, int month,
      {required bool interactive, double lift = 0, int? year}) {
    final firstWeekday =
        DateTime(year ?? _year, month + 1, 1).weekday - 1;
    final days = _daysIn(month, year);
    const ink = Color(0xFF1B2A44);
    const muted = Color(0xFF7A8699);
    final paperTop = context.springIsDark
        ? const Color(0xFFF8F2E4)
        : const Color(0xFFFFFCF4);
    final paperBottom = context.springIsDark
        ? const Color(0xFFEFE4CC)
        : const Color(0xFFF6EDD8);
    final sheet = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [paperTop, paperBottom],
        ),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(6),
          bottom: Radius.circular(20),
        ),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.08),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20 + lift * 0.14),
            blurRadius: 14 + lift * 26,
            offset: Offset(0, 6 + lift * 18),
          ),
        ],
      ),
      child: Stack(children: [
        // Faint paper fibres so the sheet reads as paper, not a card.
        Positioned.fill(
          child: RepaintBoundary(
              child: SpringDecorative(
                  child: CustomPaint(
                      painter: _PaperPainter(lite: _isLite(context))))),
        ),
        Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    _monthsFull[month],
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w900,
                      fontSize: 27,
                      letterSpacing: -0.6,
                      height: 1,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: context.springPrimary
                          .withValues(alpha: 0.45),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    '${year ?? _year}',
                    style: TextStyle(
                      color: context.springDeep,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      _week[i].substring(0, 1),
                      style: TextStyle(
                        color: i >= 5
                            ? context.springPrimary
                            : muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(children: [
              for (var row = 0; row < 6; row++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(children: [
                    for (var col = 0; col < 7; col++)
                      Expanded(
                        child: Builder(builder: (context) {
                          final day =
                              row * 7 + col - firstWeekday + 1;
                          if (day < 1 || day > days) {
                            return const SizedBox(height: 36);
                          }
                          final selected =
                              day == _day.clamp(1, days);
                          final weekend = col >= 5;
                          void pickDay() {
                            SpringHaptics.selection();
                            setState(() => _day = day);
                            _emit();
                          }

                          final cell = GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: interactive ? pickDay : null,
                            child: SizedBox(
                              height: 36,
                              child: Center(
                                child: AnimatedScale(
                                  scale: selected ? 1.12 : 1,
                                  duration: const Duration(
                                      milliseconds: 380),
                                  curve: Curves.easeOutBack,
                                  child: AnimatedContainer(
                                    duration: const Duration(
                                        milliseconds: 320),
                                    curve: Curves.easeOutCubic,
                                    width: 32,
                                    height: 32,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: selected
                                          ? context.springFlood
                                          : const LinearGradient(
                                              colors: [
                                                Colors.transparent,
                                                Colors.transparent,
                                              ],
                                            ),
                                      boxShadow: selected
                                          ? [
                                              BoxShadow(
                                                color: context
                                                    .springDeep
                                                    .withValues(
                                                        alpha: 0.45),
                                                blurRadius: 10,
                                                offset:
                                                    const Offset(0, 4),
                                              ),
                                            ]
                                          : const [],
                                    ),
                                    child: Text(
                                      '$day',
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : weekend
                                                ? context.springDeep
                                                : ink,
                                        fontWeight: selected
                                            ? FontWeight.w900
                                            : FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                          if (!interactive) return cell;
                          return _springA11y(
                            label: '${_monthsFull[month]} $day',
                            selected: selected,
                            onActivate: pickDay,
                            child: cell,
                          );
                        }),
                      ),
                  ]),
                ),
            ]),
          ),
          const Spacer(),
          // Pull handle: the affordance, only on the live sheet.
          if (interactive)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: ink.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Pull to tear',
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ]),
            )
          else
            const SizedBox(height: 30),
        ]),
      ]),
    );
    // The sheet underneath is a preview of next month; keep it out
    // of semantics and focus so only the live sheet is operable.
    return interactive ? sheet : ExcludeSemantics(child: sheet);
  }

  void _finishTear() {
    if (!mounted) return;
    SpringHaptics.selection();
    setState(() {
      if (_month == 11) _year++;
      _month = (_month + 1) % 12;
      if (_day > _daysIn(_month)) _day = _daysIn(_month);
      _tear.value = 0;
      _tearDragging = false;
      _tearTick = 0;
    });
    _emit();
  }

  void _tearAway() {
    if (_tear.isAnimating && _tear.value > 0.98) return;
    SpringHaptics.impact();
    if (_reduceMotion(context)) {
      _finishTear();
      return;
    }
    // Gravity finish: the rip completes, then the sheet accelerates
    // away like dropped paper instead of sliding at one speed.
    final remaining = 1 - _tear.value;
    _tear
        .animateTo(1,
            duration: _motionDuration(
                context,
                Duration(
                    milliseconds: (260 + 620 * remaining).round())),
            // Anticipation first: the sheet tugs up against the
            // perforation (value dips below the start), the fibres
            // strain, then gravity takes it.
            curve: const Cubic(0.55, -0.14, 0.85, 0.4))
        .whenComplete(_finishTear);
  }

  void _tearSpringBack() {
    _tearTick = 0;
    // Paper settle: the sheet slaps back onto the pad, overshoots
    // a hair past flat and relaxes.
    _tear.animateTo(0,
        duration: _motionDuration(context, const Duration(milliseconds: 680)),
        curve: const Cubic(0.34, 1.45, 0.64, 1));
  }

  /// Tear-off desk calendar, rebuilt as a physical pad: a binding
  /// stub stays attached at the top, the sheet bends toward you as
  /// you pull, the rip runs left to right along the perforation
  /// with haptic ticks, then the page falls away with gravity and
  /// next month settles up from the pad. Tap a day to pick it.
  Widget _tearOff(BuildContext context) {
    final nextMonth = (_month + 1) % 12;
    final weekday =
        _weekFull[DateTime(_year, _month + 1, _day).weekday - 1];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'Tear-off calendar',
            '${_months[_month]} $_day'),
        const SizedBox(height: 14),
        ClipRect(
          child: SizedBox(
            height: 364,
            child: AnimatedBuilder(
              animation: _tear,
              builder: (context, _) {
                // Raw value may overshoot below zero on the spring
                // back; that little bounce is the paper settling.
                final t = _tear.value;
                // Pull phase: finger-true stretch and bend while the
                // rip runs. Fall phase: gravity takes the sheet.
                final pull = (t / 0.38).clamp(0.0, 1.0);
                final fall = ((t - 0.38) / 0.62).clamp(0.0, 1.0);
                final drop = t <= 0.38
                    ? t * 210
                    : 80 + math.pow(fall, 1.7).toDouble() * 440;
                final bend = math.sin(
                    math.pi * (t * 1.12).clamp(-0.18, 1.0));
                // The next sheet springs up into place with a
                // small overshoot as the weight leaves the pad.
                final settle = Curves.easeOutBack
                    .transform(t.clamp(0.0, 1.0));
                return Stack(children: [
                  // Pad stack: two sheet edges peeking out behind.
                  Positioned(
                    left: 7,
                    right: 3,
                    top: 30,
                    bottom: 2,
                    child: Transform.rotate(
                      angle: 0.006,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFFE4D7B8),
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 3,
                    right: 6,
                    top: 26,
                    bottom: 5,
                    child: Transform.rotate(
                      angle: -0.005,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1E7CF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ),
                  // Next month on the pad, rising and brightening
                  // into place as the top sheet leaves.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 20,
                    bottom: 8,
                    child: Transform.translate(
                      offset: Offset(0, 7 * (1 - settle)),
                      child: Transform.scale(
                        scale: 0.972 + 0.028 * settle,
                        alignment: Alignment.topCenter,
                        child: Stack(children: [
                          _tearSheet(context, nextMonth,
                              interactive: false,
                              year: _month == 11 ? _year + 1 : _year),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                // Cast shade from the departing
                                // sheet, deepest while it bends
                                // over the pad, gone once it falls.
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withValues(
                                        alpha: (0.16 * (1 - settle) +
                                                0.20 *
                                                    bend *
                                                    (1 - fall))
                                            .clamp(0.0, 0.38)),
                                    Colors.black.withValues(
                                        alpha: (0.10 * (1 - settle))
                                            .clamp(0.0, 0.10)),
                                  ],
                                ),
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                  // Binding stub: stays on the pad, its lower edge
                  // turning jagged as the rip runs across.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: 30,
                    child: ClipPath(
                      clipper: _StubClipper(pull),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: context.springFlood,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                        ),
                        child: RepaintBoundary(child: SpringDecorative(child: CustomPaint(
                          painter: _PerforationPainter(
                            color: const Color(0xCCFFFFFF),
                            tear: pull,
                          ),
                          child: const SizedBox.expand(),
                        ))),
                      ),
                    ),
                  ),
                  // Contact shadow the stub casts on the sheet
                  // below it, thinning as the rip frees the page.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 28,
                    height: 12,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(
                                  alpha: 0.20 * (1 - pull * 0.6)),
                              Colors.black.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // The live sheet: bends toward the viewer while
                  // pulled, rips along the perforation, then falls
                  // with drift and twist like dropped paper.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 20,
                    bottom: 8,
                    child: Transform.translate(
                      offset: Offset(
                        // Dropped paper does not fall straight:
                        // it drifts and sways side to side.
                        fall * fall * 36 +
                            math.sin(fall * math.pi) * 12,
                        drop,
                      ),
                      child: Transform(
                        alignment: Alignment.topCenter,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0011)
                          ..rotateX(-0.30 * bend +
                              math.sin(fall * math.pi * 1.5) *
                                  0.10 *
                                  fall)
                          ..rotateZ(0.018 * pull +
                              0.10 * fall * fall +
                              math.sin(fall * math.pi * 2) *
                                  0.035 *
                                  fall),
                        child: ClipPath(
                          clipper: _RippedEdgeClipper(pull),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onVerticalDragStart: (_) {
                              _tearDragging = true;
                              SpringHaptics.selection();
                            },
                            onVerticalDragUpdate: (d) {
                              if (_tear.isAnimating) return;
                              _tear.value = (_tear.value +
                                      d.delta.dy / 280)
                                  .clamp(0.0, 1.0);
                              // Fibres giving way, tick by tick.
                              final tick =
                                  (_tear.value / 0.12).floor();
                              if (tick != _tearTick &&
                                  _tear.value > 0.02) {
                                _tearTick = tick;
                                SpringHaptics.selection();
                              }
                            },
                            onVerticalDragEnd: (d) {
                              _tearDragging = false;
                              final fling =
                                  (d.primaryVelocity ?? 0) > 420;
                              if (_tear.value > 0.30 || fling) {
                                _tearAway();
                              } else {
                                _tearSpringBack();
                              }
                            },
                            onVerticalDragCancel: () {
                              _tearDragging = false;
                              _tearSpringBack();
                            },
                            child: _tearSheet(context, _month,
                                interactive: true, lift: bend),
                          ),
                        ),
                      ),
                    ),
                  ),
                ]);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: _foot(context,
                '$weekday · $_day ${_monthsFull[_month]}'),
          ),
          _springA11y(
            label: 'Tear off page',
            touchTarget: true,
            onActivate: _tearAway,
            child: GestureDetector(
              onTap: _tearAway,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: context.springFlood,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 0.8),
                  boxShadow: [
                    BoxShadow(
                      color: context.springDeep
                          .withValues(alpha: 0.40),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.content_cut_rounded,
                        color: Colors.white, size: 15),
                    SizedBox(width: 6),
                    Text(
                      'Tear off page',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ]),
    );
  }


  void _finishSpiral() {
    if (!mounted) return;
    setState(() {
      if (_month == 11) _year++;
      _month = (_month + 1) % 12;
      if (_day > _daysIn(_month)) _day = _daysIn(_month);
      _spiral.value = 0;
    });
    _emit();
  }

  void _spiralAway() {
    if (_spiral.isAnimating && _spiral.value > 0.98) return;
    SpringHaptics.impact();
    if (_reduceMotion(context)) {
      _finishSpiral();
      return;
    }
    final remaining = 1 - _spiral.value;
    _spiral
        .animateTo(1,
            duration: _motionDuration(
                context,
                Duration(
                    milliseconds: (420 + 680 * remaining).round())),
            // Anticipation dip (the leaf presses back against the
            // rings) then a slap overshoot past flat behind.
            curve: const Cubic(0.5, -0.07, 0.18, 1.05))
        .whenComplete(_finishSpiral);
  }

  /// Spiral wall calendar: metal rings along the top binding, the
  /// whole month leaf flips upward around them like a real wall
  /// calendar — front face, edge-on, faint show-through back —
  /// while next month waits underneath. Drag the page up or tap
  /// Flip page; a short drag lets the leaf settle back.
  Widget _spiralFlip(BuildContext context) {
    final nextMonth = (_month + 1) % 12;
    final weekday =
        _weekFull[DateTime(_year, _month + 1, _day).weekday - 1];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'Wall calendar',
            '${_months[_month]} $_day'),
        const SizedBox(height: 10),
        SizedBox(
          height: 374,
          child: AnimatedBuilder(
            animation: _spiral,
            builder: (context, _) {
              // Raw value may dip below 0 (anticipation / spring
              // back) or overshoot past 1 (leaf slap): both read
              // as paper, so keep them, just bounded.
              final t = _spiral.value.clamp(-0.08, 1.06);
              final shade =
                  math.sin(math.pi * t).clamp(0.0, 1.0);
              return Stack(children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 30,
                  bottom: 0,
                  child: Transform.translate(
                    offset: Offset(0, 5 * (1 - t.clamp(0.0, 1.0))),
                    child: Transform.scale(
                    scale: 0.985 + 0.015 * t,
                    alignment: Alignment.topCenter,
                    child: Stack(children: [
                      _monthPage(context, nextMonth, year: _month == 11 ? _year + 1 : _year),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            // Cast shade of the turning leaf,
                            // deepest at the binding.
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(
                                    alpha: 0.30 * shade),
                                Colors.black.withValues(
                                    alpha: 0.06 * shade),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ]),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 30,
                  bottom: 0,
                  child: Transform(
                    alignment: Alignment.topCenter,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateX(-math.pi * t),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragUpdate: (d) {
                        if (_spiral.isAnimating) return;
                        _spiral.value =
                            (_spiral.value - d.delta.dy / 330)
                                .clamp(0.0, 1.0);
                      },
                      onVerticalDragEnd: (d) {
                        final fling =
                            (d.primaryVelocity ?? 0) < -420;
                        if (_spiral.value > 0.32 || fling) {
                          _spiralAway();
                        } else {
                          _spiral.animateTo(0,
                              duration: _motionDuration(context,
                                  const Duration(milliseconds: 620)),
                              curve: const Cubic(0.34, 1.45, 0.64, 1));
                        }
                      },
                      onVerticalDragCancel: () => _spiral.animateTo(0,
                          duration:
                              const Duration(milliseconds: 620),
                          curve: const Cubic(0.34, 1.45, 0.64, 1)),
                      child: Stack(children: [
                        _monthPage(context, _month,
                            interactive: t < 0.05,
                            back: t >= 0.5),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.white.withValues(
                                        alpha: 0.16 * shade),
                                    Colors.black.withValues(
                                        alpha: 0.22 * shade),
                                  ],
                                ),
                                borderRadius:
                                    BorderRadius.circular(18),
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
                // Ring contact shadow on the page below.
                Positioned(
                  left: 6,
                  right: 6,
                  top: 30,
                  height: 14,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(
                                alpha: 0.14 + 0.16 * shade),
                            Colors.black.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  top: 0,
                  height: 42,
                  // The rings flex a touch as the leaf hauls on
                  // them edge-on, then relax.
                  child: Transform.translate(
                    offset: Offset(0, shade * 2.5),
                    child: Transform.rotate(
                      angle: shade * 0.008,
                      child: const IgnorePointer(
                        child: RepaintBoundary(
                            child: SpringDecorative(
                                child: CustomPaint(
                          painter: _SpiralRingsPainter(),
                          child: SizedBox.expand(),
                        ))),
                      ),
                    ),
                  ),
                ),
              ]);
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: _foot(context,
                '$weekday · $_day ${_monthsFull[_month]}'),
          ),
          _springA11y(
            label: 'Flip page',
            touchTarget: true,
            onActivate: _spiralAway,
            child: GestureDetector(
              onTap: _spiralAway,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: context.springFlood,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 0.8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.flip_rounded,
                        color: Colors.white, size: 15),
                    SizedBox(width: 6),
                    Text('Flip page',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  void _orbitSettle() {
    final index = _orbitPos.round().clamp(0, 30);
    setState(() {
      _orbitPos = index.toDouble();
      _day = index + 1;
      _month = 11;
    });
    _emit();
  }

  /// Orbit date: December's days ride an elliptical orbit around
  /// the month planet. Drag to spin the ring — days swing toward
  /// you, grow and brighten at the front, shrink behind — then
  /// the nearest day settles at the front. Tap a day to fly it in.
  Widget _orbitDate(BuildContext context) {
    final reduced = _reduceMotion(context);
    final weekday = _weekFull[DateTime(2026, 12, _day).weekday - 1];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'December orbit', 'Dec $_day'),
        const SizedBox(height: 8),
        LayoutBuilder(builder: (context, c) {
          final width = c.maxWidth;
          void stepOrbit(int dir) {
            SpringHaptics.selection();
            _orbitPos = (_orbitPos.round() + dir).clamp(0, 30).toDouble();
            _orbitSettle();
          }

          return _SpringAdjustable(
            label: 'December day',
            value: 'December $_day',
            increasedValue: 'December ${(_day + 1).clamp(1, 31)}',
            decreasedValue: 'December ${(_day - 1).clamp(1, 31)}',
            onIncrease: () => stepOrbit(1),
            onDecrease: () => stepOrbit(-1),
            child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => _orbitDragging = true,
            onHorizontalDragUpdate: (d) {
              final before = _orbitPos.round();
              setState(() {
                _orbitPos =
                    (_orbitPos - d.delta.dx / 30).clamp(0.0, 30.0);
                _day = _orbitPos.round().clamp(0, 30) + 1;
                _month = 11;
              });
              if (_orbitPos.round() != before) {
                SpringHaptics.selection();
              }
            },
            onHorizontalDragEnd: (d) {
              _orbitDragging = false;
              _orbitPos = (_orbitPos -
                      (d.primaryVelocity ?? 0) / 900)
                  .clamp(0.0, 30.0);
              _orbitSettle();
            },
            onHorizontalDragCancel: () {
              _orbitDragging = false;
              _orbitSettle();
            },
            child: Container(
              height: 302,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: context.springIsDark
                      ? const [Color(0xFF07142E), Color(0xFF10294F)]
                      : const [Color(0xFFEAF3FF), Color(0xFFD7E8FF)],
                ),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 0.8),
              ),
              child: AnimatedBuilder(
                animation: _ambient,
                builder: (context, _) =>
                    TweenAnimationBuilder<double>(
                  tween: Tween(end: _orbitPos),
                  duration: Duration(
                      milliseconds:
                          (_orbitDragging || reduced) ? 1 : 720),
                  // The ring recoils a step against the throw,
                  // swings the day past the front and settles.
                  curve: _anticipateSpring,
                  builder: (context, pos, _) {
                    final cx = width / 2;
                    const cy = 151.0;
                    final rx = width / 2 - 36;
                    const ry = 104.0;
                    final visible = <int>[
                      for (var i = 0; i < 31; i++)
                        if ((i - pos).abs() <= 6.2) i,
                    ]..sort((a, b) {
                        double depth(int i) =>
                            math.sin(math.pi / 2 +
                                (i - pos) * 0.42);
                        return depth(a).compareTo(depth(b));
                      });
                    return Stack(children: [
                      Positioned.fill(
                        child: RepaintBoundary(
                            child: SpringDecorative(
                                child: CustomPaint(
                          painter: _OrbitPainter(
                            ambient: (reduced || _isLite(context))
                                ? 0
                                : _ambient.value,
                            pos: pos,
                            primary: context.springPrimary,
                            dark: context.springIsDark,
                            lite: _isLite(context),
                          ),
                        ))),
                      ),
                      // The month planet at the centre.
                      Positioned(
                        left: cx - 47,
                        top: cy - 47,
                        width: 94,
                        height: 94,
                        // The planet answers each new day with a
                        // small gravitational pulse.
                        child: TweenAnimationBuilder<double>(
                          key: ValueKey('planet-$_day'),
                          tween: Tween(begin: 0, end: 1),
                          duration:
                              const Duration(milliseconds: 520),
                          curve: _springSettle,
                          builder: (context, t, child) =>
                              Transform.scale(
                            scale: 1 + 0.045 * (1 - t),
                            child: child,
                          ),
                          child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: context.springFlood,
                            border: Border.all(
                                color: Colors.white
                                    .withValues(alpha: 0.45),
                                width: 1),
                            boxShadow: [
                              BoxShadow(
                                color: context.springDeep
                                    .withValues(alpha: 0.55),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('DEC',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                      letterSpacing: 2)),
                              Text('$_day',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 30,
                                      height: 1)),
                              const Text('2026',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11)),
                            ],
                          ),
                          ),
                        ),
                      ),
                      for (final i in visible)
                        Builder(builder: (context) {
                          final delta = i - pos;
                          final angle =
                              math.pi / 2 + delta * 0.42;
                          final depth = math.sin(angle);
                          final scale = (0.62 +
                                  0.38 *
                                      ((depth + 1) / 2))
                              .clamp(0.55, 1.0);
                          final size = 46 * scale;
                          final selected = delta.abs() < 0.5;
                          return Positioned(
                            left: cx +
                                math.cos(angle) * rx -
                                size / 2,
                            top: cy +
                                math.sin(angle) * ry -
                                size / 2,
                            width: size,
                            height: size,
                            child: GestureDetector(
                              onTap: () {
                                SpringHaptics.selection();
                                setState(() {
                                  _orbitPos = i.toDouble();
                                  _day = i + 1;
                                  _month = 11;
                                });
                                _emit();
                              },
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: selected
                                      ? context.springFlood
                                      : LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            Color.lerp(
                                                context.springSurface,
                                                context.springPrimary,
                                                0.10 +
                                                    0.22 *
                                                        ((depth + 1) /
                                                            2))!,
                                            context.springSurface,
                                          ],
                                        ),
                                  border: Border.all(
                                    color: selected
                                        ? Colors.white
                                            .withValues(alpha: 0.5)
                                        : context.springSubInk
                                            .withValues(alpha: 0.25),
                                    width: 0.8,
                                  ),
                                  // Every orb casts a shadow sized
                                  // by its depth: front orbs float
                                  // high, back orbs sit flat.
                                  boxShadow: _contactShadow(
                                      context.springDeep,
                                      selected
                                          ? 0.9
                                          : 0.12 +
                                              0.55 *
                                                  ((depth + 1) / 2)),
                                ),
                                child: Text('${i + 1}',
                                    style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : context.springInk,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14 * scale)),
                              ),
                            ),
                          );
                        }),
                    ]);
                  },
                ),
              ),
            ),
          ));
        }),
        const SizedBox(height: 10),
        _foot(context,
            '$weekday · $_day December · drag the orbit'),
      ]),
    );
  }

  Widget _origamiGrid(BuildContext context,
      {required bool interactive, bool exposeSemantics = false}) {
    final offset = DateTime(2026, _month + 1, 1).weekday - 1;
    final days = _daysIn(_month);
    final grid = Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        border: Border.all(
          color: context.springIsDark
              ? Colors.white.withValues(alpha: 0.14)
              : context.springPrimary.withValues(alpha: 0.12),
          width: 0.8,
        ),
      ),
      child: Column(children: [
        SizedBox(
          height: 16,
          child: Row(children: [
            for (final d in _week)
              Expanded(
                child: Center(
                  child: Text(d,
                      style: TextStyle(
                          color: context.springSubInk,
                          fontSize: 11,
                          fontWeight: FontWeight.w800)),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 6),
        for (var row = 0; row < 6; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 2),
                    child: (row * 7 + col - offset) < 1 ||
                            (row * 7 + col - offset) > days
                        ? const SizedBox(height: 34)
                        : Builder(builder: (context) {
                            final day = row * 7 + col - offset;
                            void pick() {
                              SpringHaptics.selection();
                              setState(() => _day = day);
                              _emit();
                            }

                            final cell = GestureDetector(
                            onTap: interactive ? pick : null,
                            child: AnimatedContainer(
                              duration:
                                  const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient:
                                    row * 7 + col - offset == _day
                                        ? context.springFlood
                                        : LinearGradient(colors: [
                                            context.springSurface,
                                            context.springSurface,
                                          ]),
                                borderRadius:
                                    BorderRadius.circular(11),
                              ),
                              child: Text(
                                  '${row * 7 + col - offset}',
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color:
                                          row * 7 + col - offset ==
                                                  _day
                                              ? Colors.white
                                              : context.springInk,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13)),
                            ),
                          );
                            // Only one of the four panel slices
                            // exposes semantics, and as a plain
                            // button node: a focus ring would be
                            // clipped by the panel slice.
                            if (!interactive || !exposeSemantics) {
                              return ExcludeSemantics(child: cell);
                            }
                            return Semantics(
                              button: true,
                              selected: day == _day,
                              label: '${_monthsFull[_month]} $day',
                              onTap: pick,
                              child: ExcludeSemantics(child: cell),
                            );
                          }),
                  ),
                ),
            ]),
          ),
      ]),
    );
    return exposeSemantics ? grid : ExcludeSemantics(child: grid);
  }

  void _origamiToggle() {
    SpringHaptics.impact();
    _origamiOpen = !_origamiOpen;
    final target = _origamiOpen ? 1.0 : 0.0;
    if (_reduceMotion(context)) {
      setState(() => _origami.value = target);
      return;
    }
    _origami.animateTo(target,
        duration: _motionDuration(context, const Duration(milliseconds: 1200)),
        // The strip first presses down against the unfold
        // (anticipation), panels overshoot flat and settle.
        curve: const Cubic(0.5, -0.06, 0.22, 1.05));
  }

  /// Origami month: the calendar is folded paper. Tap Unfold and
  /// four creased panels open one after another, each rotating
  /// around its crease with travelling shade, until the month
  /// lies flat; Fold stacks them back into a compact strip.
  /// Drag the strip vertically to scrub the fold by hand.
  Widget _origamiMonth(BuildContext context) {
    final weekday =
        _weekFull[DateTime(2026, _month + 1, _day).weekday - 1];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'Origami month',
            '${_months[_month]} $_day'),
        const SizedBox(height: 12),
        AnimatedBuilder(
          animation: _origami,
          builder: (context, _) {
            // Raw value may dip below 0 or overshoot past 1 with
            // the anticipation/spring curve; bounded, both read
            // as paper pressing and slapping flat.
            final t = _origami.value.clamp(-0.06, 1.04);
            // One month grid, exactly 268 tall (10 top padding +
            // 16 weekday row + 6 gap + 6 rows of 38 + 8 bottom
            // padding), shown through four 67-tall panel slices.
            const panelH = 67.0;
            const gridH = panelH * 4;
            final height = 58 + gridH * t;
            return SizedBox(
              height: height,
              child: Stack(children: [
                for (var i = 3; i >= 0; i--)
                  Builder(builder: (context) {
                    // Panels open one after another down the
                    // creases, each finishing before the next is
                    // halfway: a travelling unfold, not a fan.
                    final local =
                        ((t * 1.42) - i * 0.14).clamp(0.0, 1.0);
                    final eased =
                        Curves.easeOutCubic.transform(local);
                    final fold = (1 - eased) *
                        (i.isEven ? -1.28 : 1.28);
                    return Positioned(
                      left: 0,
                      right: 0,
                      top: 58 + i * panelH * t,
                      height: panelH,
                      child: Transform(
                        alignment: Alignment.topCenter,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0013)
                          ..rotateX(fold),
                        // Slice i of the ONE month grid: the full
                        // grid is laid out at its real height and
                        // shifted up by i panels, clipped to this
                        // panel, so the four panels join into a
                        // single calendar instead of repeating the
                        // weekday header and first week four times.
                        child: ClipRect(
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: 0,
                                right: 0,
                                top: -i * panelH,
                                height: gridH,
                                child: IgnorePointer(
                                  ignoring: t < 0.98,
                                  child: _origamiGrid(context,
                                      interactive: t >= 0.98,
                                      exposeSemantics: i == 0),
                                ),
                              ),
                              // Travelling fold shade: the panel
                              // is dark while creased, brightens
                              // as it lies flat; the crease edge
                              // keeps a contact line of shadow.
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.white.withValues(
                                              alpha: 0.10 *
                                                  (1 - local)),
                                          Colors.black.withValues(
                                              alpha: 0.30 *
                                                  (1 - local)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                // Crease lines between panels: a shadow line with
                // a paper highlight just under it, like a real
                // fold catching light on one side.
                for (var i = 1; i < 4; i++) ...[
                  Positioned(
                    left: 6,
                    right: 6,
                    top: 58 + i * panelH * t,
                    height: 1,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(
                              alpha:
                                  (0.22 * t).clamp(0.0, 0.22)),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 6,
                    right: 6,
                    top: 59 + i * panelH * t,
                    height: 1,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(
                              alpha:
                                  (0.16 * t).clamp(0.0, 0.16)),
                        ),
                      ),
                    ),
                  ),
                ],
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 54,
                  child: _springA11y(
                    label: '${_monthsFull[_month]} 2026',
                    toggled: _origamiOpen,
                    value: _origamiOpen ? 'Calendar open' : 'Calendar closed',
                    onActivate: _origamiToggle,
                    child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _origamiToggle,
                    onVerticalDragUpdate: (d) {
                      if (_origami.isAnimating) return;
                      _origami.value =
                          (_origami.value + d.delta.dy / 300)
                              .clamp(0.0, 1.0);
                    },
                    onVerticalDragEnd: (d) {
                      // A fling decides by direction; a slow
                      // release settles to the nearest state.
                      final v = d.primaryVelocity ?? 0;
                      _origamiOpen = v > 420
                          ? true
                          : v < -420
                              ? false
                              : _origami.value > 0.45;
                      if (_reduceMotion(context)) {
                        setState(() =>
                            _origami.value = _origamiOpen ? 1 : 0);
                        return;
                      }
                      _origami.animateTo(
                          _origamiOpen ? 1 : 0,
                          duration: _motionDuration(context,
                              const Duration(milliseconds: 820)),
                          curve: _springSettle);
                    },
                    onVerticalDragCancel: () {
                      _origamiOpen = _origami.value > 0.45;
                      _origami.animateTo(
                          _origamiOpen ? 1 : 0,
                          duration: _motionDuration(context,
                              const Duration(milliseconds: 620)),
                          curve: _springSettle);
                    },
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        gradient: context.springFlood,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: Colors.white
                                .withValues(alpha: 0.35),
                            width: 0.8),
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep
                                .withValues(alpha: 0.40),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(children: [
                        const Icon(Icons.calendar_month_rounded,
                            color: Colors.white, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${_monthsFull[_month]} 2026',
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 16),
                          ),
                        ),
                        AnimatedRotation(
                          turns: t * 0.5,
                          duration:
                              const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          child: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: Colors.white),
                        ),
                      ]),
                    ),
                  )),
                ),
              ]),
            );
          },
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: _foot(context,
                '$weekday · $_day ${_monthsFull[_month]}'),
          ),
          _springA11y(
            label: _origamiOpen ? 'Fold month' : 'Unfold month',
            touchTarget: true,
            onActivate: _origamiToggle,
            child: GestureDetector(
              onTap: _origamiToggle,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: context.springFlood,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 0.8),
                ),
                child: AnimatedBuilder(
                  animation: _origami,
                  builder: (context, _) => Text(
                    _origamiOpen ? 'Fold month' : 'Unfold month',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 12),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  void _waterSettle() {
    final mins = (_waterHour * 12).round() * 5;
    setState(() {
      _waterHour = mins / 60;
      _hour = mins ~/ 60;
      _minute = mins % 60;
      _pm = _hour >= 12;
      if (_hour > 12) _hour -= 12;
      if (_hour == 0) _hour = 12;
    });
    _emit();
  }

  /// Water clock: time is the liquid level in a glass vessel.
  /// Drag the surface up as the day fills the vessel — waves
  /// slosh with your finger, bubbles rise, the floating capsule
  /// rides the surface — and it settles on five minutes.
  Widget _waterClock(BuildContext context) {
    final reduced = _reduceMotion(context);
    void pick(Offset local, Size size) {
      final t =
          ((size.height - 41 - local.dy) / (size.height - 92))
              .clamp(0.0, 1.0);
      final next = 6 + t * 12;
      final tick = (next * 2).floor();
      if (tick != _waterTick) {
        _waterTick = tick;
        SpringHaptics.selection();
      }
      setState(() => _waterHour = next);
    }

    final phase = _waterHour < 9
        ? 'Morning fill'
        : _waterHour < 12
            ? 'Late morning'
            : _waterHour < 15
                ? 'Afternoon'
                : _waterHour < 17.8
                    ? 'Golden hour'
                    : 'Evening full';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'Water clock', _fmtMin(_waterHour * 60)),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, c) {
          final size = Size(c.maxWidth, 258);
          void stepWater(int dir) {
            SpringHaptics.selection();
            setState(() => _waterHour =
                (_waterHour + dir * 0.25).clamp(6.0, 18.0));
            _waterSettle();
          }

          return _SpringAdjustable(
            label: 'Water clock time',
            value: _fmtMin(_waterHour * 60),
            increasedValue:
                _fmtMin((_waterHour + 0.25).clamp(6.0, 18.0) * 60),
            decreasedValue:
                _fmtMin((_waterHour - 0.25).clamp(6.0, 18.0) * 60),
            onIncrease: () => stepWater(1),
            onDecrease: () => stepWater(-1),
            child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => pick(d.localPosition, size),
            onTapUp: (_) => _waterSettle(),
            onPanStart: (d) {
              _waterDragging = true;
              pick(d.localPosition, size);
            },
            onPanUpdate: (d) {
              _waterSlosh =
                  (_waterSlosh + d.delta.dy * 0.08).clamp(-1.0, 1.0);
              pick(d.localPosition, size);
            },
            onPanEnd: (_) {
              _waterDragging = false;
              _waterSettle();
            },
            onPanCancel: () {
              _waterDragging = false;
              _waterSettle();
            },
            child: Container(
              height: 258,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 0.8),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: AnimatedBuilder(
                animation: _ambient,
                builder: (context, _) =>
                    TweenAnimationBuilder<double>(
                  tween: Tween(end: _waterHour),
                  duration: Duration(
                      milliseconds:
                          (_waterDragging || reduced) ? 1 : 780),
                  // The level dips against the change, surges
                  // past the mark and settles like real liquid.
                  curve: _anticipateSpring,
                  builder: (context, hour, _) =>
                      TweenAnimationBuilder<double>(
                    // Slosh decays with an elastic wobble after
                    // release instead of snapping flat.
                    tween: Tween(
                        end: _waterDragging ? _waterSlosh : 0.0),
                    duration: Duration(
                        milliseconds:
                            _waterDragging ? 120 : 1100),
                    curve: _waterDragging
                        ? Curves.easeOutCubic
                        : Curves.elasticOut,
                    builder: (context, slosh, _) => RepaintBoundary(
                        child: SpringDecorative(
                            child: CustomPaint(
                    painter: _WaterClockPainter(
                      hour: hour,
                      ambient: (reduced || _isLite(context))
                          ? 0
                          : _ambient.value,
                      slosh: slosh,
                      primary: context.springPrimary,
                      deep: context.springDeep,
                      accent: context.springAccent,
                      dark: context.springIsDark,
                      lite: _isLite(context),
                    ),
                    child: const SizedBox.expand(),
                    ))),
                    ),
                ),
              ),
            ),
          ));
        }),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final chip in const [
              (6.0, '6 AM'),
              (9.0, '9 AM'),
              (12.0, '12 PM'),
              (15.0, '3 PM'),
              (18.0, '6 PM'),
            ])
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3),
                  child: _springA11y(
                    label: chip.$2,
                    selected: (_waterHour - chip.$1).abs() < 0.01,
                    touchTarget: true,
                    onActivate: () {
                      SpringHaptics.selection();
                      setState(() => _waterHour = chip.$1);
                      _waterSettle();
                    },
                    child: GestureDetector(
                    onTap: () {
                      SpringHaptics.selection();
                      setState(() => _waterHour = chip.$1);
                      _waterSettle();
                    },
                    child: AnimatedContainer(
                      duration:
                          const Duration(milliseconds: 380),
                      curve: _springSettle,
                      transform: Matrix4.diagonal3Values(
                          (_waterHour - chip.$1).abs() < 0.01
                              ? 1.07
                              : 1.0,
                          (_waterHour - chip.$1).abs() < 0.01
                              ? 1.07
                              : 1.0,
                          1.0),
                      transformAlignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient:
                            (_waterHour - chip.$1).abs() < 0.01
                                ? context.springFlood
                                : LinearGradient(colors: [
                                    context.springSurface,
                                    context.springSurface,
                                  ]),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color:
                              (_waterHour - chip.$1).abs() < 0.01
                                  ? Colors.white
                                      .withValues(alpha: 0.35)
                                  : context.springSubInk
                                      .withValues(alpha: 0.16),
                          width: 0.8,
                        ),
                        boxShadow:
                            (_waterHour - chip.$1).abs() < 0.01
                                ? _contactShadow(
                                    context.springDeep, 0.55)
                                : const [],
                      ),
                      child: Text(
                        chip.$2,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color:
                              (_waterHour - chip.$1).abs() < 0.01
                                  ? Colors.white
                                  : context.springInk,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(children: [
          SpringDecorative(child: Icon(Icons.water_drop_rounded,
              color: context.springPrimary, size: 17)),
          const SizedBox(width: 7),
          Expanded(
            child: _foot(context,
                '$phase · level reads ${_fmtMin(_waterHour * 60)}'),
          ),
        ]),
      ]),
    );
  }


  Widget _arch(BuildContext context) {
    const base = 21;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'This week', 'Dec ${base + _archSel}'),
        const SizedBox(height: 10),
        _SpringAdjustable(
          label: 'Day of week',
          value: '${_weekFull[_archSel % 7]} December ${base + _archSel}',
          increasedValue:
              '${_weekFull[(_archSel + 1).clamp(0, 6) % 7]} December ${base + (_archSel + 1).clamp(0, 6)}',
          decreasedValue:
              '${_weekFull[(_archSel - 1).clamp(0, 6) % 7]} December ${base + (_archSel - 1).clamp(0, 6)}',
          onIncrease: () {
            SpringHaptics.selection();
            setState(() {
              _archSel = (_archSel + 1).clamp(0, 6);
              _archPos = _archSel.toDouble();
              _day = base + _archSel;
            });
            _emit();
          },
          onDecrease: () {
            SpringHaptics.selection();
            setState(() {
              _archSel = (_archSel - 1).clamp(0, 6);
              _archPos = _archSel.toDouble();
              _day = base + _archSel;
            });
            _emit();
          },
          child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) => _archDragging = true,
          onHorizontalDragUpdate: (d) {
            // Continuous position: cards ride the arch with the
            // finger, heights interpolate, nothing steps or pops.
            final next = (_archPos - d.delta.dx / 46).clamp(0.0, 6.0);
            final nearest = next.round();
            if (nearest != _archSel) SpringHaptics.selection();
            setState(() {
              _archPos = next;
              _archSel = nearest;
              _day = base + nearest;
            });
          },
          onHorizontalDragEnd: (_) {
            setState(() {
              _archDragging = false;
              _archPos = _archSel.toDouble();
            });
            _emit();
          },
          onHorizontalDragCancel: () {
            setState(() {
              _archDragging = false;
              _archPos = _archSel.toDouble();
            });
            _emit();
          },
          child: SizedBox(
            height: 128,
            child: LayoutBuilder(builder: (context, c) {
              final slot = c.maxWidth / 7;
              return TweenAnimationBuilder<double>(
                tween: Tween(end: _archPos),
                duration: Duration(milliseconds: _archDragging ? 1 : 560),
                curve: _springSettle,
                builder: (context, pos, _) => Stack(children: [
                  for (var i = 0; i < 7; i++)
                    Builder(builder: (context) {
                      final dist = (i - pos).abs().clamp(0.0, 3.0);
                      final lift = 1 - dist / 3;
                      return Positioned(
                        left: i * slot + 3,
                        top: 8 + dist * 10,
                        width: slot - 6,
                        height: 104 - dist * 7,
                        child: GestureDetector(
                          onTap: () {
                            SpringHaptics.selection();
                            setState(() {
                              _archSel = i;
                              _archPos = i.toDouble();
                              _day = base + i;
                            });
                            _emit();
                          },
                          // Cards lean away from the crest like
                          // dominoes on the arch; the crest card
                          // stands straight and casts the deepest
                          // contact shadow.
                          child: Transform.rotate(
                            angle: (i - pos) * 0.028,
                            alignment: Alignment.bottomCenter,
                            child: AnimatedContainer(
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutCubic,
                            decoration: BoxDecoration(
                              gradient: _grad(context, i == _archSel, false),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: i == _archSel
                                    ? Colors.white.withValues(alpha: 0.35)
                                    : context.springSubInk.withValues(alpha: 0.10),
                                width: 0.8,
                              ),
                              boxShadow: _contactShadow(
                                  context.springDeep,
                                  0.15 + 0.7 * lift),
                            ),
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(_week[i % 7],
                                      style: TextStyle(
                                          color: i == _archSel ? Colors.white : context.springSubInk,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 4),
                                  Text('${base + i}',
                                      style: TextStyle(
                                          color: i == _archSel ? Colors.white : context.springInk,
                                          fontSize: 19 + 5 * lift,
                                          fontWeight: FontWeight.w900)),
                                ]),
                            ),
                          ),
                        ),
                      );
                    }),
                ]),
              );
            }),
          ),
        )),
        _foot(context, 'Slide the arch · Dec ${base + _archSel}'),
      ]),
    );
  }

  /// The moon reshapes through its real phase as the date changes.
  /// One big cylinder drum: values curve away in 3D, the centre sits
  /// under a magnifying glass band, ends stretch like rubber.
  Widget _cylinder(BuildContext context) {
    final centre = _drumPos.round().clamp(1, 31);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'Pick a day', '$centre Dec 2026'),
        const SizedBox(height: 6),
        _SpringAdjustable(
          label: 'December day',
          value: 'December $centre',
          increasedValue: 'December ${(centre + 1).clamp(1, 31)}',
          decreasedValue: 'December ${(centre - 1).clamp(1, 31)}',
          onIncrease: () {
            SpringHaptics.selection();
            setState(() {
              _drumPos = (centre + 1).clamp(1, 31).toDouble();
              _day = _drumPos.round();
            });
            _emit();
          },
          onDecrease: () {
            SpringHaptics.selection();
            setState(() {
              _drumPos = (centre - 1).clamp(1, 31).toDouble();
              _day = _drumPos.round();
            });
            _emit();
          },
          child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (_) => _drumDragging = true,
          onVerticalDragUpdate: (d) {
            setState(() {
              var next = _drumPos - d.delta.dy / 34;
              // Rubber ends: past 1 / 31 the drum only stretches.
              if (next < 1) next = 1 - math.min(0.85, (1 - next) * 0.25);
              if (next > 31) next = 31 + math.min(0.85, (next - 31) * 0.25);
              _drumPos = next;
            });
          },
          onVerticalDragEnd: (d) {
            SpringHaptics.selection();
            setState(() {
              _drumDragging = false;
              // Carry a little fling momentum, then spring-snap.
              final flung = _drumPos - (d.primaryVelocity ?? 0) / 900;
              _drumPos = flung.round().clamp(1, 31).toDouble();
              _day = _drumPos.round();
            });
            _emit();
          },
          onVerticalDragCancel: () {
            setState(() {
              _drumDragging = false;
              _drumPos = _drumPos.round().clamp(1, 31).toDouble();
              _day = _drumPos.round();
            });
            _emit();
          },
          child: ClipRect(child: SizedBox(
            height: 190,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _drumPos),
              duration: Duration(milliseconds: _drumDragging ? 1 : 560),
              curve: _springSettle,
              builder: (context, pos, _) => Stack(
                  alignment: Alignment.center,
                  children: [
              for (var off = -2; off <= 2; off++)
                Builder(builder: (context) {
                  final value = pos.round() + off;
                  if (value < 1 || value > 31) {
                    return const SizedBox.shrink();
                  }
                  final delta = value - pos;
                  final tilt = (delta * 0.42).clamp(-1.15, 1.15);
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0016)
                      ..multiply(Matrix4.translationValues(0, delta * 42, 0))
                      ..rotateX(tilt),
                    child: Text('$value',
                        style: TextStyle(
                          color: Color.lerp(
                              context.springPrimary,
                              context.springSubInk,
                              (delta.abs() * 0.55).clamp(0.0, 1.0))!
                              .withValues(
                                  alpha:
                                      (1 - delta.abs() * 0.24).clamp(0.18, 1)),
                          // Continuous size: no 30 -> 40 pop as the
                          // centre value changes mid-spin.
                          fontSize: 28 + 10 * (1 - delta.abs().clamp(0.0, 1.0)),
                          fontWeight: FontWeight.w900,
                          shadows: [
                            Shadow(
                              color: context.springDeep.withValues(
                                  alpha: 0.35 *
                                      (1 - delta.abs().clamp(0.0, 1.0))),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        )),
                  );
                }),
              IgnorePointer(
                child: RepaintBoundary(child: SpringDecorative(child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow:
                        _contactShadow(context.springDeep, 0.4),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter:
                          ui.ImageFilter.blur(sigmaX: 0.01, sigmaY: 0.01),
                      child: Container(
                        width: 150,
                        height: 58,
                        decoration: BoxDecoration(
                          color: context.springPrimary
                              .withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: context.springPrimary
                                  .withValues(alpha: 0.45),
                              width: 0.8),
                        ),
                      ),
                    ),
                  ),
                ))),
              ),
                  ]),
            ),
          )),
        )),
        const SizedBox(height: 6),
        _foot(context,
            '${_weekFull[DateTime(2026, 12, centre).weekday - 1]} · $centre December'),
      ]),
    );
  }

  /// Keyboard / screen-reader step for the booking block: 15
  /// minutes, with the same busy-hour rejection (shake + warning +
  /// settle on the far side) as releasing a drag there.
  void _stepBlock(int dir, double top, double bottom) {
    var next = (_blockStart + dir * 0.25).clamp(top, bottom - _blockLen);
    if (next < 13 && next + _blockLen > 12) {
      SpringHaptics.warning();
      _shake++;
      next = dir > 0 ? 13 : 12 - _blockLen;
      next = next.clamp(top, bottom - _blockLen);
    } else {
      SpringHaptics.selection();
    }
    setState(() {
      _blockStart = next;
      _syncBlock();
    });
    _emit();
  }

  /// Drag a glass booking block down the day timeline; it snaps to
  /// 15 minutes and shakes back out of the busy hour.
  Widget _timeline(BuildContext context) {
    const top = 7.0;
    const bottom = 19.0;
    const height = 344.0;
    const axisHeight = 288.0;
    // Axis ends at 7 PM with room below it for the fixed-height
    // block: at the latest start (6:30 PM) the block bottom sits
    // inside the plot, never over the duration chips.
    double yFor(double hour) =>
        12 + (hour - top) / (bottom - top) * axisHeight;
    String fmt(double hour) => _fmtMin(hour * 60);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'Drag to book',
            '${fmt(_blockStart)} · ${_blockLen}h'),
        const SizedBox(height: 12),
        TweenAnimationBuilder<double>(
          key: ValueKey('shake-$_shake'),
          tween: Tween(begin: 0, end: 1),
          duration: _motionDuration(context, const Duration(milliseconds: 420)),
          builder: (context, t, child) => Transform.translate(
            offset: Offset(
                _shake == 0 ? 0 : math.sin(t * math.pi * 6) * 7 * (1 - t),
                0),
            child: child,
          ),
          child: SizedBox(
            height: height,
            child: LayoutBuilder(builder: (context, c) {
              return Stack(children: [
                for (var h = 8; h <= 18; h += 2)
                  Positioned(
                    top: yFor(h.toDouble()) - 7,
                    left: 0,
                    right: 0,
                    child: SpringDecorative(child: Row(children: [
                      SizedBox(
                        width: 62,
                        child: Text(fmt(h.toDouble()), maxLines: 1, softWrap: false,
                            style: TextStyle(
                                color: context.springSubInk,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800)),
                      ),
                      Expanded(
                        child: Container(
                          height: 1,
                          color: context.springSubInk
                              .withValues(alpha: 0.16),
                        ),
                      ),
                    ])),
                  ),
                // Busy hour band.
                Positioned(
                  left: 68,
                  right: 0,
                  top: yFor(12),
                  height: yFor(13) - yFor(12),
                  child: Semantics(
                    label: 'Busy from 12:00 to 1:00 PM',
                    child: ExcludeSemantics(child: Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 10),
                    decoration: BoxDecoration(
                      color: _inBusy ? context.springAccent.withValues(alpha: 0.30) : context.springSubInk.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(_inBusy ? 'Busy 12-1 PM · keep dragging' : 'Busy · 12:00-1:00 PM',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: context.springSubInk,
                            fontSize: 11,
                            fontWeight: FontWeight.w800)),
                  ))),
                ),
                AnimatedPositioned(
                  // Direct finger follow while dragging; spring snap
                  // only on release (240ms lag felt like rubber).
                  duration: Duration(milliseconds: _blockDragging ? 1 : 480),
                  curve: _springSettle,
                  left: 68,
                  right: 0,
                  top: yFor(_blockStart),
                  // Fixed-size block whatever the duration: the
                  // label carries the length, the block never
                  // shrinks to an unreadable sliver at 0.5h.
                  // 48 tall so the drag target meets the minimum.
                  height: 48,
                  child: _SpringAdjustable(
                    label: 'Booking start',
                    value:
                        '${fmt(_blockStart)} to ${fmt(_blockStart + _blockLen)}',
                    increasedValue:
                        fmt((_blockStart + 0.25).clamp(top, bottom - _blockLen)),
                    decreasedValue:
                        fmt((_blockStart - 0.25).clamp(top, bottom - _blockLen)),
                    onIncrease: () => _stepBlock(1, top, bottom),
                    onDecrease: () => _stepBlock(-1, top, bottom),
                    child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: (_) =>
                        setState(() => _blockDragging = true),
                    onVerticalDragUpdate: (d) {
                      final deltaH =
                          d.delta.dy / axisHeight * (bottom - top);
                      var next = _blockStart + deltaH;
                      next = next.clamp(top, bottom - _blockLen);
                      // Drag freely through the busy hour (so the
                      // afternoon is reachable); only settling
                      // there is rejected on release.
                      final overlapsBusy =
                          next < 13 && next + _blockLen > 12;
                      if (overlapsBusy && !_inBusy) {
                        SpringHaptics.warning();
                      }
                      _inBusy = overlapsBusy;
                      if (next != _blockStart) {
                        SpringHaptics.selection();
                        setState(() {
                          _blockStart = next;
                          _syncBlock();
                        });
                        _emit();
                      }
                    },
                    onVerticalDragEnd: (_) {
                      setState(() {
                        _blockDragging = false;
                        var snapped = (_blockStart * 4).round() / 4;
                        // Never settle overlapping the busy hour.
                        if (snapped < 13 && snapped + _blockLen > 12) {
                          _shake++;
                          snapped = (snapped + _blockLen / 2) < 12.5
                              ? 12 - _blockLen
                              : 13;
                        }
                        _inBusy = false;
                        _blockStart =
                            snapped.clamp(top, bottom - _blockLen);
                        _syncBlock();
                      });
                      _emit();
                    },
                    onVerticalDragCancel: () {
                      setState(() {
                        _blockDragging = false;
                        var snapped = (_blockStart * 4).round() / 4;
                        if (snapped < 13 &&
                            snapped + _blockLen > 12) {
                          snapped = (snapped + _blockLen / 2) < 12.5
                              ? 12 - _blockLen
                              : 13;
                        }
                        _inBusy = false;
                        _blockStart =
                            snapped.clamp(top, bottom - _blockLen);
                        _syncBlock();
                      });
                      _emit();
                    },
                    // The block lifts off the timeline while held:
                    // it grows a touch and its contact shadow
                    // spreads, then it plants itself on release.
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      transform: Matrix4.diagonal3Values(
                          _blockDragging ? 1.02 : 1.0,
                          _blockDragging ? 1.06 : 1.0,
                          1.0),
                      transformAlignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        gradient: context.springFlood,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 0.8),
                        boxShadow: _contactShadow(context.springDeep,
                            _blockDragging ? 0.95 : 0.5),
                      ),
                      child: Text(
                          'Booked · ${fmt(_blockStart)} → ${fmt(_blockStart + _blockLen)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5)),
                    ),
                  )),
                ),
              ]);
            }),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 8, children: [
          for (final len in _durations)
            _springA11y(
              label: 'Duration ${len % 1 == 0 ? len.toInt() : len} hours',
              selected: _blockLen == len,
              touchTarget: true,
              onActivate: () {
                SpringHaptics.selection();
                setState(() {
                  _blockLen = len;
                  _blockStart = _blockStart.clamp(top, bottom - len);
                  if (_blockStart < 13 && _blockStart + len > 12) {
                    _blockStart = 13;
                  }
                  _syncBlock();
                });
                _emit();
              },
              child: GestureDetector(
                onTap: () {
                  SpringHaptics.selection();
                  setState(() {
                    _blockLen = len;
                    _blockStart = _blockStart.clamp(top, bottom - len);
                    if (_blockStart < 13 && _blockStart + len > 12) {
                      _blockStart = 13;
                    }
                    _syncBlock();
                  });
                  _emit();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  width: 64, height: 36, alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: _grad(context, _blockLen == len, false),
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: _blockLen == len
                        ? _contactShadow(context.springDeep, 0.5)
                        : const [],
                  ),
                  child: Text('${len % 1 == 0 ? len.toInt() : len}h',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: _blockLen == len ? Colors.white : context.springInk,
                          fontWeight: FontWeight.w900, fontSize: 13)),
                ),
            )),
        ]),
        const SizedBox(height: 8),
        _foot(context, 'Drag block · busy 12-1 PM'),
      ]),
    );
  }

  /// Keyboard / screen-reader step for the ruler, settling exactly
  /// like releasing the drag (5-minute snap, emitted time synced).
  void _stepRuler(double delta) {
    SpringHaptics.selection();
    setState(() {
      _rulerMin = ((_rulerMin + delta).clamp(360, 1320) / 5).round() * 5;
      _slosh = 0;
      _minute = _rulerMin.round() % 60;
      _hour = (_rulerMin ~/ 60) % 12 == 0
          ? 12
          : (_rulerMin ~/ 60) % 12;
      _pm = _rulerMin >= 720;
    });
    _emit();
  }

  /// Curved ruler rolls under a fixed needle while liquid sloshes
  /// in the dial, lagging the drag and wobbling to rest.
  Widget _ruler(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'Liquid ruler', _fmtMin(_rulerMin)),
        const SizedBox(height: 12),
        _SpringAdjustable(
          label: 'Ruler time',
          value: _fmtMin(_rulerMin),
          increasedValue: _fmtMin((_rulerMin + 15).clamp(360, 1320)),
          decreasedValue: _fmtMin((_rulerMin - 15).clamp(360, 1320)),
          onIncrease: () => _stepRuler(15),
          onDecrease: () => _stepRuler(-15),
          child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) => _rulerDragging = true,
          onHorizontalDragUpdate: (d) {
            setState(() {
              _rulerMin =
                  (_rulerMin - d.delta.dx * 1.6).clamp(360, 1320);
              _slosh = (_slosh * 0.82 + d.delta.dx * 0.012).clamp(-1, 1);
            });
          },
          onHorizontalDragCancel: () {
            setState(() {
              _rulerDragging = false;
              _slosh = 0;
              _rulerMin = (_rulerMin / 5).round() * 5;
              _minute = _rulerMin.round() % 60;
              _hour = (_rulerMin ~/ 60) % 12 == 0
                  ? 12
                  : (_rulerMin ~/ 60) % 12;
              _pm = _rulerMin >= 720;
            });
            _emit();
          },
          onHorizontalDragEnd: (_) {
            SpringHaptics.selection();
            setState(() {
              _rulerDragging = false;
              _slosh = 0;
              _rulerMin = (_rulerMin / 5).round() * 5;
              _minute = _rulerMin.round() % 60;
              _hour = (_rulerMin ~/ 60) % 12 == 0
                  ? 12
                  : (_rulerMin ~/ 60) % 12;
              _pm = _rulerMin >= 720;
            });
            _emit();
          },
          child: SizedBox(
            height: 150,
            child: TweenAnimationBuilder<double>(
              // Animate TO the slosh target (decaying to 0 on release)
              // instead of restarting an elastic tween every drag tick.
              tween: Tween(end: _slosh),
              duration:
                  Duration(milliseconds: _rulerDragging ? 140 : 900),
              curve: _rulerDragging ? Curves.easeOutCubic : Curves.elasticOut,
              builder: (context, slosh, _) =>
                  TweenAnimationBuilder<double>(
                tween: Tween(end: _rulerMin),
                duration:
                    Duration(milliseconds: _rulerDragging ? 1 : 480),
                curve: _springSettle,
                builder: (context, mins, _) => RepaintBoundary(
                    child: SpringDecorative(
                        child: CustomPaint(
                size: const Size(double.infinity, 150),
                painter: _RulerPainter(
                  minutes: mins,
                  slosh: slosh,
                  primary: context.springPrimary,
                  deep: context.springDeep,
                  accent: context.springAccent,
                  ink: context.springSubInk,
                  dark: context.springIsDark,
                ),
                ))),
              ),
            ),
          ),
        )),
        _foot(context, 'Drag the ruler · needle stays, liquid sloshes'),
      ]),
    );
  }

  /// Sun and moon ride an arc and the whole sky changes with the
  /// hour: dawn, day, dusk, night with stars.
  void _skySettle() {
    setState(() {
      _skyHour = (_skyHour * 12).round() / 12;
      final h = ((_skyHour % 24) + 24) % 24;
      _hour = h.floor() % 12 == 0 ? 12 : h.floor() % 12;
      _minute = ((h % 1) * 60).round() % 60;
      _pm = h >= 12;
    });
    _emit();
  }

  Widget _sky(BuildContext context) {
    final h = ((_skyHour % 24) + 24) % 24;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'Sky arc time', _fmtMin(h * 60)),
        const SizedBox(height: 12),
        _SpringAdjustable(
          label: 'Sky arc time',
          value: _fmtMin(h * 60),
          increasedValue: _fmtMin((h + 0.25) * 60),
          decreasedValue: _fmtMin((h - 0.25) * 60),
          onIncrease: () {
            SpringHaptics.selection();
            setState(() => _skyHour += 0.25);
            _skySettle();
          },
          onDecrease: () {
            SpringHaptics.selection();
            setState(() => _skyHour -= 0.25);
            _skySettle();
          },
          child: LayoutBuilder(builder: (context, c) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            // Invert the painted arc: x 26..width-26 spans the
            // current 12-hour half (day or night), so tapping the
            // sun/moon reads the time it shows.
            final arcT = ((d.localPosition.dx - 26) /
                    (c.maxWidth - 52))
                .clamp(0.0, 1.0);
            final isDay = h >= 6 && h < 18;
            final target = isDay ? 6 + arcT * 12 : 18 + arcT * 12;
            var delta = (target - _skyHour) % 24;
            if (delta > 12) delta -= 24;
            setState(() => _skyHour += delta);
          },
          onTapUp: (_) => _skySettle(),
          onHorizontalDragStart: (_) => _skyDragging = true,
          onHorizontalDragUpdate: (d) {
            // One full width of drag = one full day, so the sun
            // stays exactly under the finger.
            setState(() => _skyHour += d.delta.dx / (c.maxWidth - 52) * 12);
          },
          onHorizontalDragEnd: (_) {
            SpringHaptics.selection();
            setState(() => _skyDragging = false);
            _skySettle();
          },
          onHorizontalDragCancel: () {
            setState(() => _skyDragging = false);
            _skySettle();
          },
          child: Container(
            height: 168,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25), width: 0.8),
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _skyHour),
              duration: Duration(milliseconds: _skyDragging ? 1 : 780),
              curve: _anticipateSpring,
              builder: (context, hour, _) => RepaintBoundary(
                  child: SpringDecorative(
                      child: CustomPaint(
                painter: _SkyPainter(
                  hour: hour,
                  primary: context.springPrimary,
                  deep: context.springDeep,
                  accent: context.springAccent,
                  lite: _isLite(context),
                ),
                child: const SizedBox.expand(),
              ))),
            ),
          ),
        ))),
        const SizedBox(height: 8),
        _foot(context,
            h < 5
                ? 'Night · stars out'
                : h < 8
                    ? 'Dawn · sky warms'
                    : h < 17
                        ? 'Daytime'
                        : h < 20
                            ? 'Dusk · sky cools'
                            : 'Night · stars out'),
      ]),
    );
  }

  void _sunSettle() {
    setState(() {
      _sunHour = ((_sunHour * 12).round() / 12).clamp(6.0, 18.0);
      _hour = _sunHour.floor() % 12 == 0 ? 12 : _sunHour.floor() % 12;
      _minute = ((_sunHour % 1) * 60).round() % 60;
      _pm = _sunHour >= 12;
    });
    _emit();
  }

  String get _sunPhase {
    if (_sunHour < 7.5) return 'Sunrise';
    if (_sunHour < 11) return 'Morning';
    if (_sunHour < 13.5) return 'Midday';
    if (_sunHour < 16.5) return 'Afternoon';
    if (_sunHour < 17.8) return 'Golden hour';
    return 'Sunset';
  }

  /// Sundial time, rebuilt as a living scene: the sun travels its
  /// arc over hills and drifting clouds, and the brass gnomon's
  /// shadow points AT the hour it reads — west in the morning,
  /// north at noon, east in the evening — long and soft at the
  /// ends of the day, short and sharp at midday. Drag the sun,
  /// tap the dial, or use the quick chips; settles on 5 minutes.
  Widget _sundial(BuildContext context) {
    void pick(Offset local, Size size) {
      double next;
      if (local.dy > 146) {
        // Tapping the dial itself reads left-to-right, like the
        // shadow sweeping across it.
        final nx = ((local.dx - size.width / 2) /
                (size.width / 2 - 28))
            .clamp(-1.0, 1.0);
        final t = 0.5 + math.asin(nx) / math.pi;
        next = 6 + t * 12;
      } else {
        final centre = Offset(size.width / 2, 146);
        final v = local - centre;
        if (v.distance < 18) return;
        var a = math.atan2(v.dy, v.dx);
        if (a > 0) a -= math.pi * 2;
        final t = ((a + math.pi) / math.pi).clamp(0.0, 1.0);
        next = 6 + t * 12;
      }
      // A soft tick every half hour the shadow crosses.
      final tick = (next * 2).floor();
      if (tick != _sunTick) {
        _sunTick = tick;
        SpringHaptics.selection();
      }
      setState(() => _sunHour = next);
    }

    final reduced = _reduceMotion(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'Sundial time', _fmtMin(_sunHour * 60)),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, c) {
          final size = Size(c.maxWidth, 252);
          void stepSun(int dir) {
            SpringHaptics.selection();
            setState(() => _sunHour =
                (_sunHour + dir * 0.25).clamp(6.0, 18.0));
            _sunSettle();
          }

          return _SpringAdjustable(
            label: 'Sundial time',
            value: _fmtMin(_sunHour * 60),
            increasedValue:
                _fmtMin((_sunHour + 0.25).clamp(6.0, 18.0) * 60),
            decreasedValue:
                _fmtMin((_sunHour - 0.25).clamp(6.0, 18.0) * 60),
            onIncrease: () => stepSun(1),
            onDecrease: () => stepSun(-1),
            child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => pick(d.localPosition, size),
            onTapUp: (_) => _sunSettle(),
            onPanStart: (d) {
              _sunDragging = true;
              pick(d.localPosition, size);
            },
            onPanUpdate: (d) => pick(d.localPosition, size),
            onPanEnd: (_) {
              _sunDragging = false;
              _sunSettle();
            },
            onPanCancel: () {
              _sunDragging = false;
              _sunSettle();
            },
            child: Container(
              height: 252,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 0.8),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: AnimatedBuilder(
                animation: _ambient,
                builder: (context, _) =>
                    TweenAnimationBuilder<double>(
                  tween: Tween(end: _sunHour),
                  duration: Duration(
                      milliseconds:
                          (_sunDragging || reduced) ? 1 : 780),
                  // The sun recoils a step, sweeps past the hour
                  // and settles; the shadow follows throughout.
                  curve: _anticipateSpring,
                  builder: (context, hour, _) => RepaintBoundary(
                      child: SpringDecorative(
                          child: CustomPaint(
                    painter: _SundialPainter(
                      hour: hour,
                      ambient: (reduced || _isLite(context))
                          ? 0
                          : _ambient.value,
                      primary: context.springPrimary,
                      deep: context.springDeep,
                      accent: context.springAccent,
                      dark: context.springIsDark,
                      lite: _isLite(context),
                    ),
                    child: const SizedBox.expand(),
                  ))),
                ),
              ),
            ),
          ));
        }),
        const SizedBox(height: 12),
        // Quick chips: one tap to the day's landmarks, the sun
        // glides there and the shadow sweeps with it.
        Row(
          children: [
            for (final chip in const [
              (6.0, '6 AM'),
              (9.0, '9 AM'),
              (12.0, '12 PM'),
              (15.0, '3 PM'),
              (18.0, '6 PM'),
            ])
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3),
                  child: _springA11y(
                    label: chip.$2,
                    selected: (_sunHour - chip.$1).abs() < 0.01,
                    touchTarget: true,
                    onActivate: () {
                      SpringHaptics.selection();
                      setState(() => _sunHour = chip.$1);
                      _sunSettle();
                    },
                    child: GestureDetector(
                    onTap: () {
                      SpringHaptics.selection();
                      setState(() => _sunHour = chip.$1);
                      _sunSettle();
                    },
                    child: AnimatedContainer(
                      duration:
                          const Duration(milliseconds: 380),
                      curve: _springSettle,
                      transform: Matrix4.diagonal3Values(
                          (_sunHour - chip.$1).abs() < 0.01
                              ? 1.07
                              : 1.0,
                          (_sunHour - chip.$1).abs() < 0.01
                              ? 1.07
                              : 1.0,
                          1.0),
                      transformAlignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 8),
                      alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: (_sunHour - chip.$1).abs() < 0.01
                        ? context.springFlood
                        : LinearGradient(colors: [
                            context.springSurface,
                            context.springSurface,
                          ]),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: (_sunHour - chip.$1).abs() < 0.01
                          ? Colors.white.withValues(alpha: 0.35)
                          : context.springSubInk
                              .withValues(alpha: 0.16),
                      width: 0.8,
                    ),
                    boxShadow: (_sunHour - chip.$1).abs() < 0.01
                        ? _contactShadow(context.springDeep, 0.55)
                        : const [],
                  ),
                  child: Text(
                    chip.$2,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: (_sunHour - chip.$1).abs() < 0.01
                          ? Colors.white
                          : context.springInk,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                      ),
                    ),
                  )),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(children: [
          SpringDecorative(
              child: Icon(
            _sunHour < 12
                ? Icons.wb_twilight_rounded
                : Icons.wb_sunny_rounded,
            color: context.springPrimary,
            size: 17,
          )),
          const SizedBox(width: 7),
          Expanded(
            child: _foot(context,
                '$_sunPhase · shadow reads ${_fmtMin(_sunHour * 60)}'),
          ),
        ]),
      ]),
    );
  }

  /// Pick the hour and the face morphs into minutes; tap the hour in
  /// the readout to morph back.
  Widget _hourMinute(BuildContext context) {
    void pick(Offset local) {
      const c = Offset(105, 105);
      final v = local - c;
      if (v.distance < 16) return;
      var a = math.atan2(v.dy, v.dx) + math.pi / 2;
      if (a < 0) a += math.pi * 2;
      final idx = (a / (math.pi * 2) * 12).round() % 12;
      if (_minuteMode) {
        // Turning minutes carries the hour, crossing 12 flips AM/PM.
        var deltaMin = idx * 5 - _minute;
        if (deltaMin > 30) deltaMin -= 60;
        if (deltaMin < -30) deltaMin += 60;
        if (deltaMin == 0) return;
        SpringHaptics.selection();
        var total = (_hour % 12) * 60 + _minute + deltaMin;
        var pm = _pm;
        if (total >= 720) { total -= 720; pm = !pm; }
        if (total < 0) { total += 720; pm = !pm; }
        setState(() {
          _pm = pm;
          _hour = total ~/ 60 == 0 ? 12 : total ~/ 60;
          _minute = total % 60;
          _morphMinuteAngle += deltaMin / 60 * math.pi * 2;
          // Slow continuous carry: 60 minutes = one hour notch.
          _morphHourAngle += deltaMin / 720 * math.pi * 2;
        });
        _emit();
        return;
      }
      final nextHour = idx == 0 ? 12 : idx;
      if (nextHour == _hour) return;
      SpringHaptics.selection();
      var deltaHours = (nextHour % 12) - (_hour % 12);
      if (deltaHours > 6) deltaHours -= 12;
      if (deltaHours < -6) deltaHours += 12;
      setState(() {
        _hour = nextHour;
        // Keep the minute fraction: hand stays between numerals.
        _morphHourAngle += deltaHours / 12 * math.pi * 2;
      });
      _emit();
    }

    // Keyboard / screen-reader step, mirroring pick(): minutes
    // carry the hour and flip AM/PM across 12, hours wrap.
    void stepMorph(int dir) {
      SpringHaptics.selection();
      if (_minuteMode) {
        final deltaMin = dir * 5;
        var total = (_hour % 12) * 60 + _minute + deltaMin;
        var pm = _pm;
        if (total >= 720) { total -= 720; pm = !pm; }
        if (total < 0) { total += 720; pm = !pm; }
        setState(() {
          _pm = pm;
          _hour = total ~/ 60 == 0 ? 12 : total ~/ 60;
          _minute = total % 60;
          _morphMinuteAngle += deltaMin / 60 * math.pi * 2;
          _morphHourAngle += deltaMin / 720 * math.pi * 2;
        });
      } else {
        setState(() {
          _hour = (_hour % 12 + dir) % 12;
          if (_hour <= 0) _hour += 12;
          _morphHourAngle += dir / 12 * math.pi * 2;
        });
      }
      _emit();
    }

    final morphBase = (_pm ? 720 : 0) + (_hour % 12) * 60 + _minute;
    final morphStep = _minuteMode ? 5 : 60;
    final hourAngle = _morphHourAngle;
    final minuteAngle = _morphMinuteAngle;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        Row(children: [
          Expanded(
            child: SpringSequentialSwitcher(
              switchKey: 'morph-title-$_minuteMode',
              alignment: Alignment.centerLeft,
              child: Text(_minuteMode ? 'Pick minutes' : 'Pick hour',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: context.springInk,
                      fontWeight: FontWeight.w900,
                      fontSize: 16)),
            ),
          ),
          _springA11y(
            label: '$_timeLabel, set hour',
            selected: !_minuteMode,
            touchTarget: true,
            onActivate: () => setState(() => _minuteMode = false),
            child: GestureDetector(
            onTap: () => setState(() => _minuteMode = false),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                gradient: context.springFlood,
                borderRadius: BorderRadius.circular(99),
              ),
              child: SpringRollingText(_timeLabel,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 13)),
            ),
          )),
        ]),
        const SizedBox(height: 12),
        _SpringAdjustable(
          label: _minuteMode ? 'Minute hand' : 'Hour hand',
          value: _timeLabel,
          increasedValue: _fmtMin((morphBase + morphStep).toDouble()),
          decreasedValue: _fmtMin((morphBase - morphStep).toDouble()),
          onIncrease: () => stepMorph(1),
          onDecrease: () => stepMorph(-1),
          child: GestureDetector(
          onTapDown: (d) => pick(d.localPosition),
          onTapUp: (_) {
            if (!_minuteMode) {
              // Only emphasis morphs to the minute hand; neither
              // hand jumps to the other hand's angle.
              setState(() => _minuteMode = true);
            }
          },
          // Finger-down anchor: a drag picks from where it lands,
          // not from the first update after touch slop.
          onPanStart: (d) => pick(d.localPosition),
          onPanUpdate: (d) => pick(d.localPosition),
          onPanEnd: (_) {
            if (!_minuteMode) {
              setState(() => _minuteMode = true);
            }
          },
          child: SizedBox(
            width: 210,
            height: 210,
            child: Stack(alignment: Alignment.center, children: [
              Padding(
                padding: const EdgeInsets.all(5),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.springSurface,
                    border: Border.all(
                        color: context.springPrimary
                            .withValues(alpha: 0.25),
                        width: 0.8),
                    boxShadow:
                        _contactShadow(context.springDeep, 0.55),
                  ),
                ),
              ),
              // Minute ticks around the rim, longer on the hours,
              // so the minute hand has something to land on.
              for (var i = 0; i < 60; i++)
                Positioned(
                  left: 105 +
                      97 * math.cos(i / 60 * math.pi * 2) -
                      (i % 5 == 0 ? 1.5 : 1),
                  top: 105 +
                      97 * math.sin(i / 60 * math.pi * 2) -
                      (i % 5 == 0 ? 1.5 : 1),
                  child: Container(
                    width: i % 5 == 0 ? 3 : 2,
                    height: i % 5 == 0 ? 3 : 2,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.springPrimary.withValues(
                          alpha: i % 5 == 0 ? 0.55 : 0.20),
                    ),
                  ),
                ),
              // Both real hands always visible: short hour hand
              // (between numerals by minutes) + long minute hand.
              TweenAnimationBuilder<double>(
                tween: Tween(end: minuteAngle),
                duration: const Duration(milliseconds: 440),
                // Gear backlash settle on both hands.
                curve: _springSettle,
                builder: (context, a, child) =>
                    Transform.rotate(angle: a, child: child),
                child: Align(
                  alignment: Alignment.centerRight,
                  // Long, thin minute hand with a short tail.
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    width: _minuteMode ? 94 : 88,
                    height: _minuteMode ? 6 : 4,
                    margin: EdgeInsets.only(right: _minuteMode ? 26 : 32),
                    decoration: BoxDecoration(
                      color: context.springPrimary,
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: _minuteMode
                          ? _contactShadow(context.springPrimary, 0.7)
                          : _contactShadow(context.springPrimary, 0.3),
                    ),
                  ),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(end: hourAngle),
                // The hour hand is the heavier, slower movement:
                // it trails the minute hand and settles after it.
                duration: const Duration(milliseconds: 560),
                curve: _springSettle,
                builder: (context, a, child) =>
                    Transform.rotate(angle: a, child: child),
                child: Align(
                  alignment: Alignment.centerRight,
                  // Short, thick hour hand: unmistakably distinct
                  // from the minute hand at a glance.
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    width: _minuteMode ? 64 : 70,
                    height: _minuteMode ? 8 : 10,
                    margin: EdgeInsets.only(right: _minuteMode ? 56 : 50),
                    decoration: BoxDecoration(
                      color: context.springDeep,
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: !_minuteMode
                          ? _contactShadow(context.springDeep, 0.7)
                          : _contactShadow(context.springDeep, 0.3),
                    ),
                  ),
                ),
              ),
              // Numerals sit above the hands so hand tips never
              // cover or overlap the face text.
              for (var i = 0; i < 12; i++)
                Positioned(
                  left: 105 +
                      78 * math.cos(i / 12 * math.pi * 2 - math.pi / 2) -
                      17,
                  top: 105 +
                      78 * math.sin(i / 12 * math.pi * 2 - math.pi / 2) -
                      17,
                  child: SpringSequentialSwitcher(
                    switchKey: 'face-$_minuteMode-$i',
                    child: AnimatedScale(
                      scale: (_minuteMode
                              ? _minute == i * 5
                              : _hour == (i == 0 ? 12 : i))
                          ? 1.16
                          : 1,
                      duration: const Duration(milliseconds: 400),
                      curve: _springSettle,
                      child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _grad(
                            context,
                            _minuteMode
                                ? _minute == i * 5
                                : _hour == (i == 0 ? 12 : i),
                            false),
                        boxShadow: (_minuteMode
                                ? _minute == i * 5
                                : _hour == (i == 0 ? 12 : i))
                            ? _contactShadow(
                                context.springDeep, 0.65)
                            : const [],
                      ),
                      child: Text(
                          _minuteMode
                              ? (i * 5).toString().padLeft(2, '0')
                              : '${i == 0 ? 12 : i}',
                          style: TextStyle(
                              color: (_minuteMode
                                      ? _minute == i * 5
                                      : _hour == (i == 0 ? 12 : i))
                                  ? Colors.white
                                  : context.springInk,
                              fontWeight: FontWeight.w900,
                              fontSize: 12)),
                      ),
                    ),
                  ),
                ),
              Container(
                width: 15,
                height: 15,
                decoration: BoxDecoration(
                  gradient: context.springFlood,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.2),
                  boxShadow: _contactShadow(context.springDeep, 0.6),
                ),
              ),
            ]),
          ),
        )),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final minute in const [false, true])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _springA11y(
                label: minute ? 'Set minute hand' : 'Set hour hand',
                selected: _minuteMode == minute,
                touchTarget: true,
                onActivate: () {
                  SpringHaptics.selection();
                  setState(() => _minuteMode = minute);
                },
                child: GestureDetector(
                onTap: () {
                  SpringHaptics.selection();
                  setState(() => _minuteMode = minute);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 380),
                  curve: _springSettle,
                  transform: Matrix4.diagonal3Values(
                      _minuteMode == minute ? 1.05 : 1.0,
                      _minuteMode == minute ? 1.05 : 1.0,
                      1.0),
                  transformAlignment: Alignment.center,
                  width: 92, height: 38, alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: _grad(context, _minuteMode == minute, false),
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: _minuteMode == minute
                        ? _contactShadow(context.springDeep, 0.55)
                        : const [],
                  ),
                  child: Text(minute ? 'Minute' : 'Hour',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: _minuteMode == minute ? Colors.white : context.springInk,
                          fontWeight: FontWeight.w900)),
                ),
              )),
            ),
        ]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final pm in const [false, true])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _springA11y(
                label: pm ? 'PM' : 'AM',
                selected: _pm == pm,
                touchTarget: true,
                onActivate: () {
                  SpringHaptics.selection();
                  setState(() => _pm = pm);
                  _emit();
                },
                child: GestureDetector(
                onTap: () {
                  SpringHaptics.selection();
                  setState(() => _pm = pm);
                  _emit();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 380),
                  curve: _springSettle,
                  transform: Matrix4.diagonal3Values(
                      _pm == pm ? 1.05 : 1.0,
                      _pm == pm ? 1.05 : 1.0,
                      1.0),
                  transformAlignment: Alignment.center,
                  width: 64,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: _grad(context, _pm == pm, false),
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: _pm == pm
                        ? _contactShadow(context.springDeep, 0.55)
                        : const [],
                  ),
                  child: Text(pm ? 'PM' : 'AM',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: _pm == pm
                              ? Colors.white
                              : context.springInk,
                          fontWeight: FontWeight.w900)),
                ),
              )),
            ),
        ]),
        const SizedBox(height: 8),
        SpringSequentialSwitcher(
          switchKey: 'morph-foot-$_minuteMode',
          child: Text(
            _minuteMode
                ? 'Turn minutes · hour hand creeps slowly'
                : 'Pick hour · release for minutes',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: context.springPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 12),
          ),
        ),
      ]),
    );
  }

  /// Mechanical flip-clock digits; step by 15 minutes and each
  /// changed digit flips its top half down.
  Widget _flipClock(BuildContext context) {
    void step(int delta) {
      SpringHaptics.selection();
      setState(() {
        _flipMin = (_flipMin + delta) % 1440;
        if (_flipMin < 0) _flipMin += 1440;
        _hour = (_flipMin ~/ 60) % 12 == 0 ? 12 : (_flipMin ~/ 60) % 12;
        _minute = _flipMin % 60;
        _pm = _flipMin >= 720;
      });
      _emit();
    }

    final h = (_flipMin ~/ 60) % 12 == 0 ? 12 : (_flipMin ~/ 60) % 12;
    final digits = [
      h ~/ 10,
      h % 10,
      (_flipMin % 60) ~/ 10,
      _flipMin % 10,
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'Flip clock', _fmtMin(_flipMin.toDouble())),
        const SizedBox(height: 16),
        _SpringAdjustable(
          label: 'Flip clock time',
          value: _fmtMin(_flipMin.toDouble()),
          increasedValue: _fmtMin((_flipMin + 15).toDouble()),
          decreasedValue: _fmtMin((_flipMin - 15).toDouble()),
          onIncrease: () => step(15),
          onDecrease: () => step(-15),
          child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -120) step(15);
            if (v > 120) step(-15);
          },
          child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _FlipDigit(digit: digits[0], index: 0),
            const SizedBox(width: 6),
            _FlipDigit(digit: digits[1], index: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(':',
                  style: TextStyle(
                      color: context.springPrimary,
                      fontSize: 34,
                      fontWeight: FontWeight.w900)),
            ),
            _FlipDigit(digit: digits[2], index: 2),
            const SizedBox(width: 6),
            _FlipDigit(digit: digits[3], index: 3),
            const SizedBox(width: 10),
            SpringSequentialSwitcher(
              switchKey: 'flip-ampm-${_flipMin >= 720}',
              child: Text(_flipMin >= 720 ? 'PM' : 'AM',
                  style: TextStyle(
                      color: context.springPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w900)),
            ),
          ])),
        )),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final delta in const [-15, 15])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: _springA11y(
                label: delta > 0 ? 'Add 15 minutes' : 'Subtract 15 minutes',
                touchTarget: true,
                onActivate: () => step(delta),
                child: GestureDetector(
                onTap: () => step(delta),
                child: Container(
                  width: 92,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: _grad(context, delta > 0, false),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                        color: context.springSubInk
                            .withValues(alpha: 0.12),
                        width: 0.8),
                  ),
                  child: Text(delta > 0 ? '+15 min' : '−15 min',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: delta > 0
                              ? Colors.white
                              : context.springInk,
                          fontWeight: FontWeight.w900)),
                ),
              )),
            ),
        ]),
      ]),
    );
  }

  /// Odometer duration: every digit column rolls like a real
  /// counter, tens turning only as units wrap.
  Widget _odometer(BuildContext context) {
    void step(int delta) {
      final next = (_odoMin + delta).clamp(0, 720);
      if (next == _odoMin) return;
      SpringHaptics.selection();
      setState(() { _odoDir = delta < 0 ? -1 : 1; _odoMin = next; });
      widget.onChanged?.call(
          DateTime(2026, 12, _day, 10, 30).add(Duration(minutes: _odoMin)));
    }

    final h = _odoMin ~/ 60;
    final m = _odoMin % 60;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(context),
      child: Column(children: [
        _header(context, 'Odometer duration', '${h}h ${m}m'),
        const SizedBox(height: 16),
        _SpringAdjustable(
          label: 'Odometer duration',
          value: '$h hours $m minutes',
          increasedValue:
              '${(_odoMin + 15).clamp(0, 720) ~/ 60} hours ${(_odoMin + 15).clamp(0, 720) % 60} minutes',
          decreasedValue:
              '${(_odoMin - 15).clamp(0, 720) ~/ 60} hours ${(_odoMin - 15).clamp(0, 720) % 60} minutes',
          onIncrease: () => step(15),
          onDecrease: () => step(-15),
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _OdoDigit(value: h ~/ 10, direction: _odoDir),
          _OdoDigit(value: h % 10, direction: _odoDir),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text('h',
                style: TextStyle(
                    color: context.springSubInk,
                    fontSize: 22,
                    fontWeight: FontWeight.w900)),
          ),
          _OdoDigit(value: m ~/ 10, direction: _odoDir),
          _OdoDigit(value: m % 10, direction: _odoDir),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text('m',
                style: TextStyle(
                    color: context.springSubInk,
                    fontSize: 22,
                    fontWeight: FontWeight.w900)),
          ),
        ]))),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final delta in const [-15, -5, 5, 15])
            Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _springA11y(
                label: delta > 0
                    ? 'Add $delta minutes'
                    : 'Subtract ${-delta} minutes',
                enabled: delta > 0 ? _odoMin < 720 : _odoMin > 0,
                touchTarget: true,
                onActivate: () => step(delta),
                child: GestureDetector(
                onTap: () => step(delta),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: _grad(context, delta > 0, false),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                        color: context.springSubInk
                            .withValues(alpha: 0.12),
                        width: 0.8),
                    boxShadow: delta > 0
                        ? _contactShadow(context.springDeep, 0.45)
                        : const [],
                  ),
                  child: Text(delta > 0 ? '+$delta' : '$delta',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: delta > 0
                              ? Colors.white
                              : context.springInk,
                          fontWeight: FontWeight.w900)),
                ),
              )),
            )),
        ]),
        const SizedBox(height: 10),
        _foot(context, 'Starts 10:30 AM · ends ${_fmtMin(630 + _odoMin.toDouble())}'),
      ]),
    );
  }
}

/// One flip-clock digit: the old top half folds down over the new
/// digit, landing as the new bottom half.
class _FlipDigit extends StatefulWidget {
  const _FlipDigit({required this.digit, this.index = 0});
  final int digit;
  final int index;
  @override
  State<_FlipDigit> createState() => _FlipDigitState();
}

class _FlipDigitState extends State<_FlipDigit> {
  int _prev = 0;
  @override
  void initState() { super.initState(); _prev = widget.digit; }
  @override
  void didUpdateWidget(_FlipDigit old) {
    super.didUpdateWidget(old);
    if (old.digit != widget.digit) _prev = old.digit;
  }

  @override
  Widget build(BuildContext context) {
    Widget half(bool top, [int? value]) => ClipRect(
          child: Align(
            alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
            heightFactor: 0.5,
            child: Container(
              width: 52,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: context.springIsDark
                      ? [
                          context.springDeep.withValues(alpha: 0.85),
                          context.springDeep.withValues(alpha: 0.55),
                        ]
                      : [
                          context.springPrimary.withValues(alpha: 0.16),
                          context.springPrimary.withValues(alpha: 0.08),
                        ],
                ),
              ),
              child: Text('${value ?? widget.digit}',
                  style: TextStyle(
                      color: context.springIsDark
                          ? Colors.white
                          : context.springDeep,
                      fontSize: 42,
                      fontWeight: FontWeight.w900)),
            ),
          ),
        );
    return Container(
      width: 52,
      height: 72,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.30),
            width: 0.8),
        boxShadow: _contactShadow(context.springDeep, 0.45),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(children: [
          // Static: new top revealed, old bottom waits for the flap.
          Column(children: [
            half(true),
            half(false, _prev != widget.digit ? _prev : null),
          ]),
          if (_prev != widget.digit)
            TweenAnimationBuilder<double>(
              key: ValueKey('flip-$_prev-${widget.digit}'),
              tween: Tween(begin: 0, end: 1),
              // One continuous flap fall, staggered left to right
              // like a real split-flap board.
              duration: _motionDuration(context,
                  Duration(milliseconds: 720 + widget.index * 60)),
              curve: Curves.linear,
              onEnd: () { if (mounted) setState(() => _prev = widget.digit); },
              builder: (context, t, _) {
                // Phase 1: old top folds down to edge-on.
                // Phase 2: new bottom lands from edge-on to flat.
                // Gravity easing per phase + shading that deepens
                // edge-on, so the flap reads as a physical card.
                final delay = widget.index * 60 / (720 + widget.index * 60);
                final tt = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
                // Gravity: the flap accelerates as it falls and
                // decelerates into its landing, velocity matched
                // at edge-on so there is no jump or bounce.
                final e = tt < 0.5
                    ? 2 * tt * tt
                    : 1 - math.pow(-2 * tt + 2, 2) / 2;
                final shade = math.sin(e * math.pi);
                Widget flap(Widget child) => Stack(children: [
                      child,
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Container(
                            color: Colors.black
                                .withValues(alpha: 0.34 * shade),
                          ),
                        ),
                      ),
                    ]);
                if (e < 0.5) {
                  final p = e * 2;
                  return Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateX(-p * math.pi / 2),
                    child: flap(half(true, _prev)),
                  );
                }
                final p = (e - 0.5) * 2;
                // Landing bounce: the flap slaps flat, kicks back
                // a degree and settles, like a real split-flap.
                final bounce = p > 0.82
                    ? math.sin((p - 0.82) / 0.18 * math.pi) * 0.05
                    : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(top: 36),
                  child: Transform(
                    alignment: Alignment.topCenter,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateX((1 - p) * math.pi / 2 + bounce),
                    child: flap(half(false)),
                  ),
                );
              },
            ),
          Positioned(
            left: 0,
            right: 0,
            top: 35,
            child: Container(
                height: 2,
                color: Colors.black.withValues(alpha: 0.25)),
          ),
        ]),
      ),
    );
  }
}

/// One odometer column: a strip of 0-9 rolling to the value.
class _OdoDigit extends StatefulWidget {
  const _OdoDigit({required this.value, this.direction = 1});
  final int value;
  final int direction;
  @override
  State<_OdoDigit> createState() => _OdoDigitState();
}

class _OdoDigitState extends State<_OdoDigit> {
  late double _pos = widget.value.toDouble();
  @override
  void didUpdateWidget(_OdoDigit old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      // Cumulative position in the step direction: 9 -> 0 rolls
      // forward one notch, never backwards through every digit.
      var delta = (widget.value - _pos.round()) % 10;
      if (widget.direction > 0) {
        if (delta < 0) delta += 10;
      } else {
        if (delta > 0) delta -= 10;
      }
      _pos += delta;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 62,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: context.springSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.28),
            width: 0.8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: _pos),
          duration: _motionDuration(context, const Duration(milliseconds: 600)),
          // The column overshoots its notch and rocks back into
          // the detent, like a mechanical counter.
          curve: _springSettle,
          builder: (context, v, _) => Stack(children: [
            for (var k = -2; k <= 2; k++)
              Positioned(
                left: 0,
                right: 0,
                top: (v.round() + k - v) * 62,
                height: 62,
                child: Center(
                  // Digits curve away: smaller and dimmer toward
                  // the top and bottom of the drum.
                  child: Transform.scale(
                    scale: 1 -
                        0.16 *
                            ((v.round() + k - v).abs())
                                .clamp(0.0, 1.0),
                    child: Text('${(v.round() + k) % 10}',
                        style: TextStyle(
                            color: (context.springIsDark
                                    ? Colors.white
                                    : context.springDeep)
                                .withValues(
                                    alpha: 1 -
                                        0.55 *
                                            ((v.round() + k - v)
                                                    .abs())
                                                .clamp(0.0, 1.0)),
                            fontSize: 36,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            // Cylinder shading over the window: dark at both
            // edges, clear where the digit reads.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.28),
                        Colors.black.withValues(alpha: 0),
                        Colors.black.withValues(alpha: 0),
                        Colors.black.withValues(alpha: 0.28),
                      ],
                      stops: const [0, 0.32, 0.68, 1],
                    ),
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

/// Ruler ticks rolling under a fixed needle, liquid fill sloshing
/// below with a sine surface.
class _RulerPainter extends CustomPainter {
  const _RulerPainter({
    required this.minutes,
    required this.slosh,
    required this.primary,
    required this.deep,
    required this.accent,
    required this.ink,
    required this.dark,
  });
  final double minutes;
  final double slosh;
  final Color primary;
  final Color deep;
  final Color accent;
  final Color ink;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    const pxPerMin = 2.2;
    // Liquid fill with sloshing surface.
    final level = size.height * 0.58;
    final wave = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x += 8) {
      final y = level +
          math.sin(x / size.width * math.pi * 2.4 + slosh * 3) *
              (3 + slosh.abs() * 9) +
          (x / size.width - 0.5) * slosh * 26;
      wave.lineTo(x, y);
    }
    wave
      ..lineTo(size.width, size.height)
      ..close();
    canvas.save();
    canvas.clipRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    canvas.drawPath(
      wave,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, level),
          Offset(0, size.height),
          [
            primary.withValues(alpha: 0.55),
            deep.withValues(alpha: 0.85),
          ],
        ),
    );
    // Ticks: every 15 min small, every hour tall with a label.
    final startMin = minutes - cx / pxPerMin;
    final firstTick = (startMin / 15).floor() * 15;
    for (var m = firstTick; m < minutes + cx / pxPerMin + 15; m += 15) {
      if (m < 360 || m > 1320) continue;
      final x = cx + (m - minutes) * pxPerMin;
      final hourTick = m % 60 == 0;
      canvas.drawLine(
        Offset(x, 18),
        Offset(x, hourTick ? 52 : 38),
        Paint()
          ..color = (hourTick ? primary : ink)
              .withValues(alpha: hourTick ? 0.95 : 0.55)
          ..strokeWidth = hourTick ? 2.4 : 1.4
          ..strokeCap = StrokeCap.round,
      );
      if (hourTick) {
        final h24 = m ~/ 60;
        final h = h24 % 12 == 0 ? 12 : h24 % 12;
        final painter = TextPainter(
          text: TextSpan(
            text: '$h',
            style: TextStyle(
                color: ink, fontSize: 12, fontWeight: FontWeight.w900),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        painter.paint(canvas, Offset(x - painter.width / 2, 56));
      }
    }
    // Bright crest riding the liquid surface.
    final crest = Path();
    for (var x = 0.0; x <= size.width; x += 8) {
      final y = level +
          math.sin(x / size.width * math.pi * 2.4 + slosh * 3) *
              (3 + slosh.abs() * 9) +
          (x / size.width - 0.5) * slosh * 26;
      if (x == 0) {
        crest.moveTo(x, y);
      } else {
        crest.lineTo(x, y);
      }
    }
    canvas.drawPath(
      crest,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();
    // Fixed needle, with its contact shadow on the liquid.
    canvas.drawLine(
      Offset(cx + 2, 12),
      Offset(cx + 2, 70),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawLine(
      Offset(cx, 8),
      Offset(cx, 66),
      Paint()
        ..color = accent
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(cx, 8), 5, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_RulerPainter old) =>
      old.minutes != minutes || old.slosh != slosh || old.dark != dark || old.primary != primary || old.deep != deep || old.accent != accent || old.ink != ink;
}

/// Realistic sky: gradient dawn/day/dusk/night, sun with glow and
/// rays, crescent moon, twinkling stars, drifting clouds, dotted
/// arc path and layered hills on the horizon.
class _SkyPainter extends CustomPainter {
  const _SkyPainter({
    required this.hour,
    required this.primary,
    required this.deep,
    required this.accent,
    this.lite = false,
  });
  final double hour;
  final Color primary;
  final Color deep;
  final Color accent;

  /// Lite quality paints a third of the stars.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    final hour = ((this.hour % 24) + 24) % 24;
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(20)));
    // Sky colour stops keyed by hour, lerped continuously.
    const stops = <(double, Color, Color)>[
      (0, Color(0xFF060B1E), Color(0xFF12264A)),
      (5, Color(0xFF0B1633), Color(0xFF2A3E6E)),
      (7, Color(0xFF3A5F9E), Color(0xFFF2A65A)),
      (10, Color(0xFF2E7FD9), Color(0xFFBFE3FF)),
      (15, Color(0xFF2B74C9), Color(0xFFA8D8F8)),
      (18, Color(0xFF3D4E8F), Color(0xFFF28C5A)),
      (20, Color(0xFF141E42), Color(0xFF4A3A6E)),
      (24, Color(0xFF060B1E), Color(0xFF12264A)),
    ];
    var top = stops.first.$2;
    var bottom = stops.first.$3;
    for (var i = 0; i < stops.length - 1; i++) {
      final a = stops[i];
      final b = stops[i + 1];
      if (hour >= a.$1 && hour <= b.$1) {
        final t = (hour - a.$1) / (b.$1 - a.$1);
        top = Color.lerp(a.$2, b.$2, t)!;
        bottom = Color.lerp(a.$3, b.$3, t)!;
        break;
      }
    }
    // Palette tint keeps it in family without losing realism.
    top = Color.lerp(top, deep, 0.18)!;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
            rect.topCenter, rect.bottomCenter, [top, bottom]),
    );
    final dayness =
        (math.sin((hour - 6) / 12 * math.pi)).clamp(0.0, 1.0);
    final night = 1 - dayness;
    // Stars fade in at night, twinkle by index.
    for (var i = 0; i < (lite ? 14 : 42); i++) {
      final x = (i * 67 % 340) / 340 * size.width;
      final y = 8 + (i * 43 % 96).toDouble();
      final tw = 0.55 + 0.45 * math.sin(i * 2.7 + hour * 3);
      canvas.drawCircle(
        Offset(x, y),
        i % 5 == 0 ? 1.7 : 1.0,
        Paint()
          ..color = Colors.white
              .withValues(alpha: (night * tw).clamp(0.0, 1.0)),
      );
    }
    final isDay = hour >= 6 && hour < 18;
    final arcT = isDay ? (hour - 6) / 12 : ((hour + 6) % 24) / 12;
    // Dotted arc path.
    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35);
    for (var i = 0; i <= 24; i++) {
      final t = i / 24;
      final x = 26 + t * (size.width - 52);
      final y = size.height - 34 - math.sin(t * math.pi) * 92;
      canvas.drawCircle(Offset(x, y), 1.4, dotPaint);
    }
    final cx = 26 + arcT * (size.width - 52);
    final cy = size.height - 34 - math.sin(arcT * math.pi) * 92;
    final centre = Offset(cx, cy);
    if (isDay) {
      // Sun: glow, rays, warm disc.
      canvas.drawCircle(
        centre,
        34,
        Paint()
          ..color = accent.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      );
      final ray = Paint()
        ..color = accent.withValues(alpha: 0.85)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final a = i / 8 * math.pi * 2 + hour * 0.15;
        canvas.drawLine(
          centre + Offset(math.cos(a) * 24, math.sin(a) * 24),
          centre + Offset(math.cos(a) * 31, math.sin(a) * 31),
          ray,
        );
      }
      canvas.drawCircle(
        centre,
        19,
        Paint()
          ..shader = ui.Gradient.radial(
            centre + const Offset(-6, -6),
            30,
            [Colors.white, accent, primary],
          ),
      );
    } else {
      // Crescent moon with halo.
      canvas.drawCircle(
        centre,
        30,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
      canvas.drawCircle(centre, 17, Paint()..color = Colors.white);
      canvas.drawCircle(
        centre + const Offset(8, -4),
        15,
        Paint()..color = top,
      );
    }
    // Drifting clouds (soft ellipses), brighter by day.
    final cloud = Paint()
      ..color = Colors.white
          .withValues(alpha: 0.16 + 0.42 * dayness)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    for (var i = 0; i < 3; i++) {
      final drift = ((hour * 14 + i * 130) % (size.width + 120)) - 60;
      final y = 30.0 + i * 26;
      canvas.drawOval(
          Rect.fromCenter(center: Offset(drift, y), width: 86, height: 22),
          cloud);
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(drift + 24, y - 8), width: 54, height: 20),
          cloud);
    }
    // Light pooled on the horizon under the sun or moon.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height - 26),
        width: 150,
        height: 30,
      ),
      Paint()
        ..color = (isDay ? accent : Colors.white)
            .withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    // Layered hills.
    for (final (lift, alpha) in [(16.0, 0.35), (6.0, 0.60)]) {
      final hill = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 8) {
        final y = size.height -
            lift -
            12 -
            math.sin(x / size.width * math.pi * 2 + lift) * 9;
        hill.lineTo(x, y);
      }
      hill
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        hill,
        Paint()..color = deep.withValues(alpha: alpha),
      );
    }
    // Horizon labels.
    const labels = ['6 AM', '12 PM', '6 PM', '12 AM'];
    for (var i = 0; i < labels.length; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = 14 + i * (size.width - 28) / 3;
      tp.paint(canvas, Offset(x - tp.width / 2, size.height - 20));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.hour != hour || old.primary != primary || old.deep != deep || old.accent != accent || old.lite != lite;
}

/// Punched perforation holes along the binding stub of a tear-off
/// sheet: a row of holes joined by a faint dashed tear line.
class _PerforationPainter extends CustomPainter {
  const _PerforationPainter({required this.color, this.tear = 0});
  final Color color;

  /// 0..1 rip progress: behind the tear front, snapped fibres
  /// stand up from the stub edge.
  final double tear;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = Paint()..color = color;
    final dash = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    const step = 18.0;
    for (var x = 14.0; x < size.width - 6; x += step) {
      canvas.drawCircle(Offset(x, size.height / 2), 2.8, hole);
      canvas.drawLine(
        Offset(x + 5, size.height / 2),
        Offset(math.min(x + step - 5, size.width - 10),
            size.height / 2),
        dash,
      );
    }
    // Snapped fibres along the torn edge, only where the rip has
    // already passed.
    if (tear > 0) {
      final fibre = Paint()
        ..color = color.withValues(alpha: 0.85)
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round;
      final front = tear * 1.18 * size.width;
      for (var x = 6.0; x < front && x < size.width - 4; x += 7) {
        final len = 3 + (x % 5);
        canvas.drawLine(
          Offset(x, size.height - 2),
          Offset(x + math.sin(x * 1.7) * 2.5, size.height - 2 - len),
          fibre,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PerforationPainter old) =>
      old.color != color || old.tear != tear;
}

/// Faint deterministic paper fibres and a soft top shade, so a
/// sheet reads as paper instead of a flat card.
class _PaperPainter extends CustomPainter {
  const _PaperPainter({this.lite = false});

  /// Lite quality paints a third of the paper fibres.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndCorners(
      rect,
      topLeft: const Radius.circular(6),
      topRight: const Radius.circular(6),
      bottomLeft: const Radius.circular(20),
      bottomRight: const Radius.circular(20),
    ));
    // Light falls from the top of the pad.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          Offset(rect.center.dx, rect.top + 90),
          [
            Colors.white.withValues(alpha: 0.35),
            Colors.white.withValues(alpha: 0),
          ],
        ),
    );
    final fibre = Paint()
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < (lite ? 30 : 90); i++) {
      final x = (math.sin(i * 127.1) * 0.5 + 0.5) * size.width;
      final y = (math.cos(i * 311.7) * 0.5 + 0.5) * size.height;
      final len = 5 + (i % 5) * 2.2;
      final a = math.sin(i * 74.7) * 0.9;
      fibre.color = (i.isEven
              ? const Color(0xFF8A7A55)
              : Colors.white)
          .withValues(alpha: 0.10);
      canvas.drawLine(
        Offset(x, y),
        Offset(x + math.cos(a) * len, y + math.sin(a) * len),
        fibre,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PaperPainter old) => old.lite != lite;
}

/// Jagged ripped top edge of the tearing sheet. The rip runs left
/// to right with [t]: ahead of the tear front the edge is still
/// straight, behind it the paper fibres stand up in teeth.
class _RippedEdgeClipper extends CustomClipper<Path> {
  const _RippedEdgeClipper(this.t);
  final double t;

  @override
  Path getClip(Size size) {
    final depth = 3 + t * 8;
    final front = t * 1.18;
    const teeth = 30;
    final path = Path()..moveTo(0, 0);
    for (var i = 0; i <= teeth; i++) {
      final xNorm = i / teeth;
      final x = size.width * xNorm;
      double y = 0;
      if (xNorm < front) {
        final jag = (i % 2 == 0 ? 0.25 : 1.0) * depth +
            math.sin(i * 2.39) * depth * 0.30;
        y = jag.clamp(0.0, depth * 1.35);
      }
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(_RippedEdgeClipper old) => old.t != t;
}

/// The binding stub that stays on the pad: its lower edge turns
/// jagged behind the same left-to-right tear front.
class _StubClipper extends CustomClipper<Path> {
  const _StubClipper(this.t);
  final double t;

  @override
  Path getClip(Size size) {
    final depth = 2 + t * 7;
    final front = t * 1.18;
    const teeth = 30;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0);
    for (var i = teeth; i >= 0; i--) {
      final xNorm = i / teeth;
      final x = size.width * xNorm;
      var y = size.height;
      if (xNorm < front) {
        final jag = (i % 2 == 0 ? 0.2 : 0.9) * depth +
            math.cos(i * 2.11) * depth * 0.28;
        y = size.height - jag.clamp(0.0, depth * 1.25);
      }
      path.lineTo(x, y);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(_StubClipper old) => old.t != t;
}

/// A living sundial scene: dawn-to-dusk sky with stars and
/// drifting clouds, hills on the horizon, a stone dial with a
/// brass rim and engraved hours, and the gnomon's shadow pointing
/// at the hour it reads — west at dawn, north at noon, east at
/// dusk, long and soft at the ends, short and sharp at midday.
class _SundialPainter extends CustomPainter {
  const _SundialPainter({
    required this.hour,
    required this.ambient,
    required this.primary,
    required this.deep,
    required this.accent,
    required this.dark,
    this.lite = false,
  });
  final double hour;

  /// 0..1 looping ambient phase: clouds drift, rays turn, stars
  /// twinkle. Zero when reduced motion is on.
  final double ambient;
  final Color primary;
  final Color deep;
  final Color accent;
  final bool dark;

  /// Lite quality paints fewer stars and stone speckles.
  final bool lite;

  Color _sky(List<Color> dawn, List<Color> day, List<Color> dusk,
      double t, int stop) {
    if (t < 0.5) {
      return Color.lerp(dawn[stop], day[stop], t * 2)!;
    }
    return Color.lerp(day[stop], dusk[stop], (t - 0.5) * 2)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final t = ((hour - 6) / 12).clamp(0.0, 1.0);
    final sunAngle = math.pi + t * math.pi;
    final warmth = 1 - math.sin(t * math.pi);
    final arcCentre = Offset(size.width / 2, 146);
    final arcW = size.width - 72;
    const arcH = 196.0;
    canvas.save();
    canvas.clipRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(22)));

    // Sky: dawn violet-orange, midday blue, dusk ember.
    const dawn = [
      Color(0xFF2B3A67),
      Color(0xFF7A5C8E),
      Color(0xFFF2A65A),
    ];
    final day = dark
        ? const [
            Color(0xFF1D5FA8),
            Color(0xFF4E97D8),
            Color(0xFFBFE3FF),
          ]
        : const [
            Color(0xFF2E7FD9),
            Color(0xFF6FB6F2),
            Color(0xFFDFF3FF),
          ];
    const dusk = [
      Color(0xFF232B52),
      Color(0xFF8E5570),
      Color(0xFFF08A4B),
    ];
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          [
            _sky(dawn, day, dusk, t, 0),
            _sky(dawn, day, dusk, t, 1),
            _sky(dawn, day, dusk, t, 2),
          ],
          const [0, 0.55, 1],
        ),
    );

    // Stars fade in at the ends of the day and twinkle gently.
    if (warmth > 0.25) {
      for (var i = 0; i < (lite ? 14 : 42); i++) {
        final x = (math.sin(i * 127.1) * 0.5 + 0.5) * size.width;
        final y = (math.cos(i * 269.5) * 0.5 + 0.5) * size.height * 0.55;
        final twinkle =
            0.55 + 0.45 * math.sin(ambient * math.pi * 2 + i * 1.7);
        canvas.drawCircle(
          Offset(x, y),
          i % 7 == 0 ? 1.7 : 1.1,
          Paint()
            ..color = Colors.white
                .withValues(alpha: (warmth - 0.25) * twinkle),
        );
      }
    }

    // Drifting clouds: soft overlapping ellipses, warmer and
    // dimmer at dawn and dusk.
    final cloudColor = Color.lerp(
        Colors.white, const Color(0xFFFFD9B0), warmth)!;
    for (var i = 0; i < 3; i++) {
      final drift =
          ((ambient * (0.55 + i * 0.22) + i * 0.37) % 1.35) - 0.18;
      final cx = drift * size.width;
      final cy = 34.0 + i * 30;
      final scale = 0.75 + i * 0.22;
      final paint = Paint()
        ..color = cloudColor
            .withValues(alpha: 0.16 + (1 - warmth) * 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      for (final blob in const [
        Offset(0, 0),
        Offset(26, 4),
        Offset(-26, 5),
        Offset(8, -8),
      ]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx + blob.dx * scale, cy + blob.dy),
            width: 62 * scale,
            height: 20 * scale,
          ),
          paint,
        );
      }
    }

    // Cloud shadows drifting over the ground, offset away from
    // the sun: secondary motion that sells the height of the sky.
    for (var i = 0; i < 3; i++) {
      final drift =
          ((ambient * (0.55 + i * 0.22) + i * 0.37) % 1.35) - 0.18;
      final scale = 0.75 + i * 0.22;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
              drift * size.width - math.cos(sunAngle) * 26,
              size.height - 30 + i * 9),
          width: 96 * scale,
          height: 16 * scale,
        ),
        Paint()
          ..color = Colors.black
              .withValues(alpha: 0.10 + (1 - warmth) * 0.08)
          ..maskFilter =
              const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }

    // Dotted sun path.
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.5);
    for (var i = 0; i <= 36; i++) {
      final a = math.pi + i / 36 * math.pi;
      canvas.drawCircle(
        arcCentre +
            Offset(math.cos(a) * arcW / 2,
                math.sin(a) * arcH / 2),
        1.5,
        dot,
      );
    }

    // The sun: layered glow, slowly turning rays, warm core. It
    // is drawn before the dial so dawn and dusk dip behind it.
    final sun = arcCentre +
        Offset(math.cos(sunAngle) * arcW / 2,
            math.sin(sunAngle) * arcH / 2);
    canvas.drawCircle(
      sun,
      44,
      Paint()
        ..color = accent.withValues(alpha: 0.38 + warmth * 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
    );
    final rayPaint = Paint()
      ..color = accent.withValues(alpha: 0.85)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final rayTurn = ambient * math.pi * 2;
    for (var i = 0; i < 8; i++) {
      final a = i / 8 * math.pi * 2 + rayTurn;
      final len = 30 + 3 * math.sin(ambient * math.pi * 4 + i);
      canvas.drawLine(
        sun + Offset(math.cos(a) * 23, math.sin(a) * 23),
        sun + Offset(math.cos(a) * len, math.sin(a) * len),
        rayPaint,
      );
    }
    canvas.drawCircle(
      sun,
      17,
      Paint()
        ..shader = ui.Gradient.radial(
          sun + const Offset(-5, -6),
          30,
          [Colors.white, accent, primary],
          const [0, 0.55, 1],
        ),
    );
    canvas.drawCircle(
      sun,
      17,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.65),
    );
    // Breathing corona ring outside the rays.
    canvas.drawCircle(
      sun,
      36 + 3 * math.sin(ambient * math.pi * 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = accent.withValues(alpha: 0.30 + warmth * 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    // Horizon hills, two depths, behind the dial.
    for (var layer = 0; layer < 2; layer++) {
      final baseY = size.height - 58 + layer * 26;
      final hill = Path()..moveTo(0, baseY);
      for (var x = 0.0; x <= size.width; x += 8) {
        final y = baseY -
            14 -
            math.sin(x / size.width * math.pi * (1.6 + layer) +
                    layer * 2.1) *
                12;
        hill.lineTo(x, y);
      }
      hill
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        hill,
        Paint()
          ..color = deep.withValues(
              alpha: layer == 0 ? 0.30 : 0.48),
      );
    }

    // Stone dial in perspective with a brass rim.
    final dialRect = Rect.fromCenter(
      center: Offset(size.width / 2, 186),
      width: size.width - 56,
      height: 104,
    );
    canvas.drawOval(
      dialRect.translate(0, 9),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.38)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    // Plinth side: the stone has thickness, lit on the sun side.
    canvas.drawOval(
      dialRect.translate(0, 7),
      Paint()
        ..shader = ui.Gradient.linear(
          dialRect.centerLeft,
          dialRect.centerRight,
          dark
              ? [const Color(0xFF16263C), const Color(0xFF2A3F5C)]
              : [const Color(0xFFB3A17E), const Color(0xFFD9C9A4)],
        ),
    );
    canvas.drawOval(
      dialRect,
      Paint()
        ..shader = ui.Gradient.linear(
          dialRect.topCenter,
          dialRect.bottomCenter,
          dark
              ? [const Color(0xFF41546F), const Color(0xFF22334D)]
              : [const Color(0xFFF2E9D6), const Color(0xFFD8C9A8)],
        ),
    );
    // Sunlight pool sliding across the stone with the sun.
    canvas.save();
    canvas.clipPath(Path()..addOval(dialRect));
    canvas.drawOval(
      Rect.fromCenter(
        center: dialRect.center +
            Offset(math.cos(sunAngle) * dialRect.width * 0.22, -8),
        width: dialRect.width * 0.85,
        height: dialRect.height * 0.9,
      ),
      Paint()
        ..color = accent.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
    // Stone speckle.
    for (var i = 0; i < (lite ? 16 : 46); i++) {
      final a = i * 2.399;
      final r = 0.25 + (i % 9) / 12;
      final p = dialRect.center +
          Offset(math.cos(a) * dialRect.width / 2 * r,
              math.sin(a) * dialRect.height / 2 * r);
      canvas.drawCircle(
        p,
        1.1,
        Paint()
          ..color = (dark ? Colors.white : const Color(0xFF8A7A55))
              .withValues(alpha: 0.14),
      );
    }
    canvas.restore();
    canvas.drawOval(
      dialRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..shader = ui.Gradient.linear(
          dialRect.topLeft,
          dialRect.bottomRight,
          [accent, primary, deep],
        ),
    );
    canvas.drawOval(
      dialRect.deflate(13),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = (dark ? Colors.white : deep)
            .withValues(alpha: 0.30),
    );

    // Engraved hours along the shadow's path: 6 west, 12 north,
    // 6 east. Quarter ticks between, nearest hour lit.
    final labelInk = dark ? Colors.white : const Color(0xFF33415C);
    Offset onDial(double angle, double insetX, double insetY) =>
        dialRect.center +
        Offset(
          math.cos(angle) * (dialRect.width / 2 - insetX),
          math.sin(angle) * (dialRect.height / 2 - insetY),
        );
    for (var q = 0; q <= 48; q++) {
      final a = math.pi + q / 48 * math.pi;
      final isHour = q % 4 == 0;
      canvas.drawLine(
        onDial(a, isHour ? 15 : 10, isHour ? 11 : 7),
        onDial(a, 5, 4),
        Paint()
          ..color = labelInk.withValues(alpha: isHour ? 0.8 : 0.35)
          ..strokeWidth = isHour ? 2.2 : 1.1
          ..strokeCap = StrokeCap.round,
      );
    }
    for (var h = 6; h <= 18; h++) {
      final a = math.pi + (h - 6) / 12 * math.pi;
      final major = h % 3 == 0;
      // Continuous emphasis: the label the shadow approaches
      // grows and lights smoothly, the one it leaves relaxes.
      // No jump when the nearest hour changes.
      final close =
          (1 - (hour - h).abs()).clamp(0.0, 1.0);
      final glow = close * close;
      final label = h == 12
          ? '12'
          : h < 12
              ? '$h'
              : '${h - 12}';
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: Color.lerp(labelInk, primary, glow)!,
            fontSize: (major ? 14 : 11) + 3.5 * glow,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pos = onDial(a, 32, 24);
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
      if (glow > 0.04) {
        canvas.drawCircle(
          onDial(a, 20, 15),
          1.5 + 2 * glow,
          Paint()..color = accent.withValues(alpha: glow),
        );
      }
    }

    // The shadow points AT the hour it reads. Long and soft at
    // dawn and dusk, short and sharp at noon, tip ringed.
    final shadowAngle = sunAngle;
    final rx = dialRect.width / 2 - 18;
    final ry = dialRect.height / 2 - 12;
    final maxLen = 1 /
        math.sqrt(math.pow(math.cos(shadowAngle) / rx, 2) +
            math.pow(math.sin(shadowAngle) / ry, 2));
    final shadowLen = maxLen * (0.40 + 0.60 * warmth);
    final shadowEnd = dialRect.center +
        Offset(math.cos(shadowAngle) * shadowLen,
            math.sin(shadowAngle) * shadowLen);
    final perp =
        Offset(-math.sin(shadowAngle), math.cos(shadowAngle));
    final wedge = Path()
      ..moveTo(dialRect.center.dx + perp.dx * 8,
          dialRect.center.dy + perp.dy * 4)
      ..lineTo(shadowEnd.dx, shadowEnd.dy)
      ..lineTo(dialRect.center.dx - perp.dx * 8,
          dialRect.center.dy - perp.dy * 4)
      ..close();
    canvas.drawPath(
      wedge,
      Paint()
        ..color = deep.withValues(alpha: 0.40)
        ..maskFilter =
            MaskFilter.blur(BlurStyle.normal, 2 + warmth * 3.5),
    );
    canvas.drawLine(
      dialRect.center,
      shadowEnd,
      Paint()
        ..color = deep.withValues(alpha: 0.72)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      shadowEnd,
      4.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = accent,
    );
    // A slow pulse ring at the shadow tip, so the eye lands on
    // the exact point that reads the time.
    final pulse = (ambient * 2) % 1.0;
    canvas.drawCircle(
      shadowEnd,
      5 + pulse * 9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = accent.withValues(alpha: 0.45 * (1 - pulse)),
    );

    // Brass gnomon: a fin standing on a small base plate, lit
    // edge toward the sun.
    final c = dialRect.center;
    canvas.drawOval(
      Rect.fromCenter(
          center: c + const Offset(0, 5), width: 64, height: 16),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    // Tight contact occlusion where the fin meets the stone.
    canvas.drawOval(
      Rect.fromCenter(
          center: c + const Offset(-6, 5), width: 46, height: 8),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    final brass = Color.lerp(accent, primary, 0.35)!;
    final gnomon = Path()
      ..moveTo(c.dx - 30, c.dy + 5)
      ..lineTo(c.dx + 3, c.dy - 48)
      ..lineTo(c.dx + 12, c.dy + 5)
      ..close();
    canvas.drawPath(
      gnomon,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(c.dx - 30, c.dy - 48),
          Offset(c.dx + 14, c.dy + 6),
          [brass, deep],
        ),
    );
    canvas.drawLine(
      Offset(c.dx - 30, c.dy + 5),
      Offset(c.dx + 3, c.dy - 48),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      gnomon,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = Colors.white.withValues(alpha: 0.45),
    );
    canvas.drawCircle(c, 4, Paint()..color = brass);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SundialPainter old) =>
      old.hour != hour ||
      old.ambient != ambient ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent ||
      old.dark != dark ||
      old.lite != lite;
}

/// Metal spiral rings along a wall calendar's top binding: each
/// ring is an open loop through a punched hole, lit from above.
class _SpiralRingsPainter extends CustomPainter {
  const _SpiralRingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const count = 9;
    final step = size.width / count;
    for (var i = 0; i < count; i++) {
      final cx = step * (i + 0.5);
      // Punched hole shadow on the page.
      canvas.drawCircle(
        Offset(cx, 34),
        4.2,
        Paint()..color = Colors.black.withValues(alpha: 0.30),
      );
      canvas.drawCircle(
        Offset(cx, 34),
        2.6,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
      // The ring: a tall loop rising above the page edge.
      final rect = Rect.fromCenter(
          center: Offset(cx, 19), width: 15, height: 34);
      canvas.drawArc(
        rect,
        math.pi * 0.08,
        math.pi * 1.84,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round
          ..shader = ui.Gradient.linear(
            rect.topLeft,
            rect.bottomRight,
            const [
              Color(0xFFF4F7FC),
              Color(0xFF8FA3BC),
              Color(0xFFE8EEF6),
              Color(0xFF647A96),
            ],
            const [0, 0.38, 0.68, 1],
          ),
      );
      // Bright catch-light on the top of the loop.
      canvas.drawArc(
        rect.deflate(1.2),
        math.pi * 1.18,
        math.pi * 0.42,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(_SpiralRingsPainter old) => false;
}

/// Orbit backdrop: two dashed elliptical rings, a soft planet
/// glow and twinkling stars.
class _OrbitPainter extends CustomPainter {
  const _OrbitPainter({
    required this.ambient,
    required this.pos,
    required this.primary,
    required this.dark,
    this.lite = false,
  });
  final double ambient;

  /// Ring position, so the trail can glow behind the front day.
  final double pos;
  final Color primary;
  final bool dark;

  /// Lite quality paints a third of the stars.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, 151);
    canvas.drawCircle(
      centre,
      78,
      Paint()
        ..shader = ui.Gradient.radial(centre, 78, [
          primary.withValues(alpha: dark ? 0.34 : 0.22),
          primary.withValues(alpha: 0),
        ]),
    );
    for (final inset in [0.0, 17.0]) {
      final rect = Rect.fromCenter(
        center: centre,
        width: size.width - 72 - inset * 2,
        height: 208 - inset * 1.15,
      );
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = inset == 0 ? 1.5 : 1
        ..color = primary.withValues(
            alpha: inset == 0 ? 0.55 : 0.28);
      // Dashed ellipse: short arc segments around the ring,
      // slowly counter-rotating between the two rings.
      final spin = ambient * math.pi * 2 *
          (inset == 0 ? 0.03 : -0.045);
      for (var a = 0.0; a < math.pi * 2; a += 0.16) {
        canvas.drawArc(rect, a + spin, 0.085, false, paint);
      }
    }
    // Glowing trail swept behind the front day, and its contact
    // glow pooled on the ring at the bottom of the orbit.
    final trailRect = Rect.fromCenter(
      center: centre,
      width: size.width - 72,
      height: 208,
    );
    canvas.drawArc(
      trailRect,
      math.pi / 2 - 0.55,
      0.55,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = primary.withValues(alpha: 0.65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centre.dx, centre.dy + 104),
        width: 74,
        height: 18,
      ),
      Paint()
        ..color = primary.withValues(alpha: dark ? 0.30 : 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    for (var i = 0; i < (lite ? 14 : 42); i++) {
      final x = (i * 73.7) % size.width;
      final y = (i * 41.3) % size.height;
      final twinkle =
          0.35 + 0.65 * (0.5 + 0.5 * math.sin(
              ambient * math.pi * 2 + i * 1.7));
      canvas.drawCircle(
        Offset(x, y),
        i % 7 == 0 ? 1.7 : 1.05,
        Paint()
          ..color = (dark ? Colors.white : primary)
              .withValues(alpha: (dark ? 0.75 : 0.4) * twinkle),
      );
    }
  }

  @override
  bool shouldRepaint(_OrbitPainter old) =>
      old.ambient != ambient ||
      old.pos != pos ||
      old.primary != primary ||
      old.dark != dark ||
      old.lite != lite;
}

/// Water clock vessel: glass tube, waving liquid surface with
/// slosh, rising bubbles, hour ticks and a floating time capsule
/// riding the surface. Level reads 6 AM at the base to 6 PM at
/// the brim.
class _WaterClockPainter extends CustomPainter {
  const _WaterClockPainter({
    required this.hour,
    required this.ambient,
    required this.slosh,
    required this.primary,
    required this.deep,
    required this.accent,
    required this.dark,
    this.lite = false,
  });
  final double hour;
  final double ambient;
  final double slosh;
  final Color primary;
  final Color deep;
  final Color accent;
  final bool dark;

  /// Lite quality paints fewer rising bubbles.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bg = RRect.fromRectAndRadius(rect, const Radius.circular(22));
    canvas.save();
    canvas.clipRRect(bg);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          dark
              ? const [Color(0xFF081A33), Color(0xFF0D2A4D)]
              : const [Color(0xFFEAF4FF), Color(0xFFD9EBFF)],
        ),
    );

    final vessel = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.24, 24, size.width * 0.44,
          size.height - 48),
      const Radius.circular(26),
    );
    final inner = vessel.deflate(5);
    final levelT = ((hour - 6) / 12).clamp(0.0, 1.0);
    final surfaceY =
        inner.bottom - 12 - levelT * (inner.height - 34);
    final waveAmp = 3.2 + slosh.abs() * 5;
    final tilt = slosh * 9;

    // Liquid body with a living wavy surface.
    final liquid = Path()
      ..moveTo(inner.left, inner.bottom);
    for (var x = inner.left; x <= inner.right; x += 6) {
      final f = (x - inner.left) / inner.width;
      final y = surfaceY +
          tilt * (f - 0.5) +
          math.sin(f * math.pi * 3 +
                  ambient * math.pi * 4) *
              waveAmp *
              (1 - (f - 0.5).abs());
      liquid.lineTo(x, y);
    }
    liquid
      ..lineTo(inner.right, inner.bottom)
      ..close();
    canvas.save();
    canvas.clipRRect(inner);
    canvas.drawPath(
      liquid,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, surfaceY),
          Offset(0, inner.bottom),
          [
            primary.withValues(alpha: 0.72),
            deep.withValues(alpha: 0.94),
          ],
        ),
    );
    // Surface highlight following the wave.
    final crest = Path();
    for (var x = inner.left; x <= inner.right; x += 6) {
      final f = (x - inner.left) / inner.width;
      final y = surfaceY +
          tilt * (f - 0.5) +
          math.sin(f * math.pi * 3 +
                  ambient * math.pi * 4) *
              waveAmp *
              (1 - (f - 0.5).abs());
      if (x == inner.left) {
        crest.moveTo(x, y);
      } else {
        crest.lineTo(x, y);
      }
    }
    canvas.drawPath(
      crest,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.75),
    );
    // Bubbles rising through the liquid.
    for (var i = 0; i < (lite ? 10 : 26); i++) {
      final seed = i * 37.31;
      final bx = inner.left +
          12 +
          (seed % (inner.width - 24));
      final rise = (ambient * (0.55 + (i % 5) * 0.11) +
              (i * 0.173)) %
          1.0;
      final by = inner.bottom -
          10 -
          rise * math.max(10.0, inner.bottom - surfaceY - 18);
      if (by < surfaceY + 7) continue;
      canvas.drawCircle(
        Offset(bx + math.sin(ambient * 12 + i) * 2.5, by),
        1.6 + (i % 4) * 0.8,
        Paint()
          ..color =
              Colors.white.withValues(alpha: 0.20 + 0.25 * rise),
      );
    }
    // Caustic light arcs dancing near the vessel floor.
    for (var i = 0; i < 4; i++) {
      final wob = math.sin(ambient * math.pi * 4 + i * 1.9) * 6;
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(
              inner.center.dx + wob, inner.bottom - 16 - i * 7),
          width: inner.width * (0.55 - i * 0.08),
          height: 12,
        ),
        0.15,
        math.pi - 0.3,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white.withValues(alpha: 0.16),
      );
    }
    // Meniscus: the surface climbs a touch at both glass walls.
    for (final wallX in [inner.left + 2, inner.right - 2]) {
      canvas.drawLine(
        Offset(wallX, surfaceY + 5),
        Offset(wallX, surfaceY - 3),
        Paint()
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.5),
      );
    }
    canvas.restore();

    // Glass vessel: rim, side reflections, base shadow.
    canvas.drawRRect(
      vessel,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: dark ? 0.5 : 0.8),
    );
    canvas.drawRRect(
      vessel.deflate(7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = primary.withValues(alpha: 0.30),
    );
    final shine = Path()
      ..moveTo(vessel.left + 17, vessel.top + 24)
      ..quadraticBezierTo(vessel.left + 10,
          vessel.center.dy, vessel.left + 18, vessel.bottom - 30);
    canvas.drawPath(
      shine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.30),
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(vessel.center.dx, vessel.bottom + 10),
          width: vessel.width * 0.9,
          height: 15),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Drip falling from the spout: stretches into a teardrop as
    // it accelerates, then splashes a ripple ring on the surface.
    final dripT = (ambient * 2.2) % 1.0;
    final dripY = 30 + dripT * dripT * math.max(8.0, surfaceY - 38);
    final dripR = 2.6 + dripT * 1.4;
    final drip = Path()
      ..moveTo(vessel.center.dx, dripY - dripR * (1.6 + dripT))
      ..quadraticBezierTo(vessel.center.dx + dripR,
          dripY - dripR * 0.4, vessel.center.dx + dripR, dripY)
      ..arcToPoint(
        Offset(vessel.center.dx - dripR, dripY),
        radius: Radius.circular(dripR),
      )
      ..quadraticBezierTo(vessel.center.dx - dripR,
          dripY - dripR * 0.4, vessel.center.dx,
          dripY - dripR * (1.6 + dripT))
      ..close();
    canvas.drawPath(
      drip,
      Paint()..color = primary.withValues(alpha: 0.78),
    );
    if (dripT > 0.86) {
      final splash = (dripT - 0.86) / 0.14;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(vessel.center.dx, surfaceY + 2),
          width: 14 + splash * 44,
          height: 4 + splash * 7,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color =
              Colors.white.withValues(alpha: 0.55 * (1 - splash)),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(vessel.center.dx, 24),
            width: 54,
            height: 11),
        const Radius.circular(99),
      ),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(vessel.center.dx - 27, 24),
          Offset(vessel.center.dx + 27, 24),
          [deep, primary, accent],
        ),
    );

    // Hour ticks + labels down the right side.
    for (var h = 6; h <= 18; h += 3) {
      final t = (h - 6) / 12;
      final y = inner.bottom - 12 - t * (inner.height - 34);
      final active = (hour - h).abs() < 1.5;
      canvas.drawLine(
        Offset(vessel.right + 12, y),
        Offset(vessel.right + (active ? 34 : 26), y),
        Paint()
          ..strokeWidth = active ? 3 : 2
          ..strokeCap = StrokeCap.round
          ..color = primary.withValues(alpha: active ? 1 : 0.45),
      );
      final label = h == 12
          ? '12 PM'
          : h < 12
              ? '$h AM'
              : '${h - 12} PM';
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: dark
                ? Colors.white.withValues(alpha: active ? 1 : 0.62)
                : deep.withValues(alpha: active ? 1 : 0.66),
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(vessel.right + 40, y - tp.height / 2));
    }

    // Floating capsule riding the surface: it bobs, tilts with
    // the slosh like a little boat, and its shadow on the liquid
    // tightens as it dips toward the surface.
    final bob = math.sin(ambient * math.pi * 4) * 2.2;
    final capsuleCentre =
        Offset(vessel.center.dx, surfaceY - 17 + bob);
    final capsule = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: capsuleCentre, width: 86, height: 30),
      const Radius.circular(99),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(vessel.center.dx, surfaceY + 3),
        width: 72 - bob * 3,
        height: 9,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.save();
    canvas.translate(capsuleCentre.dx, capsuleCentre.dy);
    canvas.rotate(slosh * 0.10 +
        math.sin(ambient * math.pi * 4 + 0.7) * 0.02);
    canvas.translate(-capsuleCentre.dx, -capsuleCentre.dy);
    canvas.drawRRect(
      capsule,
      Paint()
        ..shader = ui.Gradient.linear(
          capsule.outerRect.topLeft,
          capsule.outerRect.bottomRight,
          [primary, deep],
        ),
    );
    canvas.drawRRect(
      capsule,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    // The animated level may overshoot the brim on a spring
    // settle; the capsule label never reads past the vessel.
    final totalMins = (hour.clamp(6.0, 18.0) * 12).round() * 5;
    final h24 = totalMins ~/ 60;
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    final timeLabel =
        '$h12:${(totalMins % 60).toString().padLeft(2, '0')} '
        '${h24 >= 12 ? 'PM' : 'AM'}';
    final tp = TextPainter(
      text: TextSpan(
        text: timeLabel,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
        canvas,
        Offset(vessel.center.dx - tp.width / 2,
            surfaceY - 17 + bob - tp.height / 2));
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(_WaterClockPainter old) =>
      old.hour != hour ||
      old.ambient != ambient ||
      old.slosh != slosh ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent ||
      old.dark != dark ||
      old.lite != lite;
}
