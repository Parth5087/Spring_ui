import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/glass.dart';
import '../theme/spring_palettes.dart';

/// Date & time picker styles, each mechanically distinct.
enum SpringDateTimeStyle {
  rangeGlass, wheelDate, clockDial, timeWheel, weekStrip,
  monthYear, duration, quickChips, slotGrid, alarmRepeat,
}

/// A premium animated date/time picker. Palette-aware, both themes,
/// optional [color] override. Tap and drag both work where sensible.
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
  int _hour = 10;
  int _minute = 30;
  bool _pm = false;
  int _durationH = 1;
  int _durationM = 30;
  int _slot = 2;
  final Set<int> _repeat = {0, 1, 2, 3, 4};
  static const _months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  static const _week = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
  static const _slots = ['09:00','09:30','10:00','10:30','11:00','11:30','12:00','12:30','14:00','14:30','15:00','15:30'];

  void _emit() => widget.onChanged?.call(DateTime(_year, _month + 1, _day, _pm ? (_hour % 12) + 12 : _hour % 12, _minute));
  void _pickDay(int d) { HapticFeedback.selectionClick(); setState(() => _day = d); _emit(); }

  BoxDecoration _card(BuildContext context, {double radius = 24}) => BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: context.springSubInk.withValues(alpha: 0.16)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: context.springIsDark ? 0.3 : 0.07), blurRadius: 18, offset: const Offset(0, 8))],
      );

  Widget _cell(BuildContext context, String text, bool selected, VoidCallback onTap, {bool inRange = false, double height = 44}) {
    return GestureDetector(
      onTap: () { HapticFeedback.selectionClick(); onTap(); },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic,
        height: height, alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? context.springFlood : null,
          color: selected ? null : (inRange ? context.springPrimary.withValues(alpha: 0.16) : context.springSurface),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(text, style: TextStyle(color: selected ? Colors.white : context.springInk, fontWeight: FontWeight.w800, fontSize: 14)),
      ),
    );
  }

  Widget _header(BuildContext context, String title, String value) => Row(children: [
        Expanded(child: Text(title, style: TextStyle(color: context.springInk, fontWeight: FontWeight.w900, fontSize: 16))),
        AnimatedSwitcher(duration: const Duration(milliseconds: 300),
            transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(a), child: c)),
            child: Container(key: ValueKey(value), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99)),
                child: Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)))),
      ]);

  Widget _drum(BuildContext context, List<String> items, int index, ValueChanged<int> onPick, {double width = 76}) {
    return SizedBox(width: width, height: 150, child: Stack(alignment: Alignment.center, children: [
      Container(height: 48, decoration: BoxDecoration(
          color: context.springPrimary.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.springPrimary.withValues(alpha: 0.35)))),
      ListWheelScrollView.useDelegate(
        itemExtent: 48,
        physics: const FixedExtentScrollPhysics(),
        controller: FixedExtentScrollController(initialItem: index),
        onSelectedItemChanged: (i) { HapticFeedback.selectionClick(); onPick(i); },
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: items.length,
          builder: (context, i) => Center(child: Text(items[i],
              style: TextStyle(color: i == index ? context.springPrimary : context.springSubInk,
                  fontSize: i == index ? 21 : 16, fontWeight: FontWeight.w900))),
        ),
      ),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, child: Builder(builder: (context) {
      switch (widget.style) {
        case SpringDateTimeStyle.rangeGlass:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'December 2026', '${_rangeEnd - _rangeStart + 1} nights'),
            const SizedBox(height: 14),
            Row(children: [for (final d in _week) Expanded(child: Center(child: Text(d, style: TextStyle(color: context.springSubInk, fontSize: 11, fontWeight: FontWeight.w800))))]),
            const SizedBox(height: 8),
            for (var row = 0; row < 5; row++) Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [
              for (var col = 0; col < 7; col++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: () {
                final d = row * 7 + col + 1;
                if (d > 31) return const SizedBox(height: 42);
                final sel = d == _rangeStart || d == _rangeEnd;
                return _cell(context, '$d', sel, () {
                  setState(() {
                    if (d < _rangeStart || _rangeStart == _rangeEnd) { _rangeStart = d; _rangeEnd = d; }
                    else { _rangeEnd = d; }
                  });
                  _pickDay(d);
                }, inRange: d > _rangeStart && d < _rangeEnd, height: 42);
              }())),
            ])),
            Text('Dec $_rangeStart → Dec $_rangeEnd', style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900)),
          ]));
        case SpringDateTimeStyle.wheelDate:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Pick a date', '$_day ${_months[_month]} $_year'),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _drum(context, [for (var i = 1; i <= 31; i++) '$i'], _day - 1, (i) => _pickDay(i + 1), width: 64),
              _drum(context, _months, _month, (i) { setState(() => _month = i); _emit(); }, width: 82),
              _drum(context, [for (var i = 2024; i <= 2030; i++) '$i'], _year - 2024, (i) { setState(() => _year = 2024 + i); _emit(); }, width: 82),
            ]),
          ]));
        case SpringDateTimeStyle.clockDial:
          final angle = (_hour % 12) / 12 * math.pi * 2 - math.pi / 2;
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Pick a time', '$_hour:${_minute.toString().padLeft(2, '0')} ${_pm ? 'PM' : 'AM'}'),
            const SizedBox(height: 14),
            GestureDetector(
              onPanUpdate: (d) {
                const c = Offset(105, 105);
                final v = d.localPosition - c;
                var a = math.atan2(v.dy, v.dx) + math.pi / 2;
                if (a < 0) a += math.pi * 2;
                setState(() => _hour = ((a / (math.pi * 2) * 12).round() % 12) == 0 ? 12 : (a / (math.pi * 2) * 12).round() % 12);
                _emit();
              },
              child: SizedBox(width: 210, height: 210, child: Stack(alignment: Alignment.center, children: [
                Container(decoration: BoxDecoration(shape: BoxShape.circle, color: context.springSurface,
                    border: Border.all(color: context.springPrimary.withValues(alpha: 0.3), width: 2))),
                for (var i = 1; i <= 12; i++) Positioned(
                  left: 105 + 78 * math.cos(i / 12 * math.pi * 2 - math.pi / 2) - 14,
                  top: 105 + 78 * math.sin(i / 12 * math.pi * 2 - math.pi / 2) - 14,
                  child: GestureDetector(onTap: () { setState(() => _hour = i); _emit(); },
                    child: AnimatedContainer(duration: const Duration(milliseconds: 300), width: 28, height: 28, alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle, gradient: i == _hour ? context.springFlood : null),
                      child: Text('$i', style: TextStyle(color: i == _hour ? Colors.white : context.springInk, fontWeight: FontWeight.w900, fontSize: 13))))),
                Transform.rotate(angle: angle, child: Align(alignment: Alignment.centerRight,
                    child: Container(width: 72, height: 5, margin: const EdgeInsets.only(right: 33),
                        decoration: BoxDecoration(gradient: context.springFlood, borderRadius: BorderRadius.circular(99))))),
                Container(width: 16, height: 16, decoration: BoxDecoration(gradient: context.springFlood, shape: BoxShape.circle)),
              ])),
            ),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _cell(context, 'AM', !_pm, () { setState(() => _pm = false); _emit(); }, height: 38),
              const SizedBox(width: 8),
              _cell(context, 'PM', _pm, () { setState(() => _pm = true); _emit(); }, height: 38),
            ]),
          ]));
        case SpringDateTimeStyle.timeWheel:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Time', '$_hour:${_minute.toString().padLeft(2, '0')} ${_pm ? 'PM' : 'AM'}'),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _drum(context, [for (var i = 1; i <= 12; i++) '$i'], _hour - 1, (i) { setState(() => _hour = i + 1); _emit(); }, width: 64),
              Text(':', style: TextStyle(color: context.springPrimary, fontSize: 28, fontWeight: FontWeight.w900)),
              _drum(context, [for (var i = 0; i < 60; i += 5) i.toString().padLeft(2, '0')], _minute ~/ 5, (i) { setState(() => _minute = i * 5); _emit(); }, width: 64),
              _drum(context, const ['AM', 'PM'], _pm ? 1 : 0, (i) { setState(() => _pm = i == 1); _emit(); }, width: 64),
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
                  child: AnimatedContainer(duration: const Duration(milliseconds: 350), curve: Curves.easeOutBack,
                    width: 56, height: i + 10 == _day ? 92 : 82, padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(gradient: i + 10 == _day ? context.springFlood : null,
                        color: i + 10 == _day ? null : context.springSurface, borderRadius: BorderRadius.circular(20)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(_week[i % 7], style: TextStyle(color: i + 10 == _day ? Colors.white : context.springSubInk, fontSize: 11, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('${i + 10}', style: TextStyle(color: i + 10 == _day ? Colors.white : context.springInk, fontSize: 20, fontWeight: FontWeight.w900)),
                      if (i + 10 == _day) const Icon(Icons.circle, size: 6, color: Colors.white),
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
              IconButton(onPressed: () { setState(() => _year--); _emit(); }, icon: Icon(Icons.chevron_left_rounded, color: context.springPrimary)),
              Text('$_year', style: TextStyle(color: context.springInk, fontSize: 20, fontWeight: FontWeight.w900)),
              IconButton(onPressed: () { setState(() => _year++); _emit(); }, icon: Icon(Icons.chevron_right_rounded, color: context.springPrimary)),
            ]),
          ]));
        case SpringDateTimeStyle.duration:
          return Container(padding: const EdgeInsets.all(16), decoration: _card(context), child: Column(children: [
            _header(context, 'Duration', '${_durationH}h ${_durationM}m'),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _drum(context, [for (var i = 0; i <= 12; i++) '${i}h'], _durationH, (i) => setState(() => _durationH = i), width: 76),
              _drum(context, [for (var i = 0; i < 60; i += 5) '${i}m'], _durationM ~/ 5, (i) => setState(() => _durationM = i * 5), width: 76),
            ]),
            ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(
              value: ((_durationH * 60 + _durationM) / 720).clamp(0.0, 1.0), minHeight: 8,
              color: context.springPrimary, backgroundColor: context.springSurface)),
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
            _header(context, 'Alarm', '$_hour:${_minute.toString().padLeft(2, '0')} AM'),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 0; i < 7; i++) GestureDetector(
                onTap: () { HapticFeedback.selectionClick(); setState(() => _repeat.contains(i) ? _repeat.remove(i) : _repeat.add(i)); },
                child: AnimatedContainer(duration: const Duration(milliseconds: 320), curve: Curves.easeOutBack,
                  width: 40, height: 40, alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                      gradient: _repeat.contains(i) ? context.springFlood : null,
                      color: _repeat.contains(i) ? null : context.springSurface),
                  child: Text(_week[i][0], style: TextStyle(color: _repeat.contains(i) ? Colors.white : context.springInk, fontWeight: FontWeight.w900)))),
            ]),
            const SizedBox(height: 12),
            Text(_repeat.length == 7 ? 'Every day' : _repeat.length == 5 ? 'Weekdays' : '${_repeat.length} days a week',
                style: TextStyle(color: context.springPrimary, fontWeight: FontWeight.w900)),
          ]));
      }
    }));
  }
}
