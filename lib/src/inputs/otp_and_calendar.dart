part of 'inputs.dart';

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
      SpringHaptics.medium();
      widget.onCompleted?.call(_code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Fixed 62px boxes scale down instead of overflowing
        // narrow screens at longer code lengths.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              AnimatedContainer(
                duration: _motionDuration(
                  context,
                  const Duration(milliseconds: 380),
                ),
                curve: Curves.easeOutBack,
                width: 62,
                height: 72,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: _verified ? context.springFlood : null,
                  // Theme card surface: fixed white hid the
                  // near-white dark-theme digit ink.
                  color: _verified ? null : context.springCard,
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
                child: Semantics(
                  label: 'Digit ${i + 1} of ${widget.length}',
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
              ),
            ],
          ],
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          liveRegion: true,
          child: AnimatedSwitcher(
          duration: _motionDuration(
            context,
            const Duration(milliseconds: 300),
          ),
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
  int? _downDay;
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
    SpringHaptics.selection();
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
      return _springA11y(
        label: 'Selected dates, December $_lo to $_hi, '
            '$_count days. Expand calendar',
        onActivate: () => setState(() => _collapsed = false),
        touchTarget: true,
        child: PressScale(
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
              AnimatedSize(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                alignment: Alignment.centerLeft,
                child: SpringRollingText('Dec $_lo–$_hi · $_count days',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15)),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
            ],
          ),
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
                  style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: context.springInk)),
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
                    color: context.springPrimary.withValues(alpha: context.springIsDark ? 0.22 : 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 340),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.centerRight,
                    child: SpringRollingText('$_count days',
                        style: TextStyle(
                            color: context.springPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12)),
                  ),
                ),
              const SizedBox(width: 8),
              _springA11y(
                label: 'Done, collapse calendar',
                enabled: _lo != null && _hi != null,
                onActivate: () => setState(() => _collapsed = true),
                touchTarget: true,
                child: PressScale(
                onTap: () {
                  if (_lo != null && _hi != null) {
                    setState(() => _collapsed = true);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: _lo != null && _hi != null
                        ? context.springFlood
                        : LinearGradient(colors: [
                            context.springSurface,
                            context.springSurface,
                          ]),
                  ),
                  child: Text(
                    'Done',
                    style: TextStyle(
                      // White on the disabled surface was unreadable
                      // in light theme.
                      color: _lo != null && _hi != null
                          ? Colors.white
                          : context.springSubInk,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SpringDecorative(
            child: Row(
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
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, c) {
              final rows = ((_firstWeekday + _daysInMonth) / 7).ceil();
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                // Capture the exact cell under the finger at pointer-down.
                // DragStart only fires after the touch-slop distance, so
                // anchoring there shifted the range start into the
                // neighbouring date whenever the finger began near a
                // cell edge.
                onHorizontalDragDown: (d) {
                  _downDay = _dayAt(d.localPosition, c.maxWidth);
                },
                onHorizontalDragCancel: () {
                  _downDay = null;
                  _dragAnchor = null;
                  _emit();
                },
                onTapUp: (d) {
                  final day = _downDay ?? _dayAt(d.localPosition, c.maxWidth);
                  _downDay = null;
                  if (day != null) _tapDay(day);
                },
                onHorizontalDragStart: (d) {
                  final day =
                      _downDay ?? _dayAt(d.localPosition, c.maxWidth);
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
                  if (day != _end) SpringHaptics.selection();
                  setState(() {
                    _start = _dragAnchor;
                    _end = day;
                  });
                },
                onHorizontalDragEnd: (_) {
                  _dragAnchor = null;
                  _downDay = null;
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
            _end == null
                ? 'Now tap the end date.'
                : 'Tap a start date, then an end date — or slide your finger to select a range.',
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
    const weekdayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final weekday =
        weekdayNames[DateTime(_month.year, _month.month, day).weekday - 1];
    final state = isStart && isEnd
        ? ', selected'
        : isStart
            ? ', start date'
            : isEnd
                ? ', end date'
                : inRange
                    ? ', in selected range'
                    : '';
    return Semantics(
      button: true,
      selected: isEndpoint || inRange,
      label: '$weekday, December $day$state',
      onTap: () => _tapDay(day),
      child: ExcludeSemantics(
        child: Stack(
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
                color: context.springPrimary.withValues(alpha: context.springIsDark ? 0.28 : 0.16),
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
                    color: context.springDeep.withValues(alpha: 0.40),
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
                : (inRange ? context.springPrimary : context.springInk),
          ),
        ),
        ],
        ),
      ),
    );
  }
}

