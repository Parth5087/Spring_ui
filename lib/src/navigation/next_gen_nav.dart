part of 'navigation.dart';

// ---------------------------------------------------------------------------
// Next-generation navigation: nine mechanically distinct reel designs.
// Each style has its own geometry, material and travelling indicator; they
// deliberately share only selection physics (one animated position), never
// a common pill-and-row rendering.
// ---------------------------------------------------------------------------

/// The nine next-generation navigation designs.
enum NextGenNavStyle {
  /// Detached floating bar; a liquid droplet stretches between destinations.
  liquidFloating,

  /// macOS-style dock; icons magnify and lift by finger proximity.
  magneticDock,

  /// Clear glass capsule with a wide oval lens travelling inside it.
  glassCapsule,

  /// Segmented track; the selected segment physically widens.
  segmentedDynamic,

  /// Destinations sit on an arc; a satellite orbits the selected icon.
  orbitNavigation,

  /// Angular black console with neon brackets, scanlines and mono labels.
  cyberNeon,

  /// Organic metaball blob that stretches, necks and merges as it travels.
  morphingBlob,

  /// Palette-deep bar; a glowing wave indicator travels under selection.
  waveIndicator,

  /// Stacked cards; the selected card lifts and tilts above the deck.
  layeredCard,

  /// Hairline luxury bar; a palette rule and letterspaced label mark selection.
  minimalLuxury,

  /// Liquid glass bar; a clear-glass ball with a palette rim squashes,
  /// hops in an arc between destinations and squashes again as it lands.
  /// The selected icon stays sharp and visible on the glass.
  hop,

  /// Liquid glass bar with a melting notch: the notch shallows and the
  /// raised clear-glass disc (palette rim, icon visible on the glass)
  /// sinks while travelling, then both rise at the destination.
  liquidNotch,

  // Backwards-compatible aliases for the first next-gen release.
  @Deprecated('Use liquidFloating')
  auroraDock,
  @Deprecated('Use cyberNeon')
  neonRail,
  @Deprecated('Use morphingBlob')
  bubblePop,
  @Deprecated('Use liquidFloating')
  waveRider,
  @Deprecated('Use orbitNavigation')
  orbitRing,
  @Deprecated('Use glassCapsule')
  prismBar,
  @Deprecated('Use morphingBlob')
  jellyBar,
  @Deprecated('Use minimalLuxury')
  haloBar,
}

/// Premium next-generation bottom navigation.
///
/// Tap or slide across the bar: one spring-driven position feeds every
/// style, so the indicator stretches while travelling and settles exactly
/// on the destination with no end pause. Every design follows the
/// active palette (primary, deep and accent); [color] overrides it
/// for this bar only, so a developer can use any colour they like.
class NextGenNavBar extends StatefulWidget {
  const NextGenNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.style = NextGenNavStyle.liquidFloating,
    this.color,
    this.height,
    this.iconSize,
  });

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onChanged;
  final NextGenNavStyle style;

  /// Colour override for this bar; null uses the active palette.
  final Color? color;

  /// Stage height override; null keeps each design's own height.
  final double? height;

  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<NextGenNavBar> createState() => _NextGenNavBarState();
}

