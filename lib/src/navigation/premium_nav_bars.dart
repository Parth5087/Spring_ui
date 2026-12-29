part of 'navigation.dart';

// ===========================================================================
// Premium navigation bars (Dynamic Island, Orbit, Elastic Rope,
// Liquid Split, Particle Trail)
// ===========================================================================

BoxDecoration _premiumNavSurface(BuildContext context,
    {double radius = 24}) {
  return BoxDecoration(
    color: context.springOpaqueCard,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
        color: context.springPrimary
            .withValues(alpha: context.springIsDark ? 0.24 : 0.14)),
    boxShadow: [
      BoxShadow(
        color:
            context.springDeep.withValues(alpha: context.springIsDark ? 0.35 : 0.12),
        blurRadius: 22,
        offset: const Offset(0, 9),
      ),
    ],
  );
}

/// A Dynamic Island style navigation bar.
///
/// At rest it is a compact black island showing only the selected
/// destination. Tap or drag it and the island stretches elastically
/// into a full navigation bar, destinations staggering in. Choosing
/// one morphs it back into the island.
class DynamicIslandNavBar extends StatefulWidget {
  /// Creates a Dynamic Island navigation bar.
  const DynamicIslandNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.iconSize,
  });

  /// Destinations shown when the island expands.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is chosen.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<DynamicIslandNavBar> createState() => _DynamicIslandNavBarState();
}

class _DynamicIslandNavBarState extends State<DynamicIslandNavBar> {
  bool _expanded = false;

  void _select(int i) {
    if (i != widget.index) {
      SpringHaptics.selection();
      widget.onChanged(i);
    }
    setState(() => _expanded = false);
  }

