import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/glass.dart';
import '../theme/spring_palettes.dart';

/// Date & time picker styles, each mechanically distinct:
/// slide/tap range calendar, spinning drums, draggable clock dial,
/// horizontal week strip, month grid, duration drums, quick chips,
/// slot grid and weekday repeat toggles.
enum SpringDateTimeStyle {
  rangeGlass, wheelDate, clockDial, timeWheel, weekStrip,
  monthYear, duration, quickChips, slotGrid, alarmRepeat,
}

/// A premium animated date/time picker. Palette-aware (every selected
/// state reads `context.springFlood` / `context.springPrimary`, so the
/// ambient [SpringPaletteScope] or the optional [color] override drives
/// it), correct in both themes, and tap + drag both work where sensible.
///
/// Motion notes: selection always lerps gradient-to-gradient (never
/// gradient-to-flat-colour), nothing fades to zero or disappears, and
/// no empty space is reserved for states that are not showing.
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

class _SpringDateTimePickerState extends State<SpringDateTimePicker> {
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
  final Set<int> _repeat = {0, 1, 2, 3, 4};
  // Cumulative hand angle: always takes the shortest sweep, so
  // 11 -> 12 glides forward instead of spinning back around.
  double _handAngle = (10 % 12) / 12 * math.pi * 2 - math.pi / 2;
  static const _months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  static const _week = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
  static const _slots = ['09:00','09:30','10:00','10:30','11:00','11:30','12:00','12:30','14:00','14:30','15:00','15:30'];

  void _emit() => widget.onChanged?.call(DateTime(_year, _month + 1, _day, _pm ? (_hour % 12) + 12 : _hour % 12, _minute));
  void _pickDay(int d) { HapticFeedback.selectionClick(); setState(() => _day = d); _emit(); }
  String get _timeLabel => '$_hour:${_minute.toString().padLeft(2, '0')} ${_pm ? 'PM' : 'AM'}';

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