class _NextGenNavBarState extends State<NextGenNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _travel;
  late double _from;
  late double _to;
  double? _dragPos;
  bool _dragging = false;
  bool _reduceMotion = false;

  Duration _travelDuration = const Duration(milliseconds: 460);

  NextGenNavStyle get _style {
    switch (widget.style) {
      case NextGenNavStyle.auroraDock:
      case NextGenNavStyle.waveRider:
        return NextGenNavStyle.liquidFloating;
      case NextGenNavStyle.neonRail:
        return NextGenNavStyle.cyberNeon;
      case NextGenNavStyle.bubblePop:
      case NextGenNavStyle.jellyBar:
        return NextGenNavStyle.morphingBlob;
      case NextGenNavStyle.orbitRing:
        return NextGenNavStyle.orbitNavigation;
      case NextGenNavStyle.prismBar:
        return NextGenNavStyle.glassCapsule;
      case NextGenNavStyle.haloBar:
        return NextGenNavStyle.minimalLuxury;
      default:
        return widget.style;
    }
  }

  double get _pos {
    if (_dragPos != null) return _dragPos!;
    final t = Curves.easeOutCubic.transform(_travel.value);
    return _from + (_to - _from) * t;
  }

  /// 0 at rest, peaks mid-travel: drives stretch/neck/glow in every style.
  double get _motion {
    if (_dragging) return 0.55;
    return math.sin(Curves.easeOutCubic.transform(_travel.value) * math.pi) *
        (_from == _to ? 0 : 1);
  }

  @override
  void initState() {
    super.initState();
    _from = widget.index.toDouble();
    _to = widget.index.toDouble();
    _travel = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
      value: 1,
    )..addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(NextGenNavBar old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index && !_dragging) {
      _from = _pos;
      _to = widget.index.toDouble();
      if (_reduceMotion) {
        _travel.value = 1;
      } else {
        _travel.duration = _travelDuration;
        _travel.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _travel.dispose();
    super.dispose();
  }

  void _select(int i) {
    if (i != widget.index) {
      SpringHaptics.selection();
      widget.onChanged(i);
    }
  }

  double get _stageHeight {
    if (widget.height != null) return widget.height!;
    switch (_style) {
      case NextGenNavStyle.magneticDock:
        return 96;
      case NextGenNavStyle.orbitNavigation:
        return 104;
      case NextGenNavStyle.layeredCard:
        return 92;
      case NextGenNavStyle.minimalLuxury:
        return 64;
      case NextGenNavStyle.hop:
        return 104;
      case NextGenNavStyle.liquidNotch:
        return 100;
      default:
        return 84;
    }
  }

  @override
  Widget build(BuildContext context) {
    _reduceMotion =
        context.springMotion.shouldReduceMotion(context);
    _travelDuration = _navDuration(
      context,
      Duration(
        milliseconds: _style == NextGenNavStyle.hop ? 640 : 460,
      ),
    );
    return springCustomize(
      color: widget.color,
      iconSize: widget.iconSize,
      child: LayoutBuilder(
        builder: (context, c) {
          final width = c.maxWidth;
          final slot = width / widget.items.length;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _select(
              (d.localPosition.dx / slot)
                  .floor()
                  .clamp(0, widget.items.length - 1),
            ),
            onHorizontalDragStart: (d) => setState(() {
              _dragging = true;
              _dragPos = (d.localPosition.dx / slot - 0.5)
                  .clamp(0.0, widget.items.length - 1.0);
            }),
            onHorizontalDragUpdate: (d) {
              setState(() {
                _dragPos = (d.localPosition.dx / slot - 0.5)
                    .clamp(0.0, widget.items.length - 1.0);
              });
              _select(
                (d.localPosition.dx / slot)
                    .floor()
                    .clamp(0, widget.items.length - 1),
              );
            },
            onHorizontalDragEnd: (_) => setState(() {
              _from = _dragPos ?? widget.index.toDouble();
              _to = widget.index.toDouble();
              _dragPos = null;
              _dragging = false;
              if (_reduceMotion) {
                _travel.value = 1;
              } else {
                _travel.duration = _travelDuration;
                _travel.forward(from: 0);
              }
            }),
            onHorizontalDragCancel: () => setState(() {
              _dragPos = null;
              _dragging = false;
            }),
            child: SizedBox(
              height: _stageHeight,
              width: width,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  SpringDecorative(
                    child: _buildStyle(context, width, slot),
                  ),
                  Positioned.fill(
                    child: _navItemSlotRow(
                      items: widget.items,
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
    );
  }

  double _centre(double slot, [double? pos]) => slot * ((pos ?? _pos) + 0.5);

  double _near(int i) =>
      (1 - (_pos - i).abs()).clamp(0.0, 1.0).toDouble();

  Widget _icon(
    BuildContext context,
    int i, {
    required Color color,
    double size = 24,
    double lift = 0,
    double scale = 1,
  }) {
    final item = widget.items[i];
    return Transform.translate(
      offset: Offset(0, -lift),
      child: Transform.scale(
        scale: scale,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(item.icon, size: size, color: color),
            if (item.badge > 0)
              Positioned(
                right: -9,
                top: -7,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: context.springAccent,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${item.badge}',
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStyle(BuildContext context, double width, double slot) {
    switch (_style) {
      case NextGenNavStyle.liquidFloating:
        return _liquidFloating(context, width, slot);
      case NextGenNavStyle.magneticDock:
        return _magneticDock(context, width, slot);
      case NextGenNavStyle.glassCapsule:
        return _glassCapsule(context, width, slot);
      case NextGenNavStyle.segmentedDynamic:
        return _segmentedDynamic(context, width, slot);
      case NextGenNavStyle.orbitNavigation:
        return _orbit(context, width, slot);
      case NextGenNavStyle.cyberNeon:
        return _cyberNeon(context, width, slot);
      case NextGenNavStyle.morphingBlob:
        return _morphingBlob(context, width, slot);
      case NextGenNavStyle.waveIndicator:
        return _waveIndicator(context, width, slot);
      case NextGenNavStyle.layeredCard:
        return _layeredCard(context, width, slot);
      case NextGenNavStyle.minimalLuxury:
        return _minimalLuxury(context, width, slot);
      case NextGenNavStyle.hop:
        return _hop(context, width, slot);
      case NextGenNavStyle.liquidNotch:
        return _liquidNotch(context, width, slot);
      default:
        return _liquidFloating(context, width, slot);
    }
  }

  // 19 — Liquid Floating: detached bar, droplet stretches between icons.
  Widget _liquidFloating(BuildContext context, double width, double slot) {
    final dark = context.springIsDark;
    final centre = _centre(slot);
    final dropW = slot * (0.84 + _motion * 0.18);
    final dropLeft = (centre - dropW / 2).clamp(18.0, width - dropW - 18);
    final dropCentre = dropLeft + dropW / 2;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 14,
          right: 14,
          top: 12,
          height: 62,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark
                    ? Color.lerp(context.springDeep, Colors.black, 0.55)!
                    : Colors.white,
              borderRadius: BorderRadius.circular(31),
              border: Border.all(
                color: dark
                    ? Colors.white.withValues(alpha: 0.14)
                    : context.springDeep.withValues(alpha: 0.10),
              ),
              boxShadow: [
                BoxShadow(
                  color: context.springDeep.withValues(alpha: dark ? 0.45 : 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: dropLeft,
          top: 18 - _motion * 3,
          width: dropW,
          height: 50 + _motion * 6,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: context.springFlood,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
        for (var i = 0; i < widget.items.length; i++)
          Positioned(
            left: slot * i,
            top: 12,
            width: slot,
            height: 62,
            child: Transform.translate(
              offset: Offset(
                (dropCentre - _centre(slot, i.toDouble())) * _near(i),
                0,
              ),
              child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _icon(
                  context,
                  i,
                  color: _near(i) > 0.45
                      ? Colors.white
                      : dark
                          ? Colors.white.withValues(alpha: 0.55)
                          : context.springDeep.withValues(alpha: 0.45),
                  lift: _near(i) * 3,
                  scale: 1 + _near(i) * 0.12,
                ),
                SizedBox(
                  height: 13 * _near(i),
                  child: Opacity(
                    opacity: _near(i),
                    child: Text(
                      widget.items[i].label,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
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

  // 20 — Magnetic Dock: proximity magnification over a reflective floor.
  Widget _magneticDock(BuildContext context, double width, double slot) {
    final dark = context.springIsDark;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 10,
          right: 10,
          bottom: 8,
          height: 58,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: dark ? 0.22 : 0.8),
              ),
            ),
          ),
        ),
        Positioned(
          left: 22,
          right: 22,
          bottom: 2,
          height: 3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  context.springDeep.withValues(alpha: 0),
                  context.springDeep.withValues(alpha: 0.55),
                  context.springDeep.withValues(alpha: 0),
                ],
              ),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        for (var i = 0; i < widget.items.length; i++)
          Builder(
            builder: (context) {
              final distance = (_pos - i).abs();
              final pull = math.exp(-distance * distance * 1.15);
              final size = 42 + pull * 26;
              return Positioned(
                left: _centre(slot, i.toDouble()) - size / 2,
                bottom: 16 + pull * 14,
                width: size,
                height: size,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (pull > 0.72)
                      Container(
                        margin: const EdgeInsets.only(bottom: 3),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: dark ? Colors.white : context.springDeep,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          widget.items[i].label,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: dark ? Colors.black : Colors.white,
                          ),
                        ),
                      ),
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: pull > 0.45 ? context.springFlood : null,
                          color: pull > 0.45
                              ? null
                              : dark
                                  ? Colors.white.withValues(alpha: 0.10)
                                  : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white
                                .withValues(alpha: dark ? 0.20 : 0.75),
                          ),
                        ),
                        child: Center(
                          child: _icon(
                            context,
                            i,
                            color: pull > 0.45
                                ? Colors.white
                                : dark
                                    ? Colors.white.withValues(alpha: 0.60)
                                    : context.springDeep
                                        .withValues(alpha: 0.45),
                            size: 21 + pull * 7,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 4 + pull * 8,
                      height: 4,
                      decoration: BoxDecoration(
                        color: (dark
                                ? context.springPrimary
                                : context.springDeep)
                            .withValues(alpha: 0.25 + pull * 0.75),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  // 21 — Glass Capsule: clear capsule, wide oval lens, icons above lens.
  Widget _glassCapsule(BuildContext context, double width, double slot) {
    final dark = context.springIsDark;
    final centre = _centre(slot);
    final lensW = slot * (0.94 + _motion * 0.14);
    final lensLeft = (centre - lensW / 2).clamp(13.0, width - lensW - 13);
    final lensCentre = lensLeft + lensW / 2;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 8,
          right: 8,
          top: 10,
          height: 64,
          child: GlassBox(
            radius: 999,
            child: const SizedBox.expand(),
          ),
        ),
        Positioned(
          left: lensLeft,
          top: 15 - _motion * 4,
          width: lensW,
          height: 54 + _motion * 8,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(
                sigmaX: switch (context.springQuality) {
                  SpringMotionQuality.premium => 6.0,
                  SpringMotionQuality.balanced => 4.0,
                  SpringMotionQuality.lite => 2.0,
                },
                sigmaY: switch (context.springQuality) {
                  SpringMotionQuality.premium => 6.0,
                  SpringMotionQuality.balanced => 4.0,
                  SpringMotionQuality.lite => 2.0,
                },
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: context.springFlood,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: context.springAccent
                        .withValues(alpha: dark ? 0.55 : 0.65),
                    width: 1.3,
                  ),
                ),
              ),
            ),
          ),
        ),
        for (var i = 0; i < widget.items.length; i++)
          Positioned(
            left: slot * i,
            top: 10,
            width: slot,
            height: 64,
            child: Transform.translate(
              offset: Offset(
                (lensCentre - _centre(slot, i.toDouble())) * _near(i),
                0,
              ),
              child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _icon(
                  context,
                  i,
                  color: _near(i) > 0.4
                      ? Colors.white
                      : dark
                          ? Colors.white.withValues(alpha: 0.55)
                          : context.springDeep.withValues(alpha: 0.45),
                  scale: 1 + _near(i) * 0.24,
                ),
                Opacity(
                  opacity: _near(i),
                  child: Text(
                    widget.items[i].label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: _near(i) > 0.4
                          ? Colors.white
                          : dark
                              ? Colors.white.withValues(alpha: 0.70)
                              : context.springDeep,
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

  // 22 — Segmented Dynamic: selected segment widens, dividers fade near it.
  Widget _segmentedDynamic(BuildContext context, double width, double slot) {
    final weights = [
      for (var i = 0; i < widget.items.length; i++) 1 + _near(i) * 1.05,
    ];
    final total = weights.reduce((a, b) => a + b);
    var cursor = 10.0;
    final widths = [
      for (final w in weights) (width - 20) * w / total,
    ];
    final lefts = <double>[];
    for (final w in widths) {
      lefts.add(cursor);
      cursor += w;
    }
    return Stack(
      children: [
        Positioned(
          left: 10,
          right: 10,
          top: 14,
          height: 56,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.springPrimary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: context.springDeep.withValues(alpha: 0.16),
              ),
            ),
          ),
        ),
        for (var i = 0; i < widget.items.length; i++)
          Positioned(
            left: lefts[i] + 4,
            top: 18,
            width: widths[i] - 8,
            height: 48,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: _near(i) > 0.35 ? context.springFlood : null,
                color: _near(i) > 0.35 ? null : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _icon(
                    context,
                    i,
                    color: _near(i) > 0.35
                        ? Colors.white
                        : context.springDeep.withValues(alpha: 0.45),
                    size: 22,
                  ),
                  if (_near(i) > 0.55) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        widget.items[i].label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        for (var i = 1; i < widget.items.length; i++)
          Positioned(
            left: lefts[i],
            top: 28,
            width: 1,
            height: 28,
            child: ColoredBox(
              color: context.springDeep.withValues(
                alpha: 0.28 *
                    (1 - math.max(_near(i), _near(i - 1))),
              ),
            ),
          ),
      ],
    );
  }

  // 23 — Orbit Navigation: arc of destinations, satellite orbits selection.
  Widget _orbit(BuildContext context, double width, double slot) {
    final centre = _centre(slot);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(
            painter: _NextGenArcPainter(
              color: context.springPrimary,
              progress: widget.items.length == 1
                  ? 1
                  : _pos / (widget.items.length - 1),
              satellite: _motion,
            ),
          )),
        ),
        Positioned(
          left: centre - 31,
          top: 18,
          width: 62,
          height: 62,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: context.springFlood,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.75),
                width: 2,
              ),
            ),
          ),
        ),
        for (var i = 0; i < widget.items.length; i++)
          Builder(
            builder: (context) {
              final t = widget.items.length == 1
                  ? 0.5
                  : i / (widget.items.length - 1);
              final arcY = 34 + math.sin(t * math.pi) * -14;
              final near = _near(i);
              return Positioned(
                left: _centre(slot, i.toDouble()) - 26,
                top: arcY - near * 8,
                width: 52,
                height: 66,
                child: Column(
                  children: [
                    _icon(
                      context,
                      i,
                      color: near > 0.45
                          ? Colors.white
                          : context.springDeep.withValues(alpha: 0.45),
                      scale: 1 + near * 0.28,
                    ),
                    const SizedBox(height: 3),
                    Opacity(
                      opacity: near,
                      child: Text(
                        widget.items[i].label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: context.springInk,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  // 24 — Cyber Neon: cut-corner console, brackets, scanlines, mono type.
  Widget _cyberNeon(BuildContext context, double width, double slot) {
    final neon = context.springAccent;
    final magenta = context.springPrimary;
    final centre = _centre(slot);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 8,
          right: 8,
          top: 12,
          height: 60,
          child: ClipPath(
            clipper: const _NextGenCutCornerClipper(14),
            child: RepaintBoundary(child: CustomPaint(
              painter: _NextGenScanlinePainter(
                line: context.springPrimary,
                grid: context.springAccent,
              ),
              child: ColoredBox(
                color: Color.lerp(context.springDeep, Colors.black, 0.78)!,
              ),
            )),
          ),
        ),
        Positioned(
          left: centre - slot * 0.42,
          top: 17,
          width: slot * 0.84,
          height: 50,
          child: RepaintBoundary(child: CustomPaint(
            painter: _NextGenBracketPainter(
              color: Color.lerp(neon, magenta, _motion) ?? neon,
              glow: 0.45 + _motion * 0.55,
            ),
          )),
        ),
        Positioned(
          left: 18,
          right: 18,
          bottom: 7,
          height: 2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [neon, magenta]),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        for (var i = 0; i < widget.items.length; i++)
          Positioned(
            left: slot * i,
            top: 12,
            width: slot,
            height: 60,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _icon(
                  context,
                  i,
                  color: _near(i) > 0.4
                      ? neon
                      : Colors.white.withValues(alpha: 0.42),
                  size: 22,
                  scale: 1 + _near(i) * 0.14,
                ),
                Text(
                  widget.items[i].label.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 8,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w700,
                    color: _near(i) > 0.4
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.38),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // 25 — Morphing Blob: painted metaball necks and merges while travelling.
  Widget _morphingBlob(BuildContext context, double width, double slot) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(
            painter: _NextGenBlobPainter(
              pos: _pos,
              count: widget.items.length,
              motion: _motion,
              gradient: context.springFlood,
              track: context.springPrimary.withValues(alpha: 0.10),
            ),
          )),
        ),
        for (var i = 0; i < widget.items.length; i++)
          Positioned(
            left: slot * i,
            top: 14,
            width: slot,
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _icon(
                  context,
                  i,
                  color: _near(i) > 0.42
                      ? Colors.white
                      : context.springDeep.withValues(alpha: 0.45),
                  lift: _near(i) * 4,
                  scale: 1 + _near(i) * 0.16,
                ),
                Opacity(
                  opacity: _near(i),
                  child: Text(
                    widget.items[i].label,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // 26 — Wave Indicator: palette-deep bar, glowing wave under selection.
  Widget _waveIndicator(BuildContext context, double width, double slot) {
    final centre = _centre(slot);
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(left: 10, right: 10, top: 14, height: 60,
        child: DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Color.lerp(context.springDeep, Colors.black, 0.55)!, context.springDeep]),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.springPrimary.withValues(alpha: 0.45)),
          boxShadow: [BoxShadow(color: context.springPrimary.withValues(alpha: 0.30), blurRadius: 18, offset: const Offset(0, 6))],
        ))),
      Positioned(left: centre - slot * 0.42, top: 52, width: slot * 0.84, height: 16,
        child: RepaintBoundary(child: CustomPaint(painter: _NextGenWavePainter(_motion, context.springPrimary, context.springAccent)))),
      for (var i = 0; i < widget.items.length; i++)
        Positioned(left: slot * i, top: 14, width: slot, height: 60,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            _icon(context, i, size: 21,
              color: _near(i) > 0.45 ? context.springAccent : Colors.white.withValues(alpha: 0.55),
              lift: _near(i) * 3, scale: 1 + _near(i) * 0.14),
            Text(widget.items[i].label, style: TextStyle(fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: _near(i) > 0.45 ? context.springAccent : Colors.white.withValues(alpha: 0.45))),
          ])),
    ]);
  }

  // 27 — Layered Card: deck of cards, selected lifts, tilts and comes front.
  Widget _layeredCard(BuildContext context, double width, double slot) {
    final dark = context.springIsDark;
    final order = List<int>.generate(widget.items.length, (i) => i)
      ..sort((a, b) => _near(a).compareTo(_near(b)));
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final i in order)
          Builder(
            builder: (context) {
              final near = _near(i);
              final cardW = slot * 0.94;
              return Positioned(
                left: _centre(slot, i.toDouble()) - cardW / 2,
                top: 22 - near * 13,
                width: cardW,
                height: 58,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0012)
                    ..rotateX(-0.10 * near)
                    ..rotateZ((i.isEven ? -1 : 1) * 0.035 * (1 - near)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: near > 0.42 ? context.springFlood : null,
                      color: near > 0.42
                          ? null
                          : dark
                              ? Color.lerp(
                                  context.springDeep, Colors.black, 0.50)!
                              : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(
                          alpha: dark ? 0.16 : 0.8,
                        ),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: 0.10 + near * 0.16),
                          blurRadius: 10 + near * 14,
                          offset: Offset(0, 5 + near * 7),
                        ),
                        BoxShadow(
                          color: context.springDeep
                              .withValues(alpha: near * 0.28),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _icon(
                          context,
                          i,
                          color: near > 0.42
                              ? Colors.white
                              : dark
                                  ? Colors.white.withValues(alpha: 0.60)
                                  : context.springDeep
                                      .withValues(alpha: 0.45),
                          size: 22,
                        ),
                        Opacity(
                          opacity: near,
                          child: Text(
                            widget.items[i].label,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        Positioned(
          left: 26,
          right: 26,
          bottom: 4,
          height: 5,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark
                  ? Colors.white.withValues(alpha: 0.14)
                  : context.springDeep.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
      ],
    );
  }

  // 28 — Minimal Luxury: hairlines, palette rule, letterspaced label.
  Widget _minimalLuxury(BuildContext context, double width, double slot) {
    final gold = context.springPrimary;
    final centre = _centre(slot);
    final ink = context.springInk;
    return Stack(
      children: [
        Positioned(
          left: 18,
          right: 18,
          top: 8,
          height: 1,
          child: ColoredBox(color: ink.withValues(alpha: 0.18)),
        ),
        Positioned(
          left: 18,
          right: 18,
          bottom: 8,
          height: 1,
          child: ColoredBox(color: ink.withValues(alpha: 0.18)),
        ),
        Positioned(
          left: centre - 17 - _motion * 10,
          bottom: 7,
          width: 34 + _motion * 20,
          height: 3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: context.springFlood,
              borderRadius: BorderRadius.all(Radius.circular(99)),
            ),
          ),
        ),
        Positioned(
          left: centre - 2.5,
          top: 5,
          width: 5,
          height: 5,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.springAccent,
              shape: BoxShape.circle,
            ),
          ),
        ),
        for (var i = 0; i < widget.items.length; i++)
          Positioned(
            left: slot * i,
            top: 8,
            width: slot,
            height: 48,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _icon(
                  context,
                  i,
                  color: _near(i) > 0.42
                      ? gold
                      : ink.withValues(alpha: 0.42),
                  size: 21,
                  lift: _near(i) * 2,
                ),
                const SizedBox(height: 2),
                Text(
                  widget.items[i].label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.w600,
                    color: _near(i) > 0.42
                        ? ink
                        : ink.withValues(alpha: 0.36),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // Premium clear-glass orb shared by the Hop ball (29) and the
  // Liquid Notch disc (30): real backdrop blur so the bar and label
  // show through, only a faint palette tint in the centre, a thin
  // palette rim with a bright inner hairline, and the selected icon
  // sharp and fully visible on the glass (never under a solid fill).
  Widget _glassOrb(
    BuildContext context, {
    required double size,
    required int index,
    required double iconSize,
  }) {
    final dark = context.springIsDark;
    final primary = context.springPrimary;
    final deep = context.springDeep;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Exact package glass orb: blur 24, shine border,
          // radial glow. Palette rim and icon stay above it.
          Positioned.fill(
            child: GlassBox(
              radius: size / 2,
              child: const SizedBox.expand(),
            ),
          ),
          // Thin palette rim, with a bright inner hairline inside it.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: primary.withValues(alpha: dark ? 0.95 : 0.85),
                  width: 1.4,
                ),
              ),
            ),
          ),
          Positioned(
            left: 1.8,
            top: 1.8,
            right: 1.8,
            bottom: 1.8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? 0.65 : 0.90),
                  width: 0.8,
                ),
              ),
            ),
          ),
          // Selected icon on top of the glass, palette coloured and
          // sharp; its badge can overflow the rim unclipped.
          Center(
            child: _icon(
              context,
              index,
              color: dark
                  ? Color.lerp(primary, Colors.white, 0.45)!
                  : deep,
              size: iconSize,
            ),
          ),
          if (widget.items[index].badge > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: context.springAccent,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Center(
                  child: Text(
                    '${widget.items[index].badge}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: context.springDeep,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 29 — Hop: glass bar, palette ball squashes, hops in an arc, lands.
  Widget _hop(BuildContext context, double width, double slot) {
    final dark = context.springIsDark;
    final centre = _centre(slot);
    final t = _travel.value;
    final travelling = _from != _to && t < 1 && !_dragging;
    final distance = (_to - _from).abs().clamp(1.0, 3.0).toDouble();
    var lift = 0.0;
    var squash = 0.0;
    var stretch = 0.0;
    if (_dragging) {
      lift = 10;
    } else if (travelling) {
      if (t < 0.12) {
        // Crouch before launch.
        squash = math.sin(math.pi * t / 0.12) * 0.22;
      } else if (t < 0.80) {
        // Airborne arc, body stretched tall.
        final phase = (t - 0.12) / 0.68;
        lift = math.sin(math.pi * phase) * (22 + distance * 5);
        stretch = math.sin(math.pi * phase) * 0.16;
      } else {
        // Landing squash, recovering to round.
        squash = math.sin(math.pi * (t - 0.80) / 0.20) * 0.26;
      }
    }
    final diameter = math.min(54.0, slot * 0.94);
    final scaleX = 1 + squash - stretch * 0.55;
    final scaleY = 1 - squash + stretch;
    // The squashed ball widens past its slot at the first/last tab, so
    // its centre eases inward just enough to keep the whole ball
    // inside the bar corners; at rest it sits exactly on the slot.
    final ballHalf = diameter / 2 * scaleX;
    final ballCentre = centre
        .clamp(ballHalf + 5, width - ballHalf - 5)
        .toDouble();
    final ballCentreY = 67 - lift;
    final dir = (_to - _from).sign;
    final ballIndex = _pos.round().clamp(0, widget.items.length - 1);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 38,
          height: 58,
          child: GlassBox(
            radius: 29,
            child: const SizedBox.expand(),
          ),
        ),
        // Soft shadow under the ball, shrinking as it rises.
        Positioned(
          left: (ballCentre - diameter * (0.42 - lift / 220))
              .clamp(6.0, width - diameter * (0.84 - lift / 110) - 6)
              .toDouble(),
          top: 88,
          width: diameter * (0.84 - lift / 110),
          height: 7,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.springDeep.withValues(
                alpha: (0.28 - lift / 180).clamp(0.06, 0.28).toDouble(),
              ),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        // Liquid droplets trailing behind the airborne ball.
        if (travelling && lift > 4)
          for (var d = 0; d < 2; d++)
            Positioned(
              left: (ballCentre -
                      dir * (diameter / 2 + 8 + d * 13) -
                      (5 - d * 1.5))
                  .clamp(4.0, width - (10 - d * 3) - 4)
                  .toDouble(),
              top: ballCentreY + 8 + d * 7,
              width: 10 - d * 3,
              height: 10 - d * 3,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.springPrimary.withValues(
                    alpha: 0.45 - d * 0.16,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ),
        for (var i = 0; i < widget.items.length; i++)
          Positioned(
            left: slot * i,
            top: 44,
            width: slot,
            height: 46,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Opacity(
                  opacity: (1 - _near(i)).clamp(0.0, 1.0).toDouble(),
                  child: _icon(
                    context,
                    i,
                    color: dark
                        ? Colors.white.withValues(alpha: 0.55)
                        : context.springDeep.withValues(alpha: 0.45),
                    size: 22,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.items[i].label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: _near(i) > 0.5
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: _near(i) > 0.5
                        ? context.springPrimary
                        : dark
                            ? Colors.white.withValues(alpha: 0.50)
                            : context.springDeep.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
        // The hopping clear-glass ball, icon visible on the glass.
        Positioned(
          left: ballCentre - diameter / 2,
          top: ballCentreY - diameter / 2,
          width: diameter,
          height: diameter,
          child: Transform.scale(
            scaleX: scaleX,
            scaleY: scaleY,
            alignment: Alignment.bottomCenter,
            child: _glassOrb(
              context,
              size: diameter,
              index: ballIndex,
              iconSize: 24,
            ),
          ),
        ),
      ],
    );
  }

  // 30 — Liquid Notch: notch melts flat while travelling, disc sinks,
  // then the notch deepens and the disc rises at the destination.
  Widget _liquidNotch(BuildContext context, double width, double slot) {
    final dark = context.springIsDark;
    final m = _motion;
    const barTop = 34.0;
    const barHeight = 60.0;
    final disc = math.min(48.0, slot * 0.86);
    // Disc stays centred on its slot; the clamp only keeps the whole
    // disc inside the bar at the first/last tab. The notch outline
    // itself melts into the corner radius (see _liquidNotchPath), so
    // no spike pokes out at the start/end corners.
    final centre = _centre(slot)
        .clamp(disc / 2 + 6, width - disc / 2 - 6)
        .toDouble();
    final notchHalf = 30 + m * 14;
    final depth = 23 * (1 - m) + 3;
    final discCentreY = barTop - 8 + m * 24;
    final discIndex = _pos.round().clamp(0, widget.items.length - 1);
    final clipper = _LiquidNotchClipper(
      centreX: centre,
      half: notchHalf,
      depth: depth,
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: barTop,
          height: barHeight,
          child: ClipPath(
            clipper: clipper,
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(
                sigmaX: switch (context.springQuality) {
                  SpringMotionQuality.premium => 24.0,
                  SpringMotionQuality.balanced => 16.0,
                  SpringMotionQuality.lite => 8.0,
                },
                sigmaY: switch (context.springQuality) {
                  SpringMotionQuality.premium => 24.0,
                  SpringMotionQuality.balanced => 16.0,
                  SpringMotionQuality.lite => 8.0,
                },
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: barTop,
          height: barHeight,
          child: RepaintBoundary(child: CustomPaint(
            painter: _LiquidNotchPainter(
              centreX: centre,
              half: notchHalf,
              depth: depth,
              // Liquid glass: bright top edge fading clearer below,
              // with a whisper of the palette in the glass.
              // Exact shine recipe values (GlassBox cannot clip
              // to the notch path, so the painter mirrors it).
              fillTop: Colors.white.withValues(alpha: dark ? 0.08 : 0.42),
              fillBottom: Colors.white.withValues(alpha: dark ? 0.08 : 0.42),
              rimTop: Colors.white.withValues(alpha: dark ? 0.45 : 0.95),
              rimBottom: Colors.white.withValues(alpha: dark ? 0.10 : 0.35),
            ),
          )),
        ),
        for (var i = 0; i < widget.items.length; i++)
          Positioned(
            left: slot * i,
            top: barTop + 8,
            width: slot,
            height: 46,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Opacity(
                  opacity: (1 - _near(i)).clamp(0.0, 1.0).toDouble(),
                  child: _icon(
                    context,
                    i,
                    color: dark
                        ? Colors.white.withValues(alpha: 0.55)
                        : context.springDeep.withValues(alpha: 0.45),
                    size: 22,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.items[i].label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: _near(i) > 0.5
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: _near(i) > 0.5
                        ? context.springPrimary
                        : dark
                            ? Colors.white.withValues(alpha: 0.50)
                            : context.springDeep.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
        // Raised clear-glass disc in the notch, icon visible on the glass.
        Positioned(
          left: centre - disc / 2,
          top: discCentreY - disc / 2,
          width: disc,
          height: disc,
          child: _glassOrb(
            context,
            size: disc,
            index: discIndex,
            iconSize: 23,
          ),
        ),
      ],
    );
  }
}

/// Bar outline with a concave liquid notch scooped from the top edge.
///
/// The top edge is one continuous liquid profile: at every x it is the
/// deeper of the corner rounding and the cosine notch scoop. When the
/// notch travels to the first/last tab it therefore melts smoothly
/// into the corner radius instead of crossing it and poking a sharp
/// spike out of the start/end corner.
Path _liquidNotchPath(Size size, double centreX, double half, double depth) {
  const radius = 28.0;
  final width = size.width;
  final height = size.height;
  final cx = centreX.clamp(24.0, width - 24).toDouble();

  double topY(double x) {
    // Corner rounding: 0 along the straight top, radius at the sides.
    var corner = 0.0;
    if (x < radius) {
      final dx = radius - x;
      corner = radius - math.sqrt(radius * radius - dx * dx);
    } else if (x > width - radius) {
      final dx = x - (width - radius);
      corner = radius - math.sqrt(radius * radius - dx * dx);
    }
    // Notch scoop: cosine dip, flat at the centre and at both lips.
    // Each side narrows near a bar end so the scoop never leaves it.
    final dx = x - cx;
    final side = dx < 0
        ? math.min(half, cx - 2)
        : math.min(half, width - cx - 2);
    var scoop = 0.0;
    if (side > 0 && dx.abs() < side) {
      scoop = depth * (0.5 + 0.5 * math.cos(math.pi * dx / side));
    }
    return math.max(corner, scoop);
  }

  final path = Path()..moveTo(0, topY(0));
  for (var x = 2.0; x < width; x += 2) {
    path.lineTo(x, topY(x));
  }
  path
    ..lineTo(width, topY(width))
    ..lineTo(width, height - radius)
    ..arcToPoint(
      Offset(width - radius, height),
      radius: const Radius.circular(radius),
    )
    ..lineTo(radius, height)
    ..arcToPoint(
      Offset(0, height - radius),
      radius: const Radius.circular(radius),
    )
    ..close();
  return path;
}

class _LiquidNotchClipper extends CustomClipper<Path> {
  const _LiquidNotchClipper({
    required this.centreX,
    required this.half,
    required this.depth,
  });

  final double centreX;
  final double half;
  final double depth;

  @override
  Path getClip(Size size) => _liquidNotchPath(size, centreX, half, depth);

  @override
  bool shouldReclip(_LiquidNotchClipper old) =>
      old.centreX != centreX || old.half != half || old.depth != depth;
}

class _LiquidNotchPainter extends CustomPainter {
  const _LiquidNotchPainter({
    required this.centreX,
    required this.half,
    required this.depth,
    required this.fillTop,
    required this.fillBottom,
    required this.rimTop,
    required this.rimBottom,
  });

  final double centreX;
  final double half;
  final double depth;
  final Color fillTop;
  final Color fillBottom;
  final Color rimTop;
  final Color rimBottom;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _liquidNotchPath(size, centreX, half, depth);
    final bounds = Offset.zero & size;
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [fillTop, fillBottom],
        ).createShader(bounds),
    );
    // Radial inner glow from the top-left, as in GlassBox.
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.6, -0.8),
          radius: 1.2,
          colors: [
            Colors.white.withValues(alpha: 0.25),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(bounds),
    );
    canvas.restore();
    // Inner specular: a brighter rim just inside the edge, clipped to
    // the glass so the light reads as caught in the material.
    canvas.save();
    canvas.clipPath(path);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            rimTop.withValues(alpha: 0.34),
            rimBottom.withValues(alpha: 0),
          ],
        ).createShader(bounds)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [rimTop, rimBottom],
        ).createShader(bounds)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LiquidNotchPainter old) =>
      old.centreX != centreX ||
      old.half != half ||
      old.depth != depth ||
      old.fillTop != fillTop ||
      old.fillBottom != fillBottom ||
      old.rimTop != rimTop ||
      old.rimBottom != rimBottom;
}

class _NextGenWavePainter extends CustomPainter {
  const _NextGenWavePainter(this.motion, this.primary, this.accent);
  final double motion;
  final Color primary;
  final Color accent;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, size.height * 0.7);
    for (var x = 0.0; x <= size.width; x += 2) {
      final t = x / size.width;
      path.lineTo(x, size.height * 0.7 - math.sin(t * math.pi) * (7 + motion * 5));
    }
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 3
      ..strokeCap = StrokeCap.round..color = primary
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 2
      ..strokeCap = StrokeCap.round..color = accent);
  }
  @override
  bool shouldRepaint(_NextGenWavePainter old) =>
      old.motion != motion || old.primary != primary || old.accent != accent;
}

class _NextGenArcPainter extends CustomPainter {
  const _NextGenArcPainter({
    required this.color,
    required this.progress,
    required this.satellite,
  });

  final Color color;
  final double progress;
  final double satellite;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(24, 2, size.width - 48, 92);
    final track = Paint()
      ..color = color.withValues(alpha: 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, track);
    final active = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      math.pi,
      math.pi * progress.clamp(0.0, 1.0),
      false,
      active,
    );
    final angle = math.pi + math.pi * progress.clamp(0.0, 1.0);
    final centre = Offset(
      rect.center.dx + math.cos(angle) * rect.width / 2,
      rect.center.dy + math.sin(angle) * rect.height / 2,
    );
    for (var i = 0; i < 3; i++) {
      final a = angle + i * 2.1 + satellite * 1.4;
      final p = centre + Offset(math.cos(a) * 38, math.sin(a) * 34);
      canvas.drawCircle(
        p,
        3.2 - i * 0.7,
        Paint()..color = color.withValues(alpha: 0.85 - i * 0.22),
      );
    }
    canvas.drawCircle(
      centre,
      5,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_NextGenArcPainter old) =>
      old.color != color ||
      old.progress != progress ||
      old.satellite != satellite;
}

class _NextGenCutCornerClipper extends CustomClipper<Path> {
  const _NextGenCutCornerClipper(this.cut);
  final double cut;

  @override
  Path getClip(Size size) => Path()
    ..moveTo(cut, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height - cut)
    ..lineTo(size.width - cut, size.height)
    ..lineTo(0, size.height)
    ..lineTo(0, cut)
    ..close();

  @override
  bool shouldReclip(_NextGenCutCornerClipper old) => old.cut != cut;
}

class _NextGenScanlinePainter extends CustomPainter {
  const _NextGenScanlinePainter({required this.line, required this.grid});

  final Color line;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = line.withValues(alpha: 0.16)
      ..strokeWidth = 1;
    for (var y = 6.0; y < size.height; y += 7) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    final gridPaint = Paint()
      ..color = grid.withValues(alpha: 0.10)
      ..strokeWidth = 1;
    for (var x = 18.0; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
  }

  @override
  bool shouldRepaint(_NextGenScanlinePainter old) =>
      old.line != line || old.grid != grid;
}

class _NextGenBracketPainter extends CustomPainter {
  const _NextGenBracketPainter({required this.color, required this.glow});

  final Color color;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.square;
    final blur = Paint()
      ..color = color.withValues(alpha: 0.45 * glow)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 7);
    const arm = 13.0;
    final corners = <List<Offset>>[
      [const Offset(0, arm), Offset.zero, const Offset(arm, 0)],
      [
        Offset(size.width - arm, 0),
        Offset(size.width, 0),
        Offset(size.width, arm),
      ],
      [
        Offset(size.width, size.height - arm),
        Offset(size.width, size.height),
        Offset(size.width - arm, size.height),
      ],
      [
        Offset(arm, size.height),
        Offset(0, size.height),
        Offset(0, size.height - arm),
      ],
    ];
    for (final corner in corners) {
      final path = Path()
        ..moveTo(corner[0].dx, corner[0].dy)
        ..lineTo(corner[1].dx, corner[1].dy)
        ..lineTo(corner[2].dx, corner[2].dy);
      canvas.drawPath(path, blur);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_NextGenBracketPainter old) =>
      old.color != color || old.glow != glow;
}

