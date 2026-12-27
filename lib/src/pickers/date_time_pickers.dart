import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/glass.dart';
import '../theme/spring_palettes.dart';

/// Date & time picker styles, each mechanically distinct and grouped
/// date first, then schedule, then time in the example gallery:
/// slide/tap range calendar, spinning 3D drums, horizontal week strip,
/// month grid, quick chips, slot grid, weekday repeat toggles and a
/// realistic analog clock dial with hour, minute and ticking second
/// hands.
enum SpringDateTimeStyle {
  rangeGlass, wheelDate, clockDial, timeWheel, weekStrip,
  monthYear, duration, quickChips, slotGrid, alarmRepeat,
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
  });
  final SpringDateTimeStyle style;
  final Color? color;
  final ValueChanged<DateTime>? onChanged;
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
  int _slot = 2;
  int _yearDir = 1;
  final Set<int> _repeat = {0, 1, 2, 3, 4};
  // Cumulative hand angles: always take the shortest sweep, so
  // 11 -> 12 glides forward instead of spinning back around.
  double _handAngle = (10 % 12) / 12 * math.pi * 2 - math.pi / 2;
  double _minuteAngle = 30 / 60 * math.pi * 2 - math.pi / 2;
  // Quartz second hand: one tick per second with a small overshoot.
  AnimationController? _seconds;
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
  void dispose() {
    _seconds?.dispose();
    super.dispose();
  }

  void _emit() => widget.onChanged?.call(DateTime(_year, _month + 1, _day, _pm ? (_hour % 12) + 12 : _hour % 12, _minute));
  void _pickDay(int d) { HapticFeedback.selectionClick(); setState(() => _day = d); _emit(); }
  String get _timeLabel => '$_hour:${_minute.toString().padLeft(2, '0')} ${_pm ? 'PM' : 'AM'}';
  String get _weekdayLabel =>
      _weekFull[DateTime(_year, _month + 1, _day).weekday - 1];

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

  /// Pulse ring around a freshly picked endpoint: expands once and
  /// settles as a thin rim, never blinking out of existence.
  Widget _pulseRing(BuildContext context, Object pulseKey, Widget child) {
    return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      TweenAnimationBuilder<double>(
        key: ValueKey(pulseKey),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 620),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => Container(
          width: 34 + 14 * t,
          height: 34 + 14 * t,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: context.springPrimary
                  .withValues(alpha: 0.55 * (1 - t) + 0.12),
              width: 2 - 1.2 * t,
            ),
          ),
        ),
      ),
      child,
    ]);
  }

  Widget _cell(BuildContext context, String text, bool selected, VoidCallback onTap, {bool inRange = false, double height = 44, bool enabled = true}) {
    return GestureDetector(
      onTap: enabled ? () { HapticFeedback.selectionClick(); onTap(); } : null,
      child: AnimatedScale(
        scale: selected ? 1.05 : 1,
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutBack,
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
              width: 0.8,
            ),
            boxShadow: selected
                ? [BoxShadow(color: context.springDeep.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 5))]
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
            child: Text(text),
          ),
        ),
      ),
    );
  }

  /// Value pill rolls (slide + scale) on change — never fades out.
  Widget _header(BuildContext context, String title, String value) => Row(children: [
        Expanded(child: Text(title, style: TextStyle(color: context.springInk, fontWeight: FontWeight.w900, fontSize: 16))),
        AnimatedSwitcher(duration: const Duration(milliseconds: 340),
            switchInCurve: Curves.easeOutBack, switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (c, a) => ScaleTransition(
                scale: Tween(begin: 0.82, end: 1.0).animate(a),
                child: SlideTransition(position: Tween(begin: const Offset(0, 0.45), end: Offset.zero).animate(a), child: c)),
            child: Container(key: ValueKey(value), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 0.8)),
                child: Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)))),
      ]);

  Widget _drum(List<String> items, int index, ValueChanged<int> onPick, {double width = 76}) =>
      _SpringDrum(items: items, index: index, onPick: onPick, width: width);

  /// Sliding AM/PM segmented control: one pill glides under the labels,
  /// sun and moon morph with the selection.
  Widget _amPm(BuildContext context) {
    return Container(
      width: 188, height: 44,
      decoration: BoxDecoration(color: context.springSurface, borderRadius: BorderRadius.circular(99),
          border: Border.all(color: context.springSubInk.withValues(alpha: 0.10), width: 0.8)),
      child: Stack(children: [
        AnimatedAlign(
          duration: const Duration(milliseconds: 420), curve: Curves.easeOutBack,
          alignment: _pm ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(width: 92, height: 40, margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 0.8))),
        ),
        Row(children: [
          for (final pm in const [false, true])
            Expanded(child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () { HapticFeedback.selectionClick(); setState(() => _pm = pm); _emit(); },
              child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                AnimatedRotation(
                  turns: _pm == pm ? 0 : 0.5,
                  duration: const Duration(milliseconds: 480),
                  curve: Curves.easeOutBack,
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
            )),
        ]),
      ]),
    );
  }

  void _rangeTap(int d) {
    HapticFeedback.selectionClick();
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
    HapticFeedback.selectionClick();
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
    HapticFeedback.selectionClick();
    setState(() {
      _rangeStart = lo;
      _rangeEnd = hi;
      _day = d;
    });
    _emit();
  }

  void _dialPick(Offset local) {
    const c = Offset(110, 110);
    final v = local - c;
    if (v.distance < 18) return; // dead zone around the hub
    var a = math.atan2(v.dy, v.dx) + math.pi / 2;
    if (a < 0) a += math.pi * 2;
    final h = (a / (math.pi * 2) * 12).round() % 12;
    final next = h == 0 ? 12 : h;
    if (next != _hour) HapticFeedback.selectionClick();
    final target = (next % 12) / 12 * math.pi * 2 - math.pi / 2;
    var delta = (target - _handAngle) % (math.pi * 2);
    if (delta > math.pi) delta -= math.pi * 2;
    setState(() { _hour = next; _handAngle += delta; });
    _emit();
  }

  void _pickMinute(int m) {
    HapticFeedback.selectionClick();
    final target = m / 60 * math.pi * 2 - math.pi / 2;
    var delta = (target - _minuteAngle) % (math.pi * 2);
    if (delta > math.pi) delta -= math.pi * 2;
    setState(() { _minute = m; _minuteAngle += delta; });
    _emit();
  }

  /// One clock hand: tapered, counterweight tail, soft shadow, and a
  /// spring sweep to its new angle.
  Widget _hand(BuildContext context, double angle, double length, double width, Color color, {bool tail = true}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: angle),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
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
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'December 2026', _rangePickingEnd ? 'Pick end date' : _rangeEnd == _rangeStart ? '1 day' : '${_rangeEnd - _rangeStart} nights'),
            const SizedBox(height: 14),
            Row(children: [for (final d in _week) Expanded(child: Center(child: Text(d, style: TextStyle(color: context.springSubInk, fontSize: 11, fontWeight: FontWeight.w800))))]),
            const SizedBox(height: 8),
            LayoutBuilder(builder: (context, c) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) => _rangeSlideStart(d.localPosition, c.maxWidth),
              onHorizontalDragUpdate: (d) => _rangeSlide(d.localPosition, c.maxWidth),
              onHorizontalDragEnd: (_) => _rangeAnchor = null,
              child: Column(children: [
                for (var row = 0; row < 5; row++) Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [
                  for (var col = 0; col < 7; col++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: () {
                    final d = row * 7 + col; // Dec 1 2026 is a Tuesday
                    if (d < 1 || d > 31) return const SizedBox(height: 42);
                    final sel = d == _rangeStart || d == _rangeEnd;
                    final cell = _cell(context, '$d', sel, () => _rangeTap(d),
                        inRange: d > _rangeStart && d < _rangeEnd, height: 42);
                    return _rise(d, sel ? _pulseRing(context, 'range-$d-$_rangeStart-$_rangeEnd', cell) : cell);
                  }())),
                ])),
              ]),
            )),
            AnimatedSwitcher(duration: const Duration(milliseconds: 320),
              transitionBuilder: (child, a) => SlideTransition(
                  position: Tween(begin: const Offset(0, 0.5), end: Offset.zero).animate(a), child: child),
              child: Text(_rangePickingEnd ? 'Dec $_rangeStart → tap the end date' : 'Dec $_rangeStart → Dec $_rangeEnd',
                  key: ValueKey('$_rangeStart-$_rangeEnd-$_rangePickingEnd'),
                  style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900))),
          ]));
        case SpringDateTimeStyle.wheelDate:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Pick a date', '$_day ${_months[_month]} $_year'),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _drum([for (var i = 1; i <= 31; i++) '$i'], _day - 1, (i) => _pickDay(i + 1), width: 60),
              const SizedBox(width: 8),
              _drum(_months, _month, (i) { setState(() => _month = i); _emit(); }, width: 78),
              const SizedBox(width: 8),
              _drum([for (var i = 2024; i <= 2030; i++) '$i'], _year - 2024, (i) { setState(() => _year = 2024 + i); _emit(); }, width: 78),
            ]),
            const SizedBox(height: 4),
            AnimatedSwitcher(duration: const Duration(milliseconds: 320),
              transitionBuilder: (child, a) => SlideTransition(
                  position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(a), child: child),
              child: Text('$_weekdayLabel, $_day ${_monthsFull[_month]} $_year',
                  key: ValueKey('$_day-$_month-$_year'),
                  style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900, fontSize: 13))),
          ]));
        case SpringDateTimeStyle.weekStrip:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'This week', 'Dec $_day'),
            const SizedBox(height: 14),
            SingleChildScrollView(scrollDirection: Axis.horizontal, physics: const ClampingScrollPhysics(),
              child: Row(children: [
                for (var i = 0; i < 14; i++) Padding(padding: const EdgeInsets.only(right: 8), child: _rise(i, GestureDetector(
                  onTap: () => _pickDay(i + 10),
                  // Fixed height: the selected day lifts, tilts and grows
                  // inside its slot, so the strip never reserves space.
                  child: AnimatedContainer(duration: const Duration(milliseconds: 420), curve: Curves.easeOutBack,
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
                            ? [BoxShadow(color: context.springDeep.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 7))]
                            : const []),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(_week[i % 7], style: TextStyle(color: i + 10 == _day ? Colors.white : context.springSubInk, fontSize: 11, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 300),
                        style: TextStyle(color: i + 10 == _day ? Colors.white : context.springInk,
                            fontSize: i + 10 == _day ? 23 : 20, fontWeight: FontWeight.w900),
                        child: Text('${i + 10}')),
                      const SizedBox(height: 5),
                      // Dot stretches into a bar on the selected day.
                      AnimatedContainer(duration: const Duration(milliseconds: 380), curve: Curves.easeOutBack,
                          width: i + 10 == _day ? 20 : 6, height: 5,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(99),
                              color: i + 10 == _day ? Colors.white : context.springPrimary.withValues(alpha: 0.25))),
                    ])),
                ))),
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
                  tween: Tween(begin: _month == row * 4 + col ? 1 : 0, end: 0),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, c) => Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0016)
                      ..rotateX(t * 1.15),
                    child: c,
                  ),
                  child: _cell(context, _months[row * 4 + col], _month == row * 4 + col,
                      () { setState(() => _month = row * 4 + col); _emit(); }),
                )))),
            ])),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(onPressed: () { HapticFeedback.selectionClick(); setState(() { _year--; _yearDir = -1; }); _emit(); },
                  icon: Icon(Icons.chevron_left_rounded, color: context.springPrimary)),
              AnimatedSwitcher(duration: const Duration(milliseconds: 360),
                transitionBuilder: (child, a) => SlideTransition(
                    position: Tween(begin: Offset(0.55 * _yearDir, 0), end: Offset.zero).animate(a), child: child),
                child: Text('$_year', key: ValueKey(_year),
                    style: TextStyle(color: context.springInk, fontSize: 20, fontWeight: FontWeight.w900))),
              IconButton(onPressed: () { HapticFeedback.selectionClick(); setState(() { _year++; _yearDir = 1; }); _emit(); },
                  icon: Icon(Icons.chevron_right_rounded, color: context.springPrimary)),
            ]),
          ]));
        case SpringDateTimeStyle.quickChips:
          const labels = ['Today', 'Tomorrow', 'This weekend', 'Next week'];
          const days = [16, 17, 20, 23];
          const icons = [Icons.today_rounded, Icons.wb_sunny_rounded, Icons.weekend_rounded, Icons.next_week_rounded];
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _header(context, 'When?', 'Dec $_day'),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < labels.length; i++) _rise(i, SizedBox(width: 152,
                child: GestureDetector(
                  onTap: () => _pickDay(days[i]),
                  child: AnimatedScale(
                    scale: _day == days[i] ? 1.04 : 1,
                    duration: const Duration(milliseconds: 340), curve: Curves.easeOutBack,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic,
                      height: 52, padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        gradient: _cellGradient(context, _day == days[i], false),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _day == days[i]
                            ? Colors.white.withValues(alpha: 0.35)
                            : context.springSubInk.withValues(alpha: 0.10), width: 0.8),
                        boxShadow: _day == days[i]
                            ? [BoxShadow(color: context.springDeep.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 5))]
                            : const [],
                      ),
                      child: Row(children: [
                        AnimatedRotation(
                          turns: _day == days[i] ? 0 : -0.06,
                          duration: const Duration(milliseconds: 420), curve: Curves.easeOutBack,
                          child: Icon(icons[i], size: 19,
                              color: _day == days[i] ? Colors.white : context.springPrimary),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text('${labels[i]} · ${days[i]}',
                            style: TextStyle(color: _day == days[i] ? Colors.white : context.springInk,
                                fontWeight: FontWeight.w800, fontSize: 13))),
                        AnimatedScale(
                          scale: _day == days[i] ? 1 : 0.4,
                          duration: const Duration(milliseconds: 380), curve: Curves.easeOutBack,
                          child: Icon(Icons.check_circle_rounded, size: 18,
                              color: _day == days[i] ? Colors.white : context.springPrimary.withValues(alpha: 0.25)),
                        ),
                      ]),
                    ),
                  ),
                ),
              )),
            ]),
          ]));

        case SpringDateTimeStyle.slotGrid:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Available slots', _slots[_slot]),
            const SizedBox(height: 14),
            for (var row = 0; row < 3; row++) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
              for (var col = 0; col < 4; col++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _rise(row * 4 + col, Stack(alignment: Alignment.center, children: [
                  _cell(context, _slots[row * 4 + col], _slot == row * 4 + col,
                      () { setState(() => _slot = row * 4 + col); _emit(); },
                      height: 42, enabled: !_fullSlots.contains(row * 4 + col)),
                  if (_slot == row * 4 + col)
                    Positioned(
                      top: 3, right: 5,
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey('slot-check-$_slot'),
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutBack,
                        builder: (context, t, _) => Transform.scale(
                          scale: t,
                          child: const Icon(Icons.check_rounded, size: 13, color: Colors.white),
                        ),
                      ),
                    ),
                ])))),
            ])),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: context.springAccent)),
              const SizedBox(width: 6),
              Text('Strikethrough slots are full',
                  style: TextStyle(color: context.springSubInk, fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
          ]));
        case SpringDateTimeStyle.alarmRepeat:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Alarm', _timeLabel),
            const SizedBox(height: 10),
            // Bell swings with a decaying pendulum whenever repeat changes.
            TweenAnimationBuilder<double>(
              key: ValueKey('bell-${_repeat.length}'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.linear,
              builder: (context, t, child) => Transform.rotate(
                angle: math.sin(t * math.pi * 5) * 0.32 * (1 - t),
                alignment: Alignment.topCenter,
                child: child,
              ),
              child: Icon(Icons.notifications_active_rounded,
                  size: 30, color: context.springPrimary),
            ),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 0; i < 7; i++) _rise(i, GestureDetector(
                onTap: () { HapticFeedback.selectionClick(); setState(() => _repeat.contains(i) ? _repeat.remove(i) : _repeat.add(i)); },
                child: AnimatedScale(scale: _repeat.contains(i) ? 1.10 : 1,
                  duration: const Duration(milliseconds: 360), curve: Curves.easeOutBack,
                  child: AnimatedContainer(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic,
                    width: 40, height: 40, alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        gradient: _cellGradient(context, _repeat.contains(i), false),
                        border: Border.all(color: _repeat.contains(i)
                            ? Colors.white.withValues(alpha: 0.35)
                            : context.springSubInk.withValues(alpha: 0.10), width: 0.8),
                        boxShadow: _repeat.contains(i)
                            ? [BoxShadow(color: context.springDeep.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))]
                            : const []),
                    child: Text(_week[i][0], style: TextStyle(color: _repeat.contains(i) ? Colors.white : context.springInk, fontWeight: FontWeight.w900)))))),
            ]),
            const SizedBox(height: 12),
            AnimatedSwitcher(duration: const Duration(milliseconds: 320),
              transitionBuilder: (child, a) => SlideTransition(
                  position: Tween(begin: const Offset(0, 0.5), end: Offset.zero).animate(a), child: child),
              child: Text(_repeat.length == 7 ? 'Every day' : _repeat.length == 5 ? 'Weekdays' : _repeat.isEmpty ? 'One time only' : '${_repeat.length} days a week',
                  key: ValueKey(_repeat.length),
                  style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900))),
          ]));
        case SpringDateTimeStyle.clockDial:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Pick a time', _timeLabel),
            const SizedBox(height: 14),
            GestureDetector(
              onTapDown: (d) => _dialPick(d.localPosition),
              onPanUpdate: (d) => _dialPick(d.localPosition),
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
                    duration: const Duration(milliseconds: 380), curve: Curves.easeOutBack,
                    child: AnimatedContainer(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic,
                      width: 30, height: 30, alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                          gradient: _cellGradient(context, i == _hour, false),
                          border: Border.all(color: i == _hour
                              ? Colors.white.withValues(alpha: 0.35)
                              : context.springSubInk.withValues(alpha: 0.10), width: 0.8)),
                      child: Text('$i', style: TextStyle(color: i == _hour ? Colors.white : context.springInk, fontWeight: FontWeight.w900, fontSize: 13))))),
                // Minute hand (long, slim) under the hour hand (short, bold).
                _hand(context, _minuteAngle, 86, 4, context.springPrimary.withValues(alpha: 0.85)),
                _hand(context, _handAngle, 58, 7, context.springDeep),
                // Quartz second hand: ticks each second with overshoot.
                if (_seconds != null)
                  AnimatedBuilder(
                    animation: _seconds!,
                    builder: (context, _) {
                      final total = _seconds!.value * 60;
                      final whole = total.floor();
                      final frac = total - whole;
                      final tick = Curves.elasticOut.transform(math.min(frac * 2.2, 1.0));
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
                IgnorePointer(child: CustomPaint(
                  size: const Size(220, 220),
                  painter: _DialGlassPainter(context.springIsDark),
                )),
                Container(width: 16, height: 16, decoration: BoxDecoration(gradient: context.springFlood, shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.2),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.30), blurRadius: 5, offset: const Offset(0, 2))])),
              ])),
            ),
            const SizedBox(height: 12),
            // Minute quarters — the dial sets the hour, these sweep the
            // minute hand around to the quarter.
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final m in const [0, 15, 30, 45]) Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: SizedBox(width: 52, child: _cell(context, ':${m.toString().padLeft(2, '0')}', _minute == m,
                    () => _pickMinute(m), height: 38)),
              ),
            ]),
            const SizedBox(height: 10),
            _amPm(context),
          ]));
        case SpringDateTimeStyle.timeWheel:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Time', _timeLabel),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _drum([for (var i = 1; i <= 12; i++) '$i'], _hour - 1, (i) { setState(() => _hour = i + 1); _emit(); }, width: 60),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('colon-$_minute'),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutBack,
                    builder: (context, t, child) => Transform.scale(scale: 0.7 + 0.3 * t, child: child),
                    child: Text(':', style: TextStyle(color: context.springPrimary, fontSize: 28, fontWeight: FontWeight.w900)),
                  )),
              _drum([for (var i = 0; i < 60; i += 5) i.toString().padLeft(2, '0')], _minute ~/ 5, (i) { setState(() => _minute = i * 5); _emit(); }, width: 60),
              const SizedBox(width: 8),
              _drum(const ['AM', 'PM'], _pm ? 1 : 0, (i) { setState(() => _pm = i == 1); _emit(); }, width: 60),
            ]),
            AnimatedSwitcher(duration: const Duration(milliseconds: 320),
              transitionBuilder: (child, a) => SlideTransition(
                  position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(a), child: child),
              child: Text(_pm ? 'Evening · $_timeLabel' : 'Morning · $_timeLabel',
                  key: ValueKey(_timeLabel),
                  style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900, fontSize: 13))),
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
              _drum([for (var i = 0; i <= 12; i++) '${i}h'], _durationH, (i) => setState(() => _durationH = i), width: 72),
              const SizedBox(width: 8),
              _drum([for (var i = 0; i < 60; i += 5) '${i}m'], _durationM ~/ 5, (i) => setState(() => _durationM = i * 5), width: 72),
            ]),
            const SizedBox(height: 6),
            // Gradient fill glides with a knob riding its leading edge
            // (min sliver keeps the bar visible at zero).
            LayoutBuilder(builder: (context, c) => Stack(clipBehavior: Clip.none, children: [
              Container(height: 8, decoration: BoxDecoration(color: context.springSurface, borderRadius: BorderRadius.circular(99))),
              AnimatedContainer(duration: const Duration(milliseconds: 520), curve: Curves.easeOutCubic,
                  height: 8, width: math.max(14.0, c.maxWidth * fraction),
                  decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99))),
              AnimatedPositioned(duration: const Duration(milliseconds: 520), curve: Curves.easeOutCubic,
                  left: math.max(14.0, c.maxWidth * fraction) - 9, top: -5,
                  child: Container(width: 18, height: 18,
                      decoration: BoxDecoration(shape: BoxShape.circle, gradient: context.springFlood,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [BoxShadow(color: context.springDeep.withValues(alpha: 0.40), blurRadius: 8, offset: const Offset(0, 3))]))),
            ])),
            const SizedBox(height: 12),
            AnimatedSwitcher(duration: const Duration(milliseconds: 320),
              transitionBuilder: (child, a) => SlideTransition(
                  position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(a), child: child),
              child: Text('Starts 10:30 AM · ends $endLabel',
                  key: ValueKey(endLabel),
                  style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900, fontSize: 13))),
          ]));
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
  const _SpringDrum({required this.items, required this.index, required this.onPick, required this.width});
  final List<String> items;
  final int index;
  final ValueChanged<int> onPick;
  final double width;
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
          duration: const Duration(milliseconds: 460), curve: Curves.easeOutCubic);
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
    return SizedBox(width: widget.width, height: 156, child: Stack(alignment: Alignment.center, children: [
      // Clean glass selection lens: thin rim, no shadow streak.
      // Lens is inset from the drum edges so neighbouring drums'
      // lenses never touch or overlap.
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Container(height: 50, margin: const EdgeInsets.symmetric(horizontal: 4), decoration: BoxDecoration(
              color: context.springPrimary.withValues(alpha: context.springIsDark ? 0.18 : 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.springPrimary.withValues(alpha: 0.38), width: 0.8))),
        ),
      ),
      // Depth fade: items roll away into shadow at both ends of the
      // wheel instead of stopping flat.
      ShaderMask(
        shaderCallback: (rect) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
          stops: [0.0, 0.30, 0.70, 1.0],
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
            HapticFeedback.selectionClick();
            _fromScroll = true;
            widget.onPick(i);
          },
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: widget.items.length,
            builder: (context, i) => Center(child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 240),
              style: TextStyle(
                  color: i == widget.index ? context.springPrimary : context.springSubInk,
                  fontSize: i == widget.index ? 21 : 16, fontWeight: FontWeight.w900),
              child: Text(widget.items[i]),
            )),
          ),
        ),
      ),
    ]));
  }
}