  Widget _cell(BuildContext context, String text, bool selected, VoidCallback onTap, {bool inRange = false, double height = 44}) {
    return GestureDetector(
      onTap: () { HapticFeedback.selectionClick(); onTap(); },
      child: AnimatedScale(
        scale: selected ? 1.04 : 1,
        duration: const Duration(milliseconds: 320),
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
          ),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 260),
            style: TextStyle(color: selected ? Colors.white : context.springInk, fontWeight: FontWeight.w800, fontSize: 14),
            child: Text(text),
          ),
        ),
      ),
    );
  }

  /// Value pill rolls (slide + scale) on change — never fades out.
  Widget _header(BuildContext context, String title, String value) => Row(children: [
        Expanded(child: Text(title, style: TextStyle(color: context.springInk, fontWeight: FontWeight.w900, fontSize: 16))),
        AnimatedSwitcher(duration: const Duration(milliseconds: 320),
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

  /// Sliding AM/PM segmented control: one pill glides under the labels.
  Widget _amPm(BuildContext context) {
    return Container(
      width: 168, height: 42,
      decoration: BoxDecoration(color: context.springSurface, borderRadius: BorderRadius.circular(99),
          border: Border.all(color: context.springSubInk.withValues(alpha: 0.10), width: 0.8)),
      child: Stack(children: [
        AnimatedAlign(
          duration: const Duration(milliseconds: 380), curve: Curves.easeOutBack,
          alignment: _pm ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(width: 82, height: 38, margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 0.8))),
        ),
        Row(children: [
          for (final pm in const [false, true])
            Expanded(child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () { HapticFeedback.selectionClick(); setState(() => _pm = pm); _emit(); },
              child: Center(child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 260),
                style: TextStyle(color: _pm == pm ? Colors.white : context.springSubInk, fontWeight: FontWeight.w900, fontSize: 14),
                child: Text(pm ? 'PM' : 'AM'),
              )),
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
    const c = Offset(105, 105);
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
                    return _cell(context, '$d', sel, () => _rangeTap(d),
                        inRange: d > _rangeStart && d < _rangeEnd, height: 42);
                  }())),
                ])),
              ]),
            )),
            AnimatedSwitcher(duration: const Duration(milliseconds: 300),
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
          ]));
        case SpringDateTimeStyle.clockDial:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Pick a time', _timeLabel),
            const SizedBox(height: 14),
            GestureDetector(
              onTapDown: (d) => _dialPick(d.localPosition),
              onPanUpdate: (d) => _dialPick(d.localPosition),
              child: SizedBox(width: 210, height: 210, child: Stack(alignment: Alignment.center, children: [
                Container(decoration: BoxDecoration(shape: BoxShape.circle, color: context.springSurface,
                    border: Border.all(color: context.springPrimary.withValues(alpha: 0.28), width: 1))),
                // Minute ticks around the rim.
                for (var i = 0; i < 60; i++) Positioned(
                  left: 105 + 97 * math.cos(i / 60 * math.pi * 2) - 1,
                  top: 105 + 97 * math.sin(i / 60 * math.pi * 2) - 1,
                  child: Container(width: 2, height: 2, decoration: BoxDecoration(shape: BoxShape.circle,
                      color: context.springPrimary.withValues(alpha: i % 5 == 0 ? 0.55 : 0.22)))),
                // Hand sweeps smoothly to the new hour instead of jumping.
                TweenAnimationBuilder<double>(
                  tween: Tween(end: _handAngle),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
                  builder: (context, a, child) => Transform.rotate(angle: a, child: child),
                  child: Align(alignment: Alignment.centerRight,
                      child: Container(width: 72, height: 5, margin: const EdgeInsets.only(right: 33),
                          decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99)))),
                ),
                for (var i = 1; i <= 12; i++) Positioned(
                  left: 105 + 78 * math.cos(i / 12 * math.pi * 2 - math.pi / 2) - 15,
                  top: 105 + 78 * math.sin(i / 12 * math.pi * 2 - math.pi / 2) - 15,
                  child: AnimatedScale(
                    scale: i == _hour ? 1.18 : 1,
                    duration: const Duration(milliseconds: 340), curve: Curves.easeOutBack,
                    child: AnimatedContainer(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic,
                      width: 30, height: 30, alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                          gradient: _cellGradient(context, i == _hour, false),
                          border: Border.all(color: i == _hour
                              ? Colors.white.withValues(alpha: 0.35)
                              : context.springSubInk.withValues(alpha: 0.10), width: 0.8)),
                      child: Text('$i', style: TextStyle(color: i == _hour ? Colors.white : context.springInk, fontWeight: FontWeight.w900, fontSize: 13))))),
                Container(width: 16, height: 16, decoration: BoxDecoration(gradient: context.springFlood, shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1))),
              ])),
            ),
            const SizedBox(height: 12),
            // Minute quarters — the dial sets the hour, these the minute.
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final m in const [0, 15, 30, 45]) Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: SizedBox(width: 52, child: _cell(context, ':${m.toString().padLeft(2, '0')}', _minute == m,
                    () { setState(() => _minute = m); _emit(); }, height: 38)),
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
                  child: Text(':', style: TextStyle(color: context.springPrimary, fontSize: 28, fontWeight: FontWeight.w900))),
              _drum([for (var i = 0; i < 60; i += 5) i.toString().padLeft(2, '0')], _minute ~/ 5, (i) { setState(() => _minute = i * 5); _emit(); }, width: 60),
              const SizedBox(width: 8),
              _drum(const ['AM', 'PM'], _pm ? 1 : 0, (i) { setState(() => _pm = i == 1); _emit(); }, width: 60),
            ]),
          ]));
        case SpringDateTimeStyle.weekStrip:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'This week', 'Dec $_day'),
            const SizedBox(height: 14),
            SingleChildScrollView(scrollDirection: Axis.horizontal, physics: const ClampingScrollPhysics(),
              child: Row(children: [
                for (var i = 0; i < 14; i++) Padding(padding: const EdgeInsets.only(right: 8), child: GestureDetector(
                  onTap: () => _pickDay(i + 10),
                  // Fixed height: the selected day lifts and grows inside
                  // its slot, so the strip never reserves or jumps space.
                  child: AnimatedContainer(duration: const Duration(milliseconds: 380), curve: Curves.easeOutBack,
                    width: 56, height: 92, padding: const EdgeInsets.symmetric(vertical: 10),
                    transform: Matrix4.translationValues(0, i + 10 == _day ? -4 : 0, 0),
                    decoration: BoxDecoration(gradient: _cellGradient(context, i + 10 == _day, false),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: i + 10 == _day
                            ? Colors.white.withValues(alpha: 0.35)
                            : context.springSubInk.withValues(alpha: 0.10), width: 0.8)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(_week[i % 7], style: TextStyle(color: i + 10 == _day ? Colors.white : context.springSubInk, fontSize: 11, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 300),
                        style: TextStyle(color: i + 10 == _day ? Colors.white : context.springInk,
                            fontSize: i + 10 == _day ? 23 : 20, fontWeight: FontWeight.w900),
                        child: Text('${i + 10}')),
                      const SizedBox(height: 4),
                      // Dot is always present; only its colour changes.
                      AnimatedContainer(duration: const Duration(milliseconds: 300), width: 6, height: 6,
                          decoration: BoxDecoration(shape: BoxShape.circle,
                              color: i + 10 == _day ? Colors.white : context.springPrimary.withValues(alpha: 0.25))),
                    ])),
                )),
              ])),
          ]));
        case SpringDateTimeStyle.monthYear:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Month & year', '${_months[_month]} $_year'),
            const SizedBox(height: 14),
            for (var row = 0; row < 3; row++) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
              for (var col = 0; col < 4; col++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _cell(context, _months[row * 4 + col], _month == row * 4 + col,
                    () { setState(() => _month = row * 4 + col); _emit(); }))),
            ])),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(onPressed: () { HapticFeedback.selectionClick(); setState(() => _year--); _emit(); },
                  icon: Icon(Icons.chevron_left_rounded, color: context.springPrimary)),
              AnimatedSwitcher(duration: const Duration(milliseconds: 320),
                transitionBuilder: (child, a) => SlideTransition(
                    position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(a), child: child),
                child: Text('$_year', key: ValueKey(_year),
                    style: TextStyle(color: context.springInk, fontSize: 20, fontWeight: FontWeight.w900))),
              IconButton(onPressed: () { HapticFeedback.selectionClick(); setState(() => _year++); _emit(); },
                  icon: Icon(Icons.chevron_right_rounded, color: context.springPrimary)),
            ]),
          ]));
        case SpringDateTimeStyle.duration:
          final fraction = ((_durationH * 60 + _durationM) / 720).clamp(0.0, 1.0);
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Duration', '${_durationH}h ${_durationM}m'),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _drum([for (var i = 0; i <= 12; i++) '${i}h'], _durationH, (i) => setState(() => _durationH = i), width: 72),
              const SizedBox(width: 8),
              _drum([for (var i = 0; i < 60; i += 5) '${i}m'], _durationM ~/ 5, (i) => setState(() => _durationM = i * 5), width: 72),
            ]),
            const SizedBox(height: 6),
            // Gradient fill glides to the new fraction (min sliver keeps
            // the bar visible at zero instead of disappearing).
            LayoutBuilder(builder: (context, c) => Stack(children: [
              Container(height: 8, decoration: BoxDecoration(color: context.springSurface, borderRadius: BorderRadius.circular(99))),
              AnimatedContainer(duration: const Duration(milliseconds: 480), curve: Curves.easeOutCubic,
                  height: 8, width: math.max(14.0, c.maxWidth * fraction),
                  decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99))),
            ])),
          ]));
        case SpringDateTimeStyle.quickChips:
          const labels = ['Today', 'Tomorrow', 'This weekend', 'Next week'];
          const days = [16, 17, 20, 23];
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _header(context, 'When?', 'Dec $_day'),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < labels.length; i++) SizedBox(width: 150,
                  child: _cell(context, '${labels[i]} · ${days[i]}', _day == days[i], () => _pickDay(days[i]), height: 48)),
            ]),
          ]));
        case SpringDateTimeStyle.slotGrid:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Available slots', _slots[_slot]),
            const SizedBox(height: 14),
            for (var row = 0; row < 3; row++) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
              for (var col = 0; col < 4; col++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _cell(context, _slots[row * 4 + col], _slot == row * 4 + col,
                    () { setState(() => _slot = row * 4 + col); _emit(); }, height: 42))),
            ])),
          ]));
        case SpringDateTimeStyle.alarmRepeat:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Alarm', _timeLabel),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 0; i < 7; i++) GestureDetector(
                onTap: () { HapticFeedback.selectionClick(); setState(() => _repeat.contains(i) ? _repeat.remove(i) : _repeat.add(i)); },
                child: AnimatedScale(scale: _repeat.contains(i) ? 1.08 : 1,
                  duration: const Duration(milliseconds: 340), curve: Curves.easeOutBack,
                  child: AnimatedContainer(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic,
                    width: 40, height: 40, alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        gradient: _cellGradient(context, _repeat.contains(i), false),
                        border: Border.all(color: _repeat.contains(i)
                            ? Colors.white.withValues(alpha: 0.35)
                            : context.springSubInk.withValues(alpha: 0.10), width: 0.8)),
                    child: Text(_week[i][0], style: TextStyle(color: _repeat.contains(i) ? Colors.white : context.springInk, fontWeight: FontWeight.w900))))),
            ]),
            const SizedBox(height: 12),
            AnimatedSwitcher(duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, a) => SlideTransition(
                  position: Tween(begin: const Offset(0, 0.5), end: Offset.zero).animate(a), child: child),
              child: Text(_repeat.length == 7 ? 'Every day' : _repeat.length == 5 ? 'Weekdays' : '${_repeat.length} days a week',
                  key: ValueKey(_repeat.length),
                  style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900))),
          ]));
      }
    }));
  }
}

/// One spinning drum. Owns its [FixedExtentScrollController] for its
/// whole life (recreating it per build reset the wheel), magnifies the
/// centred item, and glides to externally-driven index changes.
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
          duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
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
    return SizedBox(width: widget.width, height: 150, child: Stack(alignment: Alignment.center, children: [
      // Clean glass selection lens: thin rim, no shadow streak.
      // Lens is inset from the drum edges so neighbouring drums'
      // lenses never touch or overlap.
      Container(height: 48, margin: const EdgeInsets.symmetric(horizontal: 4), decoration: BoxDecoration(
          color: context.springPrimary.withValues(alpha: context.springIsDark ? 0.20 : 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.springPrimary.withValues(alpha: 0.38), width: 0.8))),
      ListWheelScrollView.useDelegate(
        itemExtent: 48,
        physics: const FixedExtentScrollPhysics(),
        controller: _controller,
        diameterRatio: 1.6,
        magnification: 1.12,
        useMagnifier: true,
        overAndUnderCenterOpacity: 0.45,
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
    ]));
  }
}
