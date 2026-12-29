part of 'navigation.dart';

// ===========================================================================
// ===========================================================================
/// Segmented tabs with a draggable liquid lens and gradient flood.
class LiquidTabs extends StatefulWidget {
  const LiquidTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<LiquidTabs> createState() => _LiquidTabsState();
}

class _LiquidTabsState extends State<LiquidTabs> {
  double? _dragX;
  double _stretch = 1;

  void _select(int i) {
    if (i != widget.index) {
      SpringHaptics.selection();
      widget.onChanged(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, child: GlassBox(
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
                        ? _navDuration(context, const Duration(milliseconds: 460))
                        : Duration.zero,
                    curve: Curves.easeOutCubic,
                    left: left,
                    top: 0,
                    bottom: 0,
                    width: lensW,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: context.springFlood,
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
                  SpringDecorative(
                    child: Row(
                      children: [
                        for (var i = 0; i < widget.labels.length; i++)
                          Expanded(
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: _navDuration(
                                  context,
                                  const Duration(milliseconds: 220),
                                ),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: i == widget.index
                                      ? Colors.white
                                      : context.springSubInk
                                          .withValues(alpha: 0.65),
                                ),
                                child: Text(
                                  widget.labels[i],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Positioned.fill(
                    child: _navSlotRow(
                      labels: widget.labels,
                      index: widget.index,
                      onSelect: _select,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ));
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
    this.color,
    this.height,
    this.iconSize,
  });

  final List<NavItem> items; // 5 item recommended
  final int index;
  final ValueChanged<int> onChanged;
  final bool compact;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<LiquidGlassNavBar> createState() => _LiquidGlassNavBarState();
}

class _LiquidGlassNavBarState extends State<LiquidGlassNavBar>
    with SingleTickerProviderStateMixin {
  double? _dragX;
  double _stretch = 1;
  bool _travelling = false;
  bool _reduceMotion = false;

  // ONE controller drives centre, morph, icon shift/scale and label
  // opacity together during tap travel, so nothing can drift out of
  // sync and jerk. Position is in item units (0 = first item).
  late final AnimationController _ctrl;
  double _fromPos = 0;
  double _toPos = 0;
  double _fromMorph = 0;

  @override
  void initState() {
    super.initState();
    _fromPos = _toPos = widget.index.toDouble();
    // Unbounded spring controller: travel overshoots the target
    // slot slightly and settles like liquid, instead of easing
    // to a dead stop. The lens clamp keeps the overshoot inside
    // the bar at both ends.
    _ctrl = AnimationController.unbounded(vsync: this, value: 1)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _travelling = false);
        }
      });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  // Raw spring value 0 -> 1 with overshoot past 1 on settle.
  double get _eased => _ctrl.value;

  double get _currentPos =>
      _travelling ? _fromPos + (_toPos - _fromPos) * _eased : _toPos;

  double get _currentMorph {
    if (!_travelling) return _dragX != null ? 1 : 0;
    final e = _eased.clamp(0.0, 1.0);
    // Pill -> lens -> pill; from a drag (morph 1) it simply shrinks.
    // Clamped so the spring overshoot cannot invert the morph.
    return (_fromMorph * (1 - e) +
            math.sin(e * math.pi) * (1 - _fromMorph))
        .clamp(0.0, 1.0);
  }

  void _startTravel(double toPos) {
    _fromPos = _currentPos;
    _fromMorph = _currentMorph;
    _toPos = toPos;
    if (_reduceMotion) {
      // Reduced motion: settle on the destination at once, with the
      // lens at rest shape, instead of springing across the bar.
      _ctrl.stop();
      _ctrl.value = 1;
      _travelling = false;
      return;
    }
    _travelling = true;
    // Carry the current velocity into the new spring so retargeting
    // mid-flight (fast taps, drag release) never jerks.
    _ctrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 260, damping: 24),
        0,
        1,
        _ctrl.velocity,
      ),
    );
  }

