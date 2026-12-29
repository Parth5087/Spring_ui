part of 'inputs.dart';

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
      SpringHaptics.heavy();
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
            final dx = _reduceMotion(context)
                ? 0.0
                : math.sin(_shake.value * math.pi * 5) *
                    9 *
                    (1 - _shake.value);
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: AnimatedContainer(
            duration: _motionDuration(
              context,
              const Duration(milliseconds: 300),
            ),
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
                  child: Semantics(
                    label: widget.label,
                    hint: widget.errorText,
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
                        child: SpringDecorative(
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
                  ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  left: widget.icon == null ? 18 : 52,
                  top: floated ? 8 : 22,
                  child: SpringDecorative(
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
                ),
                if (widget.obscure)
                  Positioned(
                    right: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _springA11y(
                        label: _show ? 'Hide password' : 'Show password',
                        toggled: _show,
                        onActivate: () => setState(() => _show = !_show),
                        touchTarget: true,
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
          secondChild: Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 7, 0, 2),
              child: Row(
                children: [
                  const SpringDecorative(
                    child: Icon(
                      Icons.error_rounded,
                      size: 15,
                      color: SpringColors.dangerRed,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      widget.errorText ?? '',
                      style: const TextStyle(
                        color: SpringColors.dangerRed,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
              child: _springA11y(
                label: '${_children[i].$1}, ${_children[i].$2}',
                selected: i == _index,
                inMutuallyExclusiveGroup: true,
                onActivate: () {
                  setState(() => _index = i);
                  widget.onChanged?.call(i);
                },
                onIncrease: i < _children.length - 1
                    ? () {
                        setState(() => _index = i + 1);
                        widget.onChanged?.call(i + 1);
                      }
                    : null,
                onDecrease: i > 0
                    ? () {
                        setState(() => _index = i - 1);
                        widget.onChanged?.call(i - 1);
                      }
                    : null,
                touchTarget: true,
                child: PressScale(
                onTap: () {
                  setState(() => _index = i);
                  widget.onChanged?.call(i);
                },
                child: AnimatedContainer(
                  duration: _motionDuration(
                    context,
                    const Duration(milliseconds: 420),
                  ),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: i == _index ? context.springFlood : null,
                    // Theme card: fixed white hid the dark-theme
                    // near-white name ink on unselected cards.
                    color: i == _index ? null : context.springCard,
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
                      Text(
                        _children[i].$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: i == _index
                              ? Colors.white
                              : context.springInk,
                        ),
                      ),
                      Text(
                        _children[i].$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: i == _index
                              ? Colors.white70
                              : context.springSubInk,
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
              const SpringDecorative(
                child: Icon(
                  Icons.directions_bus_rounded,
                  color: SpringColors.shadeColorTwo,
                ),
              ),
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
              void toggleSeat() {
                setState(() {
                  selected
                      ? _selected.remove(seat)
                      : _selected.add(seat);
                });
                widget.onChanged?.call(_selected);
              }

              return _springA11y(
                label: booked
                    ? 'Seat $seat, booked'
                    : 'Seat $seat${selected ? ', selected' : ''}',
                selected: selected,
                enabled: !booked,
                onActivate: booked ? null : toggleSeat,
                touchTarget: true,
                child: PressScale(
                onTap: booked ? null : toggleSeat,
                child: AnimatedContainer(
                  duration: _motionDuration(
                    context,
                    const Duration(milliseconds: 360),
                  ),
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
        SpringDecorative(
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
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
  const SchedulePicker({super.key, this.onChanged});

  /// Called with the chosen December 2026 day and slot time.
  final ValueChanged<DateTime>? onChanged;

  @override
  State<SchedulePicker> createState() => _SchedulePickerState();
}

class _SchedulePickerState extends State<SchedulePicker> {
  int _day = 2;
  int _slot = 1;
  static const _days = [
    ('Tue', '22'), ('Wed', '23'), ('Thu', '24'), ('Fri', '25'),
    ('Sat', '26'), ('Sun', '27'), ('Mon', '28'),
  ];
  static const _slots = ['7:00 AM', '7:40 AM', '8:15 AM', '3:15 PM', '4:00 PM'];

  void _emit() {
    const times = [(7, 0), (7, 40), (8, 15), (15, 15), (16, 0)];
    final t = times[_slot];
    widget.onChanged?.call(DateTime(2026, 12, 22 + _day, t.$1, t.$2));
  }

  /// Staggered entrance: rise + grow, no fading.
  Widget _rise(int index, Widget child) {
    if (_reduceMotion(context)) return child;
    final delay = index * 45;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _motionDuration(
        context,
        Duration(milliseconds: 520 + delay),
      ),
      curve: Interval(delay / (520 + delay), 1, curve: Curves.easeOutCubic),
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
            SpringDecorative(
              child: Icon(
                Icons.event_available_rounded,
                size: 19,
                color: context.springPrimary,
              ),
            ),
            const SizedBox(width: 8),
            SpringRollingText(
              '${_days[_day].$1} ${_days[_day].$2} Dec · ${_slots[_slot]}',
              textAlign: TextAlign.left,
              style: TextStyle(
                  color: context.springInk,
                  fontWeight: FontWeight.w900,
                  fontSize: 15),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (var i = 0; i < _days.length; i++) ...[
              // Spacers between cards (not padding inside the
              // Expanded) so every card gets identical width.
              if (i > 0) const SizedBox(width: 7),
              Expanded(
                child: _rise(
                  i,
                  _springA11y(
                    label: '${_days[i].$1} ${_days[i].$2} December',
                    selected: i == _day,
                    inMutuallyExclusiveGroup: true,
                    onActivate: () {
                      setState(() => _day = i);
                      _emit();
                    },
                    touchTarget: true,
                    child: PressScale(
                    onTap: () { setState(() => _day = i); _emit(); },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      // Every day card is exactly the same size: a fixed
                      // height, with no lift, tilt, shadow or font-size
                      // change on selection — only colour and the bar.
                      height: 84,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 10),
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
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_days[i].$1,
                              style: TextStyle(
                                  fontSize: 10,
                                  height: 1.0,
                                  fontWeight: FontWeight.w800,
                                  color: i == _day
                                      ? Colors.white70
                                      : context.springSubInk)),
                          const SizedBox(height: 3),
                          Text(_days[i].$2,
                              style: TextStyle(
                                  fontSize: 18,
                                  height: 1.0,
                                  fontWeight: FontWeight.w900,
                                  color: i == _day
                                      ? Colors.white
                                      : context.springInk)),
                          const SizedBox(height: 5),
                          // Dot stretches into a bar on the chosen day.
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutCubic,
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
          ],
        ),
        const SizedBox(height: 16),
        // Small chips, sized to their label — never full width.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _slots.length; i++)
              _rise(
                i + 3,
                _springA11y(
                  label: 'Time slot ${_slots[i]}',
                  selected: i == _slot,
                  inMutuallyExclusiveGroup: true,
                  onActivate: () {
                    setState(() => _slot = i);
                    _emit();
                  },
                  touchTarget: true,
                  child: PressScale(
                  onTap: () { setState(() => _slot = i); _emit(); },
                  // Fixed height and no selected scale, so every slot
                  // is exactly the same height.
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 340),
                    curve: Curves.easeOutCubic,
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 13),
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
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(_slots[i],
                          style: TextStyle(
                              fontSize: 13,
                              height: 1.0,
                              fontWeight: FontWeight.w900,
                              color: i == _slot
                                  ? Colors.white
                                  : context.springSubInk)),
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
        SpringHaptics.medium();
        widget.onCompleted?.call(_pin);
      } else {
        _shake.forward(from: 0);
        SpringHaptics.heavy();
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
                _reduceMotion(context)
                    ? 0
                    : math.sin(_shake.value * math.pi * 5) *
                        10 *
                        (1 - _shake.value),
                0),
            child: child,
          ),
          child: Semantics(
            label: '${_pin.length} of 4 PIN digits entered',
            liveRegion: true,
            child: ExcludeSemantics(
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
                    child: _springA11y(
                      label: key == '⌫'
                          ? 'Delete digit'
                          : key == '👆'
                              ? 'Enter demo PIN'
                              : 'PIN digit $key',
                      onActivate: () => _tap(key == '👆' ? '1234' : key),
                      touchTarget: true,
                      child: PressScale(
                      onTap: () => _tap(key == '👆' ? '1234' : key),
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          // Theme card: fixed white hid the
                          // dark-theme near-white key ink.
                          color: context.springCard,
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
                          child: Text(
                            key,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: context.springInk,
                            ),
                          ),
                        ),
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
                child: Semantics(
                  label: 'Driver is typing',
                  liveRegion: true,
                  child: SpringDecorative(child: TypingDots()),
                ),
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
                  child: Semantics(
                    label: 'Message your driver',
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
              ),
              const SizedBox(width: 10),
              _springA11y(
                label: 'Send message',
                enabled: _controller.text.trim().isNotEmpty,
                onActivate: _send,
                touchTarget: true,
                child: PressScale(
                onTap: _send,
                child: AnimatedContainer(
                  duration: _motionDuration(
                    context,
                    const Duration(milliseconds: 340),
                  ),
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
            child: _springA11y(
              label: _options[i],
              selected: i == _index,
              checked: i == _index,
              inMutuallyExclusiveGroup: true,
              onActivate: () => setState(() => _index = i),
              onIncrease: i < _options.length - 1
                  ? () => setState(() => _index = i + 1)
                  : null,
              onDecrease: i > 0 ? () => setState(() => _index = i - 1) : null,
              touchTarget: true,
              child: PressScale(
              onTap: () => setState(() => _index = i),
              child: AnimatedContainer(
                duration: _motionDuration(
                  context,
                  const Duration(milliseconds: 380),
                ),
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The bars are decorative; stop their loop for reduced motion.
    if (_reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Lite quality animates fewer bars.
    final bars = _isLite(context) ? 7 : 13;
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          SpringDecorative(
            child: RepaintBoundary(
              child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < bars; i++)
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
            ),
          ),
          SizedBox(height: 18),
          Row(
            children: [
              SpringDecorative(
                child: Icon(
                  Icons.volume_down_rounded,
                  color: context.springSubInk,
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: SpringColors.primaryColor,
                    thumbColor: SpringColors.shadeColorTwo,
                  ),
                  child: Slider(
                    value: _value,
                    semanticFormatterCallback: (v) =>
                        'Volume ${(v * 100).round()}%',
                    onChanged: (v) => setState(() => _value = v),
                  ),
                ),
              ),
              SpringDecorative(
                child: Icon(
                  Icons.volume_up_rounded,
                  color: context.springSubInk,
                ),
              ),
              const SizedBox(width: 10),
              // The slider announces the value; this is its echo.
              SpringDecorative(
                child: Text(
                  '${(_value * 100).round()}',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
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

  void _pick(int i) {
    SpringHaptics.selection();
    setState(() => _rating = i);
    widget.onChanged?.call(i);
  }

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
          _springA11y(
            label: i == 1 ? '1 star' : '$i stars',
            selected: i == _value,
            inMutuallyExclusiveGroup: true,
            onActivate: () => _pick(i),
            onIncrease: i < 5 ? () => _pick(i + 1) : null,
            onDecrease: i > 1 ? () => _pick(i - 1) : null,
            touchTarget: true,
            child: PressScale(
            onTap: () => _pick(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: _RatingStep(
                active: i <= _value, index: i - 1, palette: palette,
                icon: i <= _value ? Icons.star_rounded : Icons.star_border_rounded,
                size: 46,
              ),
            ),
            ),
          ),
      ]),
      const SizedBox(height: 14),
      AnimatedSwitcher(
        duration: _motionDuration(
          context,
          const Duration(milliseconds: 380),
        ),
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