class _NextGenBlobPainter extends CustomPainter {
  const _NextGenBlobPainter({
    required this.pos,
    required this.count,
    required this.motion,
    required this.gradient,
    required this.track,
  });

  final double pos;
  final int count;
  final double motion;
  final Gradient gradient;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / count;
    final centre = Offset(slot * (pos + 0.5), 42);
    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(12, 16, size.width - 24, 52),
      const Radius.circular(26),
    );
    canvas.drawRRect(trackRect, Paint()..color = track);

    final radiusX = slot * (0.43 + motion * 0.34);
    final radiusY = 27 + motion * 5;
    final rect = Rect.fromCenter(
      center: centre,
      width: radiusX * 2,
      height: radiusY * 2,
    );
    final paint = Paint()
      ..shader = gradient.createShader(rect);
    final path = Path();
    const points = 42;
    for (var i = 0; i <= points; i++) {
      final a = i / points * math.pi * 2;
      final wobble = 1 +
          math.sin(a * 3 + pos * 2.4) * 0.055 * (0.4 + motion) +
          math.cos(a * 5 - pos * 1.7) * 0.035;
      final p = Offset(
        centre.dx + math.cos(a) * radiusX * wobble,
        centre.dy + math.sin(a) * radiusY * wobble,
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);

    // Droplets detach at peak stretch, then are reabsorbed on landing.
    if (motion > 0.25) {
      for (var i = -1; i <= 1; i += 2) {
        final drop = Offset(
          centre.dx + i * (radiusX + 8 + motion * 10),
          centre.dy - 12 + motion * 8,
        );
        canvas.drawCircle(
          drop,
          3 + motion * 3,
          Paint()
            ..shader = gradient.createShader(
              Rect.fromCircle(center: drop, radius: 8),
            ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_NextGenBlobPainter old) =>
      old.pos != pos ||
      old.count != count ||
      old.motion != motion ||
      old.gradient != gradient ||
      old.track != track;
}