  void _handleTap(double dx, double width) {
    if (!_expanded) {
      SpringHaptics.selection();
      setState(() => _expanded = true);
      return;
    }
    final slot = width / widget.items.length;
    final i = (dx / slot).floor().clamp(0, widget.items.length - 1);
    _select(i);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.items[widget.index];
    return springCustomize(color: widget.color, iconSize: widget.iconSize, child: LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: _expanded ? 1.0 : 0.0),
          duration: _navDuration(context, const Duration(milliseconds: 560)),
          curve: Curves.easeOutBack,
          builder: (context, rawT, child) {
            final t = rawT.clamp(0.0, 1.0);
            // Island fits icon + label (+ badge) snugly, height 52.
            final fitWidth = 96 +
                selected.label.length * 8.5 +
                (selected.badge > 0 ? 30 : 0);
            // Guard the clamp range on very narrow widths, where
            // 62% of the bar is below the 132 minimum.
            final maxIsland = math.min(196.0, maxWidth);
            final islandWidth = fitWidth.clamp(
              math.min(132.0, maxIsland),
              maxIsland,
            );
            final width = islandWidth + (maxWidth - islandWidth) * t;
            final height = 52 + 20 * t;
            return Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _handleTap(d.localPosition.dx, width),
                onHorizontalDragStart: (_) {
                  if (!_expanded) setState(() => _expanded = true);
                },
                child: Container(
                  width: width,
                  height: height,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B0B10),
                    borderRadius: BorderRadius.circular(height / 2),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: context.springIsDark ? 0.55 : 0.28),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Expanded destinations, staggering in.
                      Opacity(
                        opacity: t,
                        child: Row(
                          children: [
                            for (var i = 0; i < widget.items.length; i++)
                              Expanded(
                                child: _NavItemAccess(
                                  label: _navItemLabel(widget.items[i]),
                                  selected: i == widget.index,
                                  // Destinations are only reachable
                                  // while the island is expanded.
                                  hidden: !_expanded,
                                  onActivate: () => _select(i),
                                  onNext: () => _select(
                                    (i + 1)
                                        .clamp(0, widget.items.length - 1),
                                  ),
                                  onPrevious: () => _select(
                                    (i - 1)
                                        .clamp(0, widget.items.length - 1),
                                  ),
                                  canNext: i < widget.items.length - 1,
                                  canPrevious: i > 0,
                                  child: Builder(builder: (context) {
                                  final local = ((t - i * 0.07) / 0.55)
                                      .clamp(0.0, 1.0);
                                  final active = i == widget.index;
                                  return Opacity(
                                    opacity: local,
                                    child: Transform.translate(
                                      offset: Offset(0, 10 * (1 - local)),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Stack(
                                            clipBehavior: Clip.none,
                                            children: [
                                              AnimatedContainer(
                                                duration: _navDuration(
                                                  context,
                                                  const Duration(
                                                    milliseconds: 280,
                                                  ),
                                                ),
                                                padding:
                                                    const EdgeInsets.all(6),
                                                decoration: BoxDecoration(
                                                  color: active
                                                      ? context.springPrimary
                                                          .withValues(
                                                              alpha: 0.28)
                                                      : Colors.transparent,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                    widget.items[i].icon,
                                                    size: (widget.iconSize ?? 22),
                                                    color: active
                                                        ? Colors.white
                                                        : Colors.white
                                                            .withValues(
                                                                alpha: 0.62)),
                                              ),
                                              _navBadge(widget.items[i].badge),
                                            ],
                                          ),
                                            Text(widget.items[i].label,
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: active
                                                      ? Colors.white
                                                      : Colors.white
                                                          .withValues(
                                                              alpha: 0.55))),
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
                      // Collapsed island content: the expand control.
                      // Pointer still goes to the bar gesture; this
                      // carries focus/semantics only while collapsed.
                      IgnorePointer(
                        child: _NavItemAccess(
                          label: '${_navItemLabel(selected)}, '
                              'expand navigation',
                          selected: true,
                          hidden: _expanded,
                          onActivate: () {
                            SpringHaptics.selection();
                            setState(() => _expanded = true);
                          },
                          child: Opacity(
                          opacity: (1 - t * 1.6).clamp(0.0, 1.0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(selected.icon,
                                  size: (widget.iconSize ?? 21), color: context.springPrimary),
                              const SizedBox(width: 8),
                                Text(selected.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800)),
                              if (selected.badge > 0) ...[
                                const SizedBox(width: 7),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: SpringColors.danger,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text('${selected.badge}',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800)),
                                ),
                              ],
                              const SizedBox(width: 8),
                                Icon(Icons.unfold_more_rounded,
                                    size: (widget.iconSize ?? 16),
                                    color: Colors.white
                                        .withValues(alpha: 0.55)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ));
  }
}

/// An orbit navigation bar: destinations circle out around a centre
/// button.
///
/// Tap the centre button and the destinations swing out onto an
/// elliptical ring with rotation and scale stagger; the container
/// height animates only while open, so no empty space is reserved.
/// Tapping a destination selects it and collapses the orbit.
class OrbitNavBar extends StatefulWidget {
  /// Creates an orbit navigation bar.
  const OrbitNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.centerIcon = Icons.add_rounded,
    this.color,
    this.iconSize,
  });

  /// Destinations that orbit out around the centre button.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is chosen.
  final ValueChanged<int> onChanged;

  /// Icon shown in the centre button.
  final IconData centerIcon;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<OrbitNavBar> createState() => _OrbitNavBarState();
}

class _OrbitNavBarState extends State<OrbitNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 680));
  late final Animation<double> _curve =
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
  bool _open = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = _navDuration(
      context,
      const Duration(milliseconds: 680),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    SpringHaptics.selection();
    setState(() => _open = !_open);
    if (_open) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  void _select(int i) {
    if (i != widget.index) {
      SpringHaptics.selection();
      widget.onChanged(i);
    }
    setState(() => _open = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.items[widget.index];
    return springCustomize(color: widget.color, iconSize: widget.iconSize, child: AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        final t = _curve.value;
        final tc = t.clamp(0.0, 1.0);
        final height = 76 + 176 * tc;
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final centre = Offset(width / 2, height - 34);
            // Narrow widths shrink the orbit instead of pushing the
            // end destinations off the sides.
            final radiusX = math.min(130.0, math.max(0.0, width / 2 - 28));
            return SizedBox(
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Orbit ring.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(child: CustomPaint(
                          painter: _OrbitRingPainter(
                            centre: centre,
                            radiusX: radiusX * tc,
                          radiusY: 120 * tc,
                          color: context.springPrimary
                              .withValues(alpha: 0.28 * tc),
                        ),
                      )),
                    ),
                  ),
                  // Base bar with the current destination.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 68,
                    child: Container(
                      decoration: _premiumNavSurface(context, radius: 26),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: SpringDecorative(
                        child: Row(
                        children: [
                          Icon(selected.icon,
                              size: (widget.iconSize ?? 22), color: context.springPrimary),
                          const SizedBox(width: 8),
                          Text(selected.label,
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: context.springInk)),
                          const Spacer(),
                            Opacity(
                              opacity: 1 - tc,
                              child: Text('Tap + to orbit',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: context.springMutedIcon)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Orbiting destinations.
                  for (var i = 0; i < widget.items.length; i++)
                    Builder(builder: (context) {
                      final local =
                          ((t - i * 0.06) / 0.72).clamp(0.0, 1.0);
                      // Arc from -150deg to -30deg so end circles
                      // sit above the bar, never overlapping it.
                      final angle = widget.items.length == 1
                          ? -math.pi / 2
                          : -math.pi * 5 / 6 +
                              i *
                                  (math.pi * 2 / 3) /
                                  (widget.items.length - 1);
                      final pos = Offset(
                        centre.dx + math.cos(angle) * radiusX * local,
                        centre.dy + math.sin(angle) * 120 * local,
                      );
                      final active = i == widget.index;
                      return Positioned(
                        left: pos.dx - 26,
                        top: pos.dy - 26,
                        child: IgnorePointer(
                          ignoring: !_open,
                          child: Opacity(
                            opacity: local,
                            child: Transform.rotate(
                              angle: (1 - local) * -0.7,
                              child: Transform.scale(
                                scale: 0.4 + 0.6 * local,
                                child: _NavItemAccess(
                                  label: _navItemLabel(widget.items[i]),
                                  selected: i == widget.index,
                                  hidden: !_open,
                                  onActivate: () => _select(i),
                                  onNext: () {},
                                  onPrevious: () {},
                                  canNext: i < widget.items.length - 1,
                                  canPrevious: i > 0,
                                  child: GestureDetector(
                                    excludeFromSemantics: true,
                                    onTap: () => _select(i),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                          Container(
                                            width: 52,
                                            height: 52,
                                            decoration: BoxDecoration(
                                              gradient: active
                                                  ? context.springFlood
                                                  : null,
                                              color: active
                                                  ? null
                                                  : context.springOpaqueCard,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                  color: context.springPrimary
                                                      .withValues(
                                                          alpha: active
                                                              ? 0.0
                                                              : 0.30)),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: context.springDeep
                                                      .withValues(alpha: 0.22),
                                                  blurRadius: 16,
                                                  offset: const Offset(0, 7),
                                                ),
                                              ],
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(widget.items[i].icon,
                                                    size: (widget.iconSize ?? 21),
                                                    color: active
                                                        ? Colors.white
                                                        : context.springInk),
                                                  Text(widget.items[i].label,
                                                      maxLines: 1,
                                                      overflow: TextOverflow
                                                          .ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 8.5,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: active
                                                            ? Colors.white
                                                            : context
                                                                .springMutedIcon)),
                                              ],
                                            ),
                                          ),
                                            _navBadge(
                                                widget.items[i].badge),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  // Centre button.
                  Positioned(
                    left: centre.dx - 30,
                    top: centre.dy - 30,
                    child: _NavItemAccess(
                      label: _open
                          ? 'Close destinations'
                          : 'Open destinations',
                      selected: _open,
                      onActivate: _toggle,
                      child: PressScale(
                        haptic: false,
                        onTap: _toggle,
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: context.springFlood,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35)),
                          boxShadow: [
                            BoxShadow(
                              color: context.springPrimary
                                  .withValues(alpha: 0.45),
                              blurRadius: 20,
                              spreadRadius: 2,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: AnimatedRotation(
                          turns: _open ? 0.125 : 0,
                          duration: _navDuration(context, const Duration(milliseconds: 420)),
                          curve: Curves.easeOutBack,
                            child: Icon(widget.centerIcon,
                                color: Colors.white,
                                size: (widget.iconSize ?? 28)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ));
  }
}

class _OrbitRingPainter extends CustomPainter {
  const _OrbitRingPainter({
    required this.centre,
    required this.radiusX,
    required this.radiusY,
    required this.color,
  });

  final Offset centre;
  final double radiusX;
  final double radiusY;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (radiusX <= 1 || radiusY <= 1) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    // Dashed upper arc of the ellipse.
    const segments = 36;
    for (var i = 0; i < segments; i++) {
      if (i.isOdd) continue;
      final a1 = -math.pi * 5 / 6 + i * (math.pi * 2 / 3) / segments;
      final a2 = -math.pi * 5 / 6 + (i + 1) * (math.pi * 2 / 3) / segments;
      canvas.drawLine(
        Offset(centre.dx + math.cos(a1) * radiusX,
            centre.dy + math.sin(a1) * radiusY),
        Offset(centre.dx + math.cos(a2) * radiusX,
            centre.dy + math.sin(a2) * radiusY),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_OrbitRingPainter old) =>
      old.centre != centre ||
      old.radiusX != radiusX ||
      old.radiusY != radiusY ||
      old.color != color;
}

/// A navigation bar whose selected icon hangs on an elastic rope.
///
/// Drag the selected icon anywhere: the painted rope stretches and
/// sags behind it. Release and it springs back with a damped
/// oscillation. Tapping another destination swings the rope anchor
/// across to it.
class ElasticRopeNavBar extends StatefulWidget {
  /// Creates an elastic rope navigation bar.
  const ElasticRopeNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
    this.iconSize,
  });

  /// Destinations shown in the bar.
  final List<NavItem> items;

  /// Index of the selected destination, shown on the rope.
  final int index;

  /// Called with the new index when a destination is tapped.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<ElasticRopeNavBar> createState() => _ElasticRopeNavBarState();
}

class _ElasticRopeNavBarState extends State<ElasticRopeNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spring = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 760));
  Offset _drag = Offset.zero;
  Offset _releaseFrom = Offset.zero;

  @override
  void initState() {
    super.initState();
    _spring.addListener(() {
      final eased = Curves.elasticOut.transform(_spring.value);
      setState(() => _drag = _releaseFrom * (1 - eased));
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _spring.duration = _navDuration(
      context,
      const Duration(milliseconds: 760),
    );
  }

  @override
  void dispose() {
    _spring.dispose();
    super.dispose();
  }

  void _selectItem(int i) {
    if (i == widget.index) return;
    SpringHaptics.selection();
    _spring.stop();
    setState(() => _drag = Offset.zero);
    widget.onChanged(i);
  }

  void _release() {
    if (_drag.distance > 36) SpringHaptics.selection();
    _releaseFrom = _drag;
    _spring.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    const height = 112.0;
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: LayoutBuilder(
      builder: (context, constraints) {
        final slot = constraints.maxWidth / widget.items.length;
        final targetX = widget.index * slot + slot / 2;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: targetX),
          duration: _navDuration(context, const Duration(milliseconds: 560)),
          curve: Curves.easeOutBack,
          builder: (context, anchorX, child) {
            final iconCentre =
                Offset(anchorX, height - 34) + _drag;
            return SizedBox(
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Base bar.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 68,
                    child: Container(
                      decoration: _premiumNavSurface(context, radius: 26),
                      child: Row(
                        children: [
                          for (var i = 0; i < widget.items.length; i++)
                            Expanded(
                              child: _NavItemAccess(
                                label: _navItemLabel(widget.items[i]),
                                selected: i == widget.index,
                                onActivate: () => _selectItem(i),
                                onNext: () => _selectItem(
                                  (i + 1)
                                      .clamp(0, widget.items.length - 1),
                                ),
                                onPrevious: () => _selectItem(
                                  (i - 1)
                                      .clamp(0, widget.items.length - 1),
                                ),
                                canNext: i < widget.items.length - 1,
                                canPrevious: i > 0,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  excludeFromSemantics: true,
                                  onTap: () => _selectItem(i),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Opacity(
                                          opacity: i == widget.index ? 0 : 1,
                                          child: Icon(widget.items[i].icon,
                                              size: (widget.iconSize ?? 23),
                                              color: context.springMutedIcon),
                                        ),
                                        if (i != widget.index)
                                          _navBadge(widget.items[i].badge),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                      Text(widget.items[i].label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: i == widget.index
                                                  ? context.springPrimary
                                                  : context
                                                      .springMutedIcon)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  // Elastic rope from the bar anchor to the icon.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(child: CustomPaint(
                        painter: _RopePainter(
                          anchor: Offset(anchorX, height - 66),
                          end: iconCentre,
                          color: context.springPrimary,
                        ),
                      )),
                    ),
                  ),
                  // Anchor knot on the bar edge.
                  Positioned(
                    left: anchorX - 5,
                    top: height - 71,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: context.springPrimary,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.7),
                            width: 1.5),
                      ),
                    ),
                  ),
                  // Draggable selected icon.
                  Positioned(
                    left: iconCentre.dx - 27,
                    top: iconCentre.dy - 27,
                    child: GestureDetector(
                      onPanStart: (_) => _spring.stop(),
                      onPanUpdate: (d) => setState(() {
                        _drag = Offset(
                          (_drag.dx + d.delta.dx).clamp(-120.0, 120.0),
                          (_drag.dy + d.delta.dy).clamp(-82.0, 30.0),
                        );
                      }),
                      onPanEnd: (_) => _release(),
                      onPanCancel: _release,
                      child: SpringDecorative(
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            gradient: context.springFlood,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color:
                                    Colors.white.withValues(alpha: 0.35)),
                            boxShadow: [
                              BoxShadow(
                                color: context.springPrimary
                                    .withValues(alpha: 0.45),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                              Icon(widget.items[widget.index].icon,
                                  color: Colors.white,
                                  size: (widget.iconSize ?? 25)),
                              _navBadge(widget.items[widget.index].badge),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ));
  }
}

class _RopePainter extends CustomPainter {
  const _RopePainter({
    required this.anchor,
    required this.end,
    required this.color,
  });

  final Offset anchor;
  final Offset end;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final distance = (end - anchor).distance;
    final sag = 8 + distance * 0.16;
    final control = Offset(
      (anchor.dx + end.dx) / 2 - (end.dx - anchor.dx) * 0.12,
      (anchor.dy + end.dy) / 2 + sag,
    );
    final path = Path()
      ..moveTo(anchor.dx, anchor.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path.shift(const Offset(0, -1.2)),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RopePainter old) =>
      old.anchor != anchor || old.end != end || old.color != color;
}

/// A navigation bar that splits into two liquid halves.
///
/// The half holding the selected destination expands while the other
/// shrinks; between them a metaball bridge stretches and pinches off
/// as the split flips. Tap any destination, or fling the bar sideways
/// to jump to the other half.
class LiquidSplitNavBar extends StatefulWidget {
  /// Creates a liquid split navigation bar.
  const LiquidSplitNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
    this.iconSize,
  });

  /// Destinations, split across the two halves.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is chosen.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<LiquidSplitNavBar> createState() => _LiquidSplitNavBarState();
}

class _LiquidSplitNavBarState extends State<LiquidSplitNavBar> {
  int get _split => (widget.items.length / 2).ceil();

  void _select(int i) {
    if (i == widget.index) return;
    SpringHaptics.selection();
    widget.onChanged(i);
  }

  Widget _half(BuildContext context, int start, int end) {
    return Container(
      height: 68,
      decoration: _premiumNavSurface(context, radius: 26),
      child: Row(
        children: [
          for (var i = start; i < end; i++)
            Expanded(
              child: _NavItemAccess(
                label: _navItemLabel(widget.items[i]),
                selected: i == widget.index,
                onActivate: () => _select(i),
                onNext: () => _select(
                  (i + 1).clamp(0, widget.items.length - 1),
                ),
                onPrevious: () => _select(
                  (i - 1).clamp(0, widget.items.length - 1),
                ),
                canNext: i < widget.items.length - 1,
                canPrevious: i > 0,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: () => _select(i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedContainer(
                          duration: _navDuration(context, const Duration(milliseconds: 320)),
                          curve: Curves.easeOutBack,
                          padding: EdgeInsets.symmetric(
                              horizontal: i == widget.index ? 14 : 6,
                              vertical: 4),
                          decoration: BoxDecoration(
                            gradient:
                                i == widget.index ? context.springFlood : null,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Icon(widget.items[i].icon,
                              size: (widget.iconSize ?? 22),
                              color: i == widget.index
                                  ? Colors.white
                                  : context.springMutedIcon),
                        ),
                        _navBadge(widget.items[i].badge),
                      ],
                    ),
                    const SizedBox(height: 2),
                      Text(widget.items[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: i == widget.index
                                  ? context.springPrimary
                                  : context.springMutedIcon)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rightSelected = widget.index >= _split;
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: LayoutBuilder(
      builder: (context, constraints) {
        return TweenAnimationBuilder<double>(
          tween: Tween(end: rightSelected ? 1.0 : 0.0),
          duration: _navDuration(context, const Duration(milliseconds: 620)),
          curve: Curves.easeOutBack,
          builder: (context, rawT, child) {
            final t = rawT.clamp(0.0, 1.0);
            // Bridge gap peaks mid-flip, then pinches back.
            final gap = 12 + math.sin(math.pi * t) * 24;
            final available = constraints.maxWidth - gap;
            final leftWidth = available * (0.62 - 0.24 * t);
            final rightWidth = available - leftWidth;
            return GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -260 && !rightSelected) _select(_split);
                if (v > 260 && rightSelected) _select(0);
              },
              child: SizedBox(
                height: 68,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(child: CustomPaint(
                        painter: _LiquidBridgePainter(
                          leftEdge: leftWidth,
                          rightEdge: leftWidth + gap,
                          color: context.springPrimary,
                        ),
                      )),
                    ),
                    Row(
                      children: [
                        SizedBox(
                            width: leftWidth,
                            child: _half(context, 0, _split)),
                        SizedBox(width: gap),
                        SizedBox(
                            width: rightWidth,
                            child: _half(
                                context, _split, widget.items.length)),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ));
  }
}

class _LiquidBridgePainter extends CustomPainter {
  const _LiquidBridgePainter({
    required this.leftEdge,
    required this.rightEdge,
    required this.color,
  });

  final double leftEdge;
  final double rightEdge;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final midX = (leftEdge + rightEdge) / 2;
    final paint = Paint()..color = color.withValues(alpha: 0.30);
    // Metaball blobs on both facing edges.
    canvas.drawCircle(Offset(leftEdge, cy), 19, paint);
    canvas.drawCircle(Offset(rightEdge, cy), 19, paint);
    // Pinched bridge between them.
    final path = Path()
      ..moveTo(leftEdge, cy - 17)
      ..quadraticBezierTo(midX, cy - 5, rightEdge, cy - 17)
      ..lineTo(rightEdge, cy + 17)
      ..quadraticBezierTo(midX, cy + 5, leftEdge, cy + 17)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_LiquidBridgePainter old) =>
      old.leftEdge != leftEdge ||
      old.rightEdge != rightEdge ||
      old.color != color;
}

/// A navigation bar with a sliding pill that leaves a sparkle trail.
///
/// Drag or tap across the bar and the gradient pill glides behind the
/// selection, shedding subtle palette-coloured particles that drift
/// up and fade.
class ParticleTrailNavBar extends StatefulWidget {
  /// Creates a particle trail navigation bar.
  const ParticleTrailNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
    this.iconSize,
  });

  /// Destinations shown in the bar.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is chosen.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<ParticleTrailNavBar> createState() => _ParticleTrailNavBarState();
}

class _TrailParticle {
  _TrailParticle(this.pos, this.vel, this.radius, this.seed);

  Offset pos;
  Offset vel;
  final double radius;
  final int seed;
  double life = 1;
}

class _ParticleTrailNavBarState extends State<ParticleTrailNavBar>
    with SingleTickerProviderStateMixin {
  final List<_TrailParticle> _particles = [];
  final math.Random _random = math.Random(7);
  double? _dragX;
  Duration? _lastTick;
  bool _lite = false;
  bool _reduceMotion = false;
  late final _ticker = createTicker(_tick);

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final last = _lastTick;
    _lastTick = elapsed;
    if (last == null) return;
    final dt = ((elapsed - last).inMicroseconds / 1000000).clamp(0.0, 0.05);
    setState(() {
      for (final p in _particles) {
        p.pos += p.vel * dt;
        p.vel = Offset(p.vel.dx * 0.92, p.vel.dy - 26 * dt);
        p.life -= dt / 0.75;
      }
      _particles.removeWhere((p) => p.life <= 0);
    });
    if (_particles.isEmpty) {
      _ticker.stop();
      _lastTick = null;
    }
  }

  void _spawn(Offset at, int count) {
    if (_reduceMotion) return;
    // Lite quality sheds a third of the particles.
    final effective = _lite ? (count / 3).ceil() : count;
    for (var i = 0; i < effective; i++) {
      _particles.add(_TrailParticle(
        at +
            Offset((_random.nextDouble() - 0.5) * 26,
                (_random.nextDouble() - 0.5) * 18),
        Offset((_random.nextDouble() - 0.5) * 46,
            -18 - _random.nextDouble() * 42),
        1.6 + _random.nextDouble() * 2.6,
        _random.nextInt(1000),
      ));
    }
    final cap = _lite ? 30 : 90;
    if (_particles.length > cap) {
      _particles.removeRange(0, _particles.length - cap);
    }
    if (!_ticker.isActive) _ticker.start();
  }

  void _selectAt(double x, double slot) {
    final i = (x / slot).floor().clamp(0, widget.items.length - 1);
    if (i != widget.index) {
      SpringHaptics.selection();
      widget.onChanged(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    _lite = context.springQuality == SpringMotionQuality.lite;
    _reduceMotion =
        context.springMotion.shouldReduceMotion(context);
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: LayoutBuilder(
      builder: (context, constraints) {
        final slot = constraints.maxWidth / widget.items.length;
        final centre = _dragX ?? (widget.index * slot + slot / 2);
        final pillWidth = slot - 10;
        final left =
            (centre - pillWidth / 2).clamp(4.0, constraints.maxWidth - pillWidth - 4);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            _selectAt(d.localPosition.dx, slot);
            _spawn(Offset(d.localPosition.dx, 34), 10);
          },
          onHorizontalDragStart: (d) =>
              setState(() => _dragX = d.localPosition.dx),
          onHorizontalDragUpdate: (d) {
            setState(() => _dragX =
                d.localPosition.dx.clamp(slot / 2, constraints.maxWidth - slot / 2));
            _selectAt(d.localPosition.dx, slot);
            _spawn(Offset(d.localPosition.dx, 34), 3);
          },
          onHorizontalDragEnd: (_) {
            _spawn(Offset(centre, 34), 12);
            setState(() => _dragX = null);
          },
          onHorizontalDragCancel: () => setState(() => _dragX = null),
          child: Container(
            height: 68,
            decoration: _premiumNavSurface(context, radius: 26),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedPositioned(
                  duration: _dragX == null
                      ? _navDuration(context, const Duration(milliseconds: 460))
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  left: left,
                  top: 7,
                  bottom: 7,
                  width: pillWidth,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: context.springFlood,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: context.springPrimary.withValues(alpha: 0.40),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(child: CustomPaint(
                      painter: _ParticlePainter(
                        particles: _particles,
                        primary: context.springPrimary,
                        accent: context.springAccent,
                      ),
                    )),
                  ),
                ),
                SpringDecorative(
                  child: Row(
                    children: [
                      for (var i = 0; i < widget.items.length; i++)
                        Expanded(
                          child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Icon(widget.items[i].icon,
                                    size: (widget.iconSize ?? 23),
                                    color: i == widget.index
                                        ? Colors.white
                                        : context.springMutedIcon),
                                _navBadge(widget.items[i].badge),
                              ],
                            ),
                            const SizedBox(height: 3),
                              Text(widget.items[i].label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: i == widget.index
                                          ? Colors.white
                                          : context.springMutedIcon)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned.fill(
                  child: _navItemSlotRow(
                    items: widget.items,
                    index: widget.index,
                    onSelect: (i) =>
                        _selectAt(i * slot + slot / 2, slot),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ));
  }
}

class _ParticlePainter extends CustomPainter {
  const _ParticlePainter({
    required this.particles,
    required this.primary,
    required this.accent,
  });

  final List<_TrailParticle> particles;
  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final alpha = (p.life.clamp(0.0, 1.0)) * 0.85;
      final color =
          (p.seed.isEven ? primary : accent).withValues(alpha: alpha);
      if (p.seed % 4 == 0) {
        // Four-point sparkle.
        final r = p.radius * 2.4 * p.life;
        final paint = Paint()
          ..color = color
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(p.pos + Offset(-r, 0), p.pos + Offset(r, 0), paint);
        canvas.drawLine(p.pos + Offset(0, -r), p.pos + Offset(0, r), paint);
      } else {
        canvas.drawCircle(p.pos, p.radius * p.life, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => true;
}

