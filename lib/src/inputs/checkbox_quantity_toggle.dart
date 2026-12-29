part of 'inputs.dart';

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
    return _springA11y(
      label: widget.label ?? 'Checkbox',
      checked: on,
      onActivate: () => widget.onChanged(!on),
      onIncrease: on ? null : () => widget.onChanged(true),
      onDecrease: on ? () => widget.onChanged(false) : null,
      child: PressScale(
      onTap: () => widget.onChanged(!on),
      child: AnimatedContainer(
        duration: _motionDuration(
          context,
          const Duration(milliseconds: 320),
        ),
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
            RepaintBoundary(
              child: AnimatedBuilder(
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
                                    child: SpringDecorative(
                                      child: CustomPaint(
                                        painter: _CheckWavePainter(
                                          e,
                                          palette.primary,
                                          palette.deep,
                                        ),
                                      ),
                                    ),
                                  ),
                                // Border chase: bright arc sweeps round.
                                if (widget.style ==
                                    SpringCheckboxStyle.borderChase)
                                  Positioned.fill(
                                    child: SpringDecorative(
                                      child: CustomPaint(
                                        painter: _BorderChasePainter(
                                          e,
                                          palette.accent,
                                        ),
                                      ),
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
            ),
            if (widget.label != null) ...[
              SizedBox(width: 12),
              // Bounded label width so large text wraps instead of
              // overflowing; Flexible would assert in unbounded rows.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: AnimatedDefaultTextStyle(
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
              ),
            ],
          ],
        ),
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
    // Painted circle stays 38px; the tappable area reaches 48px.
    return SpringTouchTarget(
      child: PressScale(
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
    final Widget body;
    switch (widget.style) {
      case QuantityStepperStyle.pill:
        body = Container(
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
        body = stepper;
      case QuantityStepperStyle.expand:
        body = AnimatedSwitcher(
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
        body = _QuantityDial(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onMinus: widget.value > widget.min ? () => _bump(-1) : null,
          onPlus: widget.value < widget.max ? () => _bump(1) : null,
        );
      case QuantityStepperStyle.swipe:
        body = _QuantitySwipe(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.split:
        body = _QuantitySplit(
          value: widget.value,
          color: widget.color,
          onMinus: widget.value > widget.min ? () => _bump(-1) : null,
          onPlus: widget.value < widget.max ? () => _bump(1) : null,
        );
      case QuantityStepperStyle.ticker:
        body = _QuantityTicker(
          value: widget.value,
          unit: widget.unit,
          color: widget.color,
          onMinus: widget.value > widget.min ? () => _bump(-1) : null,
          onPlus: widget.value < widget.max ? () => _bump(1) : null,
        );
      case QuantityStepperStyle.elasticMercury:
        body = _QuantityElasticMercury(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.coinStack:
        body = _QuantityCoinStack(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.stretchDrag:
        body = _QuantityStretchDrag(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.blurRoll:
        body = _QuantityBlurRoll(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.liquidFillStepper:
        body = _QuantityLiquidFill(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.orbitStepper:
        body = _QuantityOrbit(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.holdRepeat:
        body = _QuantityHoldRepeat(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.morphAdd:
        body = _QuantityMorphAdd(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          label: widget.label,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.waveNumber:
        body = _QuantityWaveNumber(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.glassLens:
        body = _QuantityGlassLens(
          value: widget.value,
          min: widget.min,
          max: widget.max,
          color: widget.color,
          onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.scrollPicker:
        body = _QuantityScrollPicker(
          value: widget.value, min: widget.min, max: widget.max,
          color: widget.color, onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.quickPresets:
        body = _QuantityQuickPresets(
          value: widget.value, min: widget.min, max: widget.max,
          color: widget.color, onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.stockSelector:
        body = _QuantityStock(
          value: widget.value, min: widget.min, max: widget.max,
          color: widget.color, onChanged: widget.onChanged,
        );
      case QuantityStepperStyle.caseUnit:
        body = _QuantityCaseUnit(
          value: widget.value, min: widget.min, max: widget.max,
          color: widget.color, onChanged: widget.onChanged,
        );
    }
    final unitSuffix = widget.unit == null ? '' : ' ${widget.unit}';
    return _SpringAdjustable(
      label: 'Quantity',
      value: '${widget.value}$unitSuffix',
      increasedValue:
          '${(widget.value + 1).clamp(widget.min, widget.max)}$unitSuffix',
      decreasedValue:
          '${(widget.value - 1).clamp(widget.min, widget.max)}$unitSuffix',
      onIncrease: widget.value < widget.max
          ? () {
              if (widget.style == QuantityStepperStyle.expand) {
                setState(() => _open = true);
              }
              _bump(1);
            }
          : null,
      onDecrease: widget.value > widget.min ? () => _bump(-1) : null,
      touchTarget: true,
      // Fixed-width variants scale down on narrow screens instead
      // of overflowing; at designed width nothing changes.
      child: FittedBox(fit: BoxFit.scaleDown, child: body),
    );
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
    final Widget body;
    if (style.index >= SpringToggleStyle.liquidFill.index) {
      body = springCustomize(
        color: color,
        child: _ReelToggle(value: value, onChanged: onChanged, style: style),
      );
    } else {
      body = springCustomize(
      color: color,
      child: PressScale(
      onTap: () => onChanged(!on),
      child: AnimatedContainer(
        duration: _motionDuration(
          context,
          const Duration(milliseconds: 380),
        ),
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
          Positioned.fill(child: AnimatedOpacity(duration: const Duration(milliseconds: 300), opacity: on ? 1 : 0,
              child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(999), gradient: context.springFlood)))),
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
    return _springA11y(
      label: 'Toggle',
      toggled: on,
      onActivate: () => onChanged(!on),
      onIncrease: on ? null : () => onChanged(true),
      onDecrease: on ? () => onChanged(false) : null,
      touchTarget: true,
      child: RepaintBoundary(child: body),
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
              Positioned(left: x, top: (h - thumb) / 2, child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle,
                  gradient: context.springFlood, border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
                  boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.45), blurRadius: 12, offset: const Offset(0,
                  4))]), child: const Icon(Icons.public_rounded, size: 17, color: Colors.white))),
              for (var i = 1; i <= 3; i++) Positioned(left: x + thumb / 2 + math.cos(a - i * 0.55) * 19 - 2.5,
                  top: h / 2 + math.sin(a - i * 0.55) * 13 - 2.5, child: Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle,
                  color: context.springAccent.withValues(alpha: 0.55 - i * 0.15)))),
              Positioned(left: x + thumb / 2 + math.cos(a) * 19 - 4, top: h / 2 + math.sin(a) * 13 - 4, child: Container(width: 8,
                  height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: context.springAccent, boxShadow: [BoxShadow(color: context.springAccent.withValues(alpha: 0.8),
                  blurRadius: 8)]))),
            ]);
          },
        );
      case SpringToggleStyle.neonGlow:
        trackColor = const Color(0xFF070B16);
        trackBorder = Border.all(color: (on ? context.springPrimary : context.springSubInk).withValues(alpha: on ? 0.95 : 0.35), width: 1.6);
        trackChild = Stack(children: [
          if (on) Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(999),
              boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.65), blurRadius: 18, spreadRadius: 1)]))),
          Positioned(left: 10, right: 10, top: h / 2 - 1, child: AnimatedContainer(duration: const Duration(milliseconds: 420),
              height: 2, decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), color: (on ? context.springPrimary : context.springSubInk).withValues(alpha: on ? 0.85 : 0.25),
              boxShadow: on ? [BoxShadow(color: context.springPrimary.withValues(alpha: 0.9), blurRadius: 8)] : null))),
          AnimatedAlign(duration: const Duration(milliseconds: 520), curve: Curves.easeOutBack, alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(width: thumb, height: thumb, margin: const EdgeInsets.all(4), decoration: BoxDecoration(shape: BoxShape.circle,
              color: const Color(0xFF0B1220), border: Border.all(color: on ? context.springAccent : context.springSubInk,
              width: 2), boxShadow: on ? [BoxShadow(color: context.springAccent.withValues(alpha: 0.8), blurRadius: 12)] : null),
              child: Icon(Icons.bolt_rounded, size: 16, color: on ? context.springAccent : context.springSubInk))),
        ]);
      case SpringToggleStyle.skeuMetal:
        trackGradient = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: on ? [const Color(0xFF9AA7B8),
            const Color(0xFF5B6B82), const Color(0xFF8B99AD)] : [const Color(0xFFD7DEE8), const Color(0xFF9AA7B8),
            const Color(0xFFC4CEDC)]);
        trackBorder = Border.all(color: const Color(0xFF46536A).withValues(alpha: 0.6));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 640), curve: Curves.easeInOutCubicEmphasized,
          builder: (context, t, _) => Stack(children: [
            for (final dx in [7.0, w - 11.0]) Positioned(left: dx, top: h / 2 - 2, child: Container(width: 4, height: 4,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF46536A)))),
            Positioned(left: 4 + t * (w - thumb - 8), top: (h - thumb) / 2, child: Container(width: thumb, height: thumb,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(begin: Alignment.topLeft,
                end: Alignment.bottomRight, colors: [Color(0xFFF4F7FB), Color(0xFFB9C5D6), Color(0xFF7E8DA3)]),
                border: Border.all(color: const Color(0xFF46536A)), boxShadow: const [BoxShadow(color: Colors.black26,
                blurRadius: 5, offset: Offset(0, 2))]), child: Transform.rotate(angle: t * math.pi / 2, child: Center(child: Container(width: 16,
                height: 3, decoration: BoxDecoration(color: const Color(0xFF46536A), borderRadius: BorderRadius.circular(99))))))),
          ]),
        );
      case SpringToggleStyle.emojiFace:
        trackGradient = on ? const LinearGradient(colors: [Color(0xFFFFC53D), Color(0xFFFF8A3D)]) : null;
        trackColor = on ? null : context.springSurface;
        trackBorder = Border.all(color: on ? Colors.transparent : context.springSubInk.withValues(alpha: 0.25));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 600), curve: Curves.easeOutBack,
          builder: (context, t, _) { final tc = t.clamp(0.0, 1.0); final squash = math.sin(tc * math.pi) * 0.10;
              return Stack(children: [Positioned(left: 4 + tc * (w - thumb - 8), top: (h - thumb) / 2, child: Transform.scale(scaleX: 1 + squash,
              scaleY: 1 - squash, child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle,
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF3C2),
              Color(0xFFFFD766)]), border: Border.all(color: const Color(0xFFF5B921).withValues(alpha: 0.7)), boxShadow: const [BoxShadow(color: Colors.black26,
              blurRadius: 7, offset: Offset(0, 3))]), child: CustomPaint(painter: _FacePainter(tc)))))]); },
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
            final kh = thumb - math.sin(t * math.pi) * 5; return Stack(children: [Positioned(left: x, top: (h - kh) / 2,
                child: Container(width: kw, height: kh, decoration: BoxDecoration(borderRadius: BorderRadius.circular(999),
                gradient: context.springFlood, border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
                boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.40), blurRadius: 12, offset: const Offset(0,
                4))])))]);
          },
        );
      case SpringToggleStyle.checkMorph:
        trackColor = context.springSurface;
        trackBorder = Border.all(color: context.springSubInk.withValues(alpha: 0.25));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic,
          builder: (context, t, _) => Stack(children: [
            Positioned(left: 4, top: 4, bottom: 4, width: (w - 8) * t, child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(colors: [SpringColors.success.withValues(alpha: 0.18), SpringColors.success.withValues(alpha: 0.42)])))),
            Positioned(left: 4 + t * (w - thumb - 8), top: (h - thumb) / 2, child: Container(width: thumb, height: thumb,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white, boxShadow: [BoxShadow(color: Colors.black26,
                blurRadius: 6, offset: Offset(0, 2))]), child: CustomPaint(painter: _CheckMorphPainter(t)))),
          ]),
        );
      case SpringToggleStyle.auroraRing:
        trackColor = dark ? const Color(0xFF0B1026) : const Color(0xFFEFF2FF);
        trackBorder = Border.all(color: context.springPrimary.withValues(alpha: 0.3));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 750), curve: Curves.easeInOutCubic,
          builder: (context, t, _) => Stack(clipBehavior: Clip.none, children: [
            Positioned(left: 4 + t * (w - thumb - 8), top: (h - thumb) / 2, child: Transform.rotate(angle: t * math.pi * 2,
                child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle,
                gradient: const SweepGradient(colors: [Color(0xFF22D3EE), Color(0xFF818CF8), Color(0xFFF472B6),
                Color(0xFF34D399), Color(0xFF22D3EE)]), boxShadow: [BoxShadow(color: const Color(0xFF818CF8).withValues(alpha: 0.55),
                blurRadius: 14, offset: const Offset(0, 3))])))),
            Positioned(left: 4 + t * (w - thumb - 8) + 5, top: (h - thumb) / 2 + 5, child: Container(width: thumb - 10,
                height: thumb - 10, decoration: BoxDecoration(shape: BoxShape.circle, color: dark ? const Color(0xFF0B1026) : Colors.white))),
          ]),
        );
      case SpringToggleStyle.heartbeatPulse:
        trackColor = dark ? const Color(0xFF1A0E16) : const Color(0xFFFFF1F5);
        trackBorder = Border.all(color: const Color(0xFFF43F5E).withValues(alpha: on ? 0.7 : 0.3));
        trackChild = TweenAnimationBuilder<double>(
          tween: Tween(end: on ? 1 : 0), duration: const Duration(milliseconds: 800), curve: Curves.easeInOutCubic,
          builder: (context, t, _) => Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _EcgPainter(t))),
            Positioned(left: 4 + t * (w - thumb - 8), top: (h - thumb) / 2, child: Transform.scale(scale: 1 + math.sin(t * math.pi * 3) * 0.08,
                child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle,
                color: Colors.white, border: Border.all(color: const Color(0xFFF43F5E).withValues(alpha: on ? 0.55 : 0.2)),
                boxShadow: [BoxShadow(color: const Color(0xFFF43F5E).withValues(alpha: on ? 0.45 : 0.15), blurRadius: 12,
                offset: const Offset(0, 3))]), child: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 17, color: const Color(0xFFF43F5E))))),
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
                Positioned(left: end == 0 ? 6 : w - 12, top: h / 2 - 4, child: Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [Colors.white, (on == (end == 1) ? context.springPrimary : context.springSubInk)]),
                    boxShadow: on == (end == 1) ? [BoxShadow(color: context.springPrimary.withValues(alpha: 0.35 + approach * 0.55),
                    blurRadius: 6 + approach * 10, spreadRadius: approach * 2)] : null))),
              if (ringU > 0)
                Positioned(left: poleX - 6 - ringU * 16, top: h / 2 - 6 - ringU * 16, child: Container(width: 12 + ringU * 32,
                    height: 12 + ringU * 32, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: context.springAccent.withValues(alpha: (1 - ringU) * 0.85),
                    width: 2)))),
              Positioned(left: x, top: (h - thumb) / 2, child: Transform(alignment: dir > 0 ? Alignment.centerRight : Alignment.centerLeft,
                  transform: Matrix4.diagonal3Values(squashX, squashY, 1), child: Container(width: thumb, height: thumb,
                  decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topLeft,
                  end: Alignment.bottomRight, colors: [Colors.white.withValues(alpha: 0.95), context.springPrimary,
                  context.springDeep]), border: Border.all(color: Colors.white.withValues(alpha: 0.65)), boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.55),
                  blurRadius: 14, offset: const Offset(0, 4))]), child: const Icon(Icons.attractions_rounded, size: 16,
                  color: Colors.white)))),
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
              Positioned(left: 4 + travel * (w - thumb - 8) + shake, top: (h - thumb) / 2, child: Container(width: thumb,
                  height: thumb, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(begin: Alignment.topLeft,
                  end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFE2E8F0)]), boxShadow: const [BoxShadow(color: Colors.black26,
                  blurRadius: 8, offset: Offset(0, 3))]), child: CustomPaint(painter: _LockPainter(t)))),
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
              Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(999), child: CustomPaint(
                        painter: _ConfettiPainter(
                          burst,
                          on,
                          lite: _isLite(context),
                        ),
                      ))),
              Positioned(left: 4 + shown * (w - thumb - 8), top: (h - thumb) / 2, child: Transform.scale(scale: 1 + math.sin(t * math.pi) * 0.10,
                  child: Container(width: thumb, height: thumb, decoration: BoxDecoration(shape: BoxShape.circle,
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white,
                  Color(0xFFFFE9F3)]), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0,
                  3))]), child: Icon(Icons.celebration_rounded, size: 16, color: context.springPrimary)))),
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
  _ConfettiPainter(this.t, this.on, {this.lite = false});
  final double t;
  final bool on;

  /// Lite quality paints a third of the pieces.
  final bool lite;
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0.02 || t >= 0.99) return;
    // Keep every piece inside the pill track.
    canvas.clipRRect(RRect.fromRectAndRadius(
        Offset.zero & size, const Radius.circular(999)));
    final origin = Offset(on ? size.width - 19 : 19, size.height / 2);
    const colors = [Color(0xFFF43F5E), Color(0xFFF5B921), Color(0xFF22D3EE),
      Color(0xFF34D399), Color(0xFF818CF8), Color(0xFFF472B6)];
    for (var i = 0; i < (lite ? 9 : 26); i++) {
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
  bool shouldRepaint(_ConfettiPainter old) =>
      old.t != t || old.on != on || old.lite != lite;
}


