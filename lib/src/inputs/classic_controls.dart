part of 'inputs.dart';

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
    return _springA11y(
      label: 'Toggle',
      toggled: value,
      onActivate: () => onChanged(!value),
      onIncrease: value ? null : () => onChanged(true),
      onDecrease: value ? () => onChanged(false) : null,
      touchTarget: true,
      child: springCustomize(
        color: color,
        height: height,
        iconSize: iconSize,
        child: PressScale(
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
              duration: _motionDuration(
                context,
                const Duration(milliseconds: 420),
              ),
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
    return _SpringAdjustable(
      label: 'Seats',
      value: '$value seats protected',
      increasedValue: '${(value + 1).clamp(min, max)} seats protected',
      decreasedValue: '${(value - 1).clamp(min, max)} seats protected',
      onIncrease: value < max ? () => onChanged(value + 1) : null,
      onDecrease: value > min ? () => onChanged(value - 1) : null,
      child: GlassBox(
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
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RollingNumber(
                  value: value,
                  style: TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w900),
                ),
                Text(
                  'seats protected',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.springSubInk,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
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
          child: Semantics(
            label: 'Password',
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
                tooltip: _visible ? 'Hide password' : 'Show password',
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
        ),
        SizedBox(height: 12),
        // The caption below carries the meaning; the bar is decorative.
        SpringDecorative(
          child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Stack(
            children: [
              Container(height: 8, color: context.springSurface),
              AnimatedFractionallySizedBox(
                duration: _motionDuration(
                  context,
                  const Duration(milliseconds: 420),
                ),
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

  void _setRating(int value) {
    final next = value.clamp(0, 5);
    if (next != _value) {
      SpringHaptics.selection();
      setState(() => _rating = next);
      widget.onChanged?.call(next);
    }
  }

  void _pickAt(double dx, double width) {
    _setRating((dx / (width / 5)).ceil().clamp(1, 5));
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return _SpringAdjustable(
      label: 'Rating',
      value: '$_value of 5 stars',
      increasedValue: '${(_value + 1).clamp(0, 5)} of 5 stars',
      decreasedValue: '${(_value - 1).clamp(0, 5)} of 5 stars',
      onIncrease: _value < 5 ? () => _setRating(_value + 1) : null,
      onDecrease: _value > 0 ? () => _setRating(_value - 1) : null,
      touchTarget: true,
      // The fixed 286px track scales down on narrow screens.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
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
            duration: _motionDuration(
              context,
              const Duration(milliseconds: 520),
            ),
            curve: Curves.easeOutCubic,
            widthFactor: _value / 5,
            child: Container(height: 6, decoration: BoxDecoration(gradient: palette.flood, borderRadius: BorderRadius.circular(999))),
          ),
        ]),
      )),
        ]),
      ),
    );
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
    // Lite quality keeps the pop, drops most of the sparkle burst.
    final sparkles = _isLite(context) ? 2 : 6;
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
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
          for (var k = 0; k < sparkles; k++)
            TweenAnimationBuilder<double>(
              key: ValueKey<String>('burst-$index-$k'),
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 620 + delay),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) {
                final a = k * math.pi * 2 / sparkles + index * 0.4;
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
      ),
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

  void _toggle() {
    setState(() {
      _on = !_value;
      _moving = true;
    });
    widget.onChanged?.call(_on);
    Future.delayed(const Duration(milliseconds: 380), () {
      if (mounted) setState(() => _moving = false);
    });
  }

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
        _springA11y(
          label: 'Toggle',
          toggled: _value,
          value: _value ? 'On, active' : 'Off, inactive',
          onActivate: _toggle,
          onIncrease: _value
              ? null
              : () {
                  if (!_value) _toggle();
                },
          onDecrease: _value
              ? () {
                  if (_value) _toggle();
                }
              : null,
          touchTarget: true,
          child: PressScale(
          onTap: _toggle,
          child: AnimatedContainer(
            duration: _motionDuration(
              context,
              const Duration(milliseconds: 380),
            ),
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
        ),
        SizedBox(height: 10),
        Text(_value ? 'On · Active' : 'Off · Inactive',
            style: TextStyle(color: context.springSubInk, fontSize: 12)),
      ],
    ));
  }
}