  @override
  void didUpdateWidget(LiquidGlassNavBar old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      if (_dragX == null) {
        _startTravel(widget.index.toDouble());
      } else {
        _toPos = widget.index.toDouble();
      }
    }
  }

  void _select(int i) {
    if (i != widget.index) {
      SpringHaptics.selection();
      widget.onChanged(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    _reduceMotion =
        context.springMotion.shouldReduceMotion(context);
    final height = widget.compact ? 60.0 : 68.0;
    final dark = context.springIsDark;
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: Padding(
      // Room for the sliding lens overflowing top/bottom.
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: LayoutBuilder(
          builder: (context, c) {
            const inset = 10.0;
            final slot = (c.maxWidth - inset * 2) / widget.items.length;
            double dragPos() => ((_dragX! - inset - slot / 2) / slot)
                .clamp(0.0, widget.items.length - 1.0);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) {
                final i = ((d.localPosition.dx - inset) / slot)
                    .floor()
                    .clamp(0, widget.items.length - 1);
                if (i == widget.index && _dragX == null) {
                  // Same-item tap: gentle glass pop on the same
                  // controller, no separate animations.
                  _startTravel(i.toDouble());
                }
                _select(i);
              },
              onHorizontalDragStart: (d) {
                _ctrl.stop();
                setState(() {
                  _travelling = false;
                  _dragX = d.localPosition.dx
                      .clamp(inset + slot / 2, c.maxWidth - inset - slot / 2);
                });
              },
              onHorizontalDragUpdate: (d) {
                setState(() {
                  _dragX = d.localPosition.dx
                      .clamp(inset + slot / 2, c.maxWidth - inset - slot / 2);
                  final target =
                      1 + math.min(d.delta.dx.abs() * 0.012, 0.10);
                  _stretch = _stretch * 0.6 + target * 0.4;
                });
                _select(((d.localPosition.dx - inset) / slot)
                    .floor()
                    .clamp(0, widget.items.length - 1));
              },
              onHorizontalDragEnd: (details) {
                final from = _dragX == null ? _toPos : dragPos();
                setState(() {
                  _dragX = null;
                  _stretch = 1;
                });
                // Settle from the finger position on the same
                // controller/morph, so release has no snap.
                _fromPos = from;
                _fromMorph = 1;
                _toPos = widget.index.toDouble();
                if (_reduceMotion) {
                  _ctrl.stop();
                  _ctrl.value = 1;
                  _travelling = false;
                  return;
                }
                _travelling = true;
                // Throw velocity: finger speed converted into
                // spring units, so a flick overshoots and settles
                // while a slow release just glides home.
                final distance = (_toPos - _fromPos) * slot;
                final throwVelocity = distance.abs() > 1
                    ? (details.velocity.pixelsPerSecond.dx / distance)
                        .clamp(-6.0, 6.0)
                    : 0.0;
                _ctrl.animateWith(
                  SpringSimulation(
                    const SpringDescription(
                      mass: 1,
                      stiffness: 260,
                      damping: 24,
                    ),
                    0,
                    1,
                    throwVelocity,
                  ),
                );
              },
              onHorizontalDragCancel: () => setState(() {
                _dragX = null;
                _stretch = 1;
              }),
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (context, _) {
                  final pos = _dragX != null ? dragPos() : _currentPos;
                  final t = _currentMorph;
                  final centre = inset + pos * slot + slot / 2;
                  // The travelling lens is wider than a slot, so at
                  // the first/last item its centre must clamp inside
                  // the bar (6px margin) or it overflows the bar
                  // ends. Width itself is capped for narrow bars so
                  // the clamp range can never invert.
                  // Anisotropic stretch: drag delta while held,
                  // spring velocity while travelling — the oval
                  // elongates along its travel and thins across
                  // it, then relaxes round on settle.
                  final travelStretch = _travelling
                      ? 1 +
                          ((_toPos - _fromPos).abs() *
                                  _ctrl.velocity.abs() *
                                  0.055)
                              .clamp(0.0, 0.20)
                      : 1.0;
                  final stretch = math.max(_stretch, travelStretch);
                  final w = math.min(
                    (slot * 1.25) * (1 - t) +
                        (slot * 1.62 * stretch) * t,
                    math.max(c.maxWidth - 12, 0.0),
                  );
                  final h = ((height - 16) * (1 - t) + (height + 8) * t) *
                      (1 - 0.10 * (stretch - 1) * t);
                  final left =
                      (centre - w / 2).clamp(6.0, c.maxWidth - w - 6);
                  final lensCentre = left + w / 2;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Bar: white in light, smoked #2C2C2E in dark.
                      // Exact package glass bar (blur 24, shine
                      // border, radial glow); lens/icons above it.
                      Positioned.fill(
                        child: SpringLiquidGlass(
                          radius: height / 2,
                          frost: 0.45,
                          child: const SizedBox.expand(),
                        ),
                      ),
                      // Pill/lens BELOW icons, driven by the same
                      // controller value as everything else.
                      Positioned(
                        left: left,
                        top: (height - h) / 2,
                        width: w,
                        height: h,
                        child: _GlassLens(
                          dark: dark,
                          t: t,
                          barRect: Rect.fromLTWH(
                            -left,
                            -(height - h) / 2,
                            c.maxWidth,
                            height,
                          ),
                        ),
                      ),
                      // Icons ABOVE pill/lens. Shift, scale and
                      // label opacity all derive from the same
                      // animated position/morph: no AnimatedSlide,
                      // AnimatedScale or AnimatedOpacity competing.
                      SpringDecorative(
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: inset),
                          child: Row(
                            children: [
                              for (var i = 0; i < widget.items.length; i++)
                                Expanded(
                                  child: Center(
                                    child: Builder(builder: (context) {
                                      final iconCentre =
                                          inset + i * slot + slot / 2;
                                      final prox =
                                          (1 - (pos - i).abs()).clamp(0.0, 1.0);
                                      // Shift toward the actual
                                      // (clamped) lens centre, not the
                                      // resting pill centre: at the
                                      // bar ends the lens sits inward
                                      // of the slot, and the icon must
                                      // stay centred in it while
                                      // travelling, not only at rest.
                                      final shift =
                                          (lensCentre - iconCentre) * prox;
                                      return Transform.translate(
                                        offset: Offset(shift, 0),
                                        child: Transform.scale(
                                          scale: 1 + 0.25 * prox * t,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                widget.items[i].icon,
                                                size: (widget.iconSize ?? 24),
                                                color: dark
                                                    ? Colors.white
                                                    : Colors.black,
                                              ),
                                              const SizedBox(height: 2),
                                              Opacity(
                                                opacity: 0.15 + 0.85 * prox,
                                                child: Text(
                                                  widget.items[i].label,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: dark
                                                        ? Colors.white
                                                        : Colors.black,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      // Badges above the lens.
                      for (var i = 0; i < widget.items.length; i++)
                        if (widget.items[i].badge > 0)
                          Positioned(
                            left: inset + i * slot + slot / 2 + 9,
                            top: 6,
                            child: SpringDecorative(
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
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: SpringColors.navy,
                                  ),
                                ),
                              ),
                            ),
                            ),
                          ),
                      // Accessible slots over the visual destinations:
                      // focus/semantics only, no gesture recognizers,
                      // so tap/drag and the lens clamp are untouched.
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: inset,
                          ),
                          child: _navItemSlotRow(
                            items: widget.items,
                            index: widget.index,
                            onSelect: _select,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    ));
  }
}

/// Selection pill/lens: at rest (t=0) a clear glass pill inside the bar;
/// while sliding (t=1) a clean clear glass oval — plain thin rim only.
class _GlassLens extends StatelessWidget {
  const _GlassLens({
    required this.dark,
    required this.t,
    required this.barRect,
  });

  final bool dark;
  final double t;

  /// The bar in lens-local coordinates, for the shader merge.
  final Rect barRect;

  @override
  Widget build(BuildContext context) {
    if (t <= 0.02) {
      // Resting pill: clear glass oval, never a black fill — a
      // translucent light wash with a thin rim, so the selected
      // icon and label read through it exactly as they do under
      // the travelling lens.
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? [
                    Colors.white.withValues(alpha: 0.20),
                    Colors.white.withValues(alpha: 0.10),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.65),
                    Colors.white.withValues(alpha: 0.35),
                  ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: dark ? 0.30 : 0.70),
          ),
        ),
      );
    }
    // Travelling lens: real refraction, wide oval, icon visible
    // through it, and the field melts into the bar (merge) so
    // the lens necks into the glass instead of floating on it.
    return SpringLiquidGlass(
      radius: 999,
      refraction: 0.6 + 0.9 * t,
      frost: 0.12,
      shadow: false,
      tint: Colors.white.withValues(alpha: 0.05 * t),
      mergeRect: barRect,
      mergeRadius: barRect.height / 2,
      mergeStrength: t,
      child: const SizedBox.expand(),
    );
  }
}

