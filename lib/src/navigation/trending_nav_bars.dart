part of 'navigation.dart';

// ===========================================================================
// TRENDING NAVIGATION BARS (2026)
// ===========================================================================

BoxDecoration _navBarDecoration(BuildContext context,
    {double radius = 999, bool shadow = true}) {
  return BoxDecoration(
    color: context.springOpaqueCard,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
        color: context.springPrimary.withValues(alpha: 0.16)),
    boxShadow: shadow
        ? [
            BoxShadow(
              color: Colors.black
                  .withValues(alpha: context.springIsDark ? 0.35 : 0.10),
              blurRadius: 22,
              offset: const Offset(0, 9),
            ),
          ]
        : null,
  );
}

Widget _navIcon(BuildContext context, NavItem item, bool selected,
    {double size = 23}) {
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Icon(item.icon,
          size: size,
          color: selected ? context.springPrimary : context.springMutedIcon),
      _navBadge(item.badge),
    ],
  );
}

/// An iOS 26 style navigation bar that minimises on scroll: the bar
/// shrinks to icons only on the left while a search orb splits off to
/// the right, the gap between them animating open. Tapping the orb calls
/// [onSearchTap] (the host usually expands the bar again).
class ScrollShrinkNavBar extends StatefulWidget {
  /// Creates a scroll-shrinking navigation bar.
  const ScrollShrinkNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.minimized = false,
    this.onSearchTap,
    this.color,
    this.height,
    this.iconSize,
  });

  /// The destinations shown in the bar.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is tapped.
  final ValueChanged<int> onChanged;

  /// When true the bar shrinks to icons only and the orb splits off.
  final bool minimized;

  /// Called when the search orb is tapped.
  final VoidCallback? onSearchTap;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<ScrollShrinkNavBar> createState() => _ScrollShrinkNavBarState();
}

class _ScrollShrinkNavBarState extends State<ScrollShrinkNavBar> {
  int _orbPulse = 0;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final index = widget.index;
    final onChanged = widget.onChanged;
    final minimized = widget.minimized;
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: minimized ? 1.0 : 0.0),
          duration: _navDuration(context, const Duration(milliseconds: 620)),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) {
            final height = 68 - 8 * t;
            final orb = math.min(56.0, height);
            final expandedBar = width - orb - 12;
            final minimizedBar = math.min(expandedBar, width * 0.64);
            final barWidth = expandedBar + (minimizedBar - expandedBar) * t;
            final orbLeft = width - orb;
            return SizedBox(
              width: width,
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // No bridge band: the gap simply animates open.
                  Container(
                    width: barWidth,
                    height: height,
                    decoration: _navBarDecoration(context),
                    child: Row(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          Expanded(
                            child: _NavItemAccess(
                              label: _navItemLabel(items[i]),
                              selected: i == index,
                              onActivate: () {
                                SpringHaptics.selection();
                                onChanged(i);
                              },
                              onNext: () => onChanged(
                                (i + 1).clamp(0, items.length - 1),
                              ),
                              onPrevious: () => onChanged(
                                (i - 1).clamp(0, items.length - 1),
                              ),
                              canNext: i < items.length - 1,
                              canPrevious: i > 0,
                              child: PressScale(
                                onTap: () => onChanged(i),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _navIcon(context, items[i], i == index,
                                      size: (widget.iconSize ?? 23) - 2 * t),
                                  ClipRect(
                                    child: SizedBox(
                                      height: 15 * (1 - t),
                                      child: Opacity(
                                        opacity: (1 - t).clamp(0.0, 1.0),
                                        child: Padding(
                                          padding:
                                              const EdgeInsets.only(top: 2),
                                          child: Text(items[i].label,
                                              maxLines: 1,
                                              overflow:
                                                  TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: i == index
                                                      ? context.springPrimary
                                                      : context
                                                          .springMutedIcon)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Search orb is the TOP layer with an opaque,
                  // enlarged hit area so taps always land, in both
                  // expanded and minimised states.
                  Positioned(
                    left: orbLeft - 8,
                    top: (height - orb) / 2 - 8,
                    child: _NavItemAccess(
                      label: 'Search',
                      enabled: widget.onSearchTap != null,
                      onActivate: () {
                        SpringHaptics.medium();
                        setState(() => _orbPulse++);
                        widget.onSearchTap?.call();
                      },
                      child: GestureDetector(
                        excludeFromSemantics: true,
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) {
                        SpringHaptics.medium();
                        setState(() => _orbPulse++);
                        widget.onSearchTap?.call();
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey(_orbPulse),
                        tween: Tween(begin: _orbPulse == 0 ? 1.0 : 0.82, end: 1.0),
                        duration: _navDuration(context, const Duration(milliseconds: 480)),
                        curve: Curves.easeOutBack,
                        builder: (context, scale, child) =>
                            Transform.scale(scale: scale, child: child),
                        child: Container(
                        width: orb,
                        height: orb,
                        decoration: BoxDecoration(
                          gradient: context.springFlood,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35)),
                          boxShadow: [
                            BoxShadow(
                              color: context.springPrimary
                                  .withValues(alpha: 0.40),
                              blurRadius: 18,
                              offset: const Offset(0, 7),
                            ),
                          ],
                        ),
                          child: Icon(Icons.search_rounded,
                              color: Colors.white,
                              size: (widget.iconSize ?? 26) - 2 * t),
                        ),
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


/// One action bubble in a [GooeyCenterNavBar].
class NavAction {
  /// Creates a navigation action.
  const NavAction(this.icon, this.label, {this.onTap});

  /// Icon shown inside the bubble.
  final IconData icon;

  /// Short label shown under the bubble.
  final String label;

  /// Called when the bubble is tapped.
  final VoidCallback? onTap;
}

/// A navigation bar whose centre button splits into liquid action
/// bubbles, metaball-style, while destinations sit on both halves.
/// The widget only takes the bar's height when closed; opening grows
/// the height smoothly as the bubbles rise.
class GooeyCenterNavBar extends StatefulWidget {
  /// Creates a gooey centre navigation bar.
  const GooeyCenterNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    required this.actions,
    this.centerIcon = Icons.add_rounded,
    this.color,
    this.iconSize,
  });

  /// Destinations, split into two halves around the centre button.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is tapped.
  final ValueChanged<int> onChanged;

  /// Action bubbles revealed by the centre button.
  final List<NavAction> actions;

  /// Icon of the centre button when closed.
  final IconData centerIcon;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<GooeyCenterNavBar> createState() => _GooeyCenterNavBarState();
}

class _GooeyCenterNavBarState extends State<GooeyCenterNavBar> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final half = (widget.items.length / 2).ceil();
    return springCustomize(color: widget.color, iconSize: widget.iconSize, child: LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final centreX = width / 2;
        // Bubble target positions: an arc above the centre button.
        final spread = math.min(width - 110, 270.0);
        final targets = <Offset>[
          for (var i = 0; i < widget.actions.length; i++)
            () {
              final n = widget.actions.length == 1
                  ? 0.0
                  : (i / (widget.actions.length - 1) - 0.5) * 2;
              return Offset(centreX + n * spread / 2, 34 + n * n * 26);
            }(),
        ];
        return AnimatedSize(
          duration: _navDuration(context, const Duration(milliseconds: 520)),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: width,
            height: _open ? 208 : 68,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (_open)
                  Positioned.fill(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: _navDuration(context, const Duration(milliseconds: 520)),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => RepaintBoundary(child: CustomPaint(
                        painter: _GooeyPainter(
                          from: Offset(centreX, 208 - 34),
                          targets: targets,
                          progress: t,
                          color: context.springPrimary,
                        ),
                      )),
                    ),
                  ),
                // Bubbles live only above the bar: clipped so they can
                // never show below/through it while hiding.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  bottom: 60,
                  child: ClipRect(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (var i = 0; i < widget.actions.length; i++)
                          _bubble(context, i, targets[i], centreX),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    height: 68,
                    decoration: _navBarDecoration(context, shadow: false),
                    child: Row(
                      children: [
                        for (var i = 0; i < widget.items.length; i++) ...[
                          if (i == half) const SizedBox(width: 76),
                          Expanded(
                            child: _NavItemAccess(
                              label: _navItemLabel(widget.items[i]),
                              selected: i == widget.index,
                              onActivate: () {
                                SpringHaptics.selection();
                                widget.onChanged(i);
                              },
                              onNext: () => widget.onChanged(
                                (i + 1)
                                    .clamp(0, widget.items.length - 1),
                              ),
                              onPrevious: () => widget.onChanged(
                                (i - 1)
                                    .clamp(0, widget.items.length - 1),
                              ),
                              canNext: i < widget.items.length - 1,
                              canPrevious: i > 0,
                              child: PressScale(
                                onTap: () => widget.onChanged(i),
                              child: Center(
                                  child: AnimatedOpacity(
                                    duration: _navDuration(
                                        context,
                                        const Duration(
                                            milliseconds: 320)),
                                    opacity: _open ? 0.30 : 1,
                                    child: _navIcon(
                                        context, widget.items[i],
                                        i == widget.index),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: centreX - 30,
                  bottom: 4,
                  child: _NavItemAccess(
                    label: _open ? 'Close actions' : 'Open actions',
                    selected: _open,
                    onActivate: () {
                      SpringHaptics.medium();
                      setState(() => _open = !_open);
                    },
                    child: PressScale(
                      haptic: false,
                      onTap: () {
                        SpringHaptics.medium();
                        setState(() => _open = !_open);
                      },
                    child: AnimatedContainer(
                      duration: _navDuration(context, const Duration(milliseconds: 420)),
                      curve: Curves.easeOutBack,
                      width: _open ? 64 : 60,
                      height: _open ? 64 : 60,
                      decoration: BoxDecoration(
                        gradient: context.springFlood,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 1),
                      ),
                      child: AnimatedRotation(
                        turns: _open ? 0.125 : 0,
                        duration: _navDuration(context, const Duration(milliseconds: 420)),
                        curve: Curves.easeOutBack,
                          child: Icon(widget.centerIcon,
                              color: Colors.white,
                              size: (widget.iconSize ?? 30)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ));
  }

  Widget _bubble(BuildContext context, int i, Offset target, double centreX) {
    final action = widget.actions[i];
    return AnimatedPositioned(
      duration: _navDuration(context, const Duration(milliseconds: 500)),
      curve: Curves.easeInOutCubic,
      left: (_open ? target.dx : centreX) - 38,
      top: _open ? target.dy - 27 : 147,
      width: 76,
      child: AnimatedScale(
        scale: _open ? 1 : 0,
        duration: _navDuration(context, const Duration(milliseconds: 380)),
        curve: Curves.easeInOutCubic,
        child: AnimatedOpacity(
        duration: _navDuration(context, const Duration(milliseconds: 260)),
        opacity: _open ? 1 : 0,
        child: IgnorePointer(
          ignoring: !_open,
          child: _NavItemAccess(
            label: action.label,
            hidden: !_open,
            onActivate: () {
              SpringHaptics.selection();
              action.onTap?.call();
              setState(() => _open = false);
            },
            onNext: () {},
            onPrevious: () {},
            canNext: i < widget.actions.length - 1,
            canPrevious: i > 0,
            child: PressScale(
              onTap: () {
                action.onTap?.call();
                setState(() => _open = false);
              },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: context.springFlood,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35)),
                  ),
                  child: Icon(action.icon, color: Colors.white, size: (widget.iconSize ?? 25)),
                ),
                const SizedBox(height: 5),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: context.springOpaqueCard,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color:
                            context.springPrimary.withValues(alpha: 0.22)),
                  ),
                    child: Text(action.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: context.springInk)),
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class _GooeyPainter extends CustomPainter {
  const _GooeyPainter({
    required this.from,
    required this.targets,
    required this.progress,
    required this.color,
  });

  final Offset from;
  final List<Offset> targets;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    for (final target in targets) {
      final end = Offset.lerp(from, target, progress)!;
      final paint = Paint()..color = color.withValues(alpha: 0.85);
      // Metaball connector: blobs shrink towards the bubble and the
      // neck thins as the bubble separates.
      for (var k = 0; k <= 6; k++) {
        final f = k / 6;
        final pos = Offset.lerp(from, end, f)!;
        final r = (17 - 10 * f) * (1 - progress * 0.45);
        if (r > 1.5) canvas.drawCircle(pos, r, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GooeyPainter old) =>
      old.progress != progress || old.color != color;
}

/// A navigation bar whose surface sags under a finger-following ball,
/// like a mattress under a bowling ball. The ball settles on the tab
/// it is released over.
class SaggingBallNavBar extends StatefulWidget {
  /// Creates a sagging-ball navigation bar.
  const SaggingBallNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
    this.iconSize,
  });

  /// The destinations shown in the bar.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is tapped or released.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<SaggingBallNavBar> createState() => _SaggingBallNavBarState();
}

class _SaggingBallNavBarState extends State<SaggingBallNavBar> {
  double? _dragX;

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final slot = width / widget.items.length;
        final centre = (_dragX ?? (widget.index * slot + slot / 2))
            .clamp(slot / 2, width - slot / 2);
        final nearest =
            (centre / slot).floor().clamp(0, widget.items.length - 1);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _select(d.localPosition.dx, slot),
          onHorizontalDragUpdate: (d) =>
              setState(() => _dragX = d.localPosition.dx),
          onHorizontalDragEnd: (_) {
            _select(centre, slot);
            setState(() => _dragX = null);
          },
          onHorizontalDragCancel: () => setState(() => _dragX = null),
          child: SizedBox(
            height: 86,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 68,
                  child: RepaintBoundary(child: CustomPaint(
                    painter: _SagPainter(
                      centreX: centre,
                      fill: context.springOpaqueCard,
                      rim: context.springPrimary.withValues(alpha: 0.16),
                    ),
                  )),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 68,
                  child: SpringDecorative(
                    child: Row(
                      children: [
                        for (var i = 0; i < widget.items.length; i++)
                          Expanded(
                            child: Center(
                              child: Opacity(
                                opacity: i == nearest ? 0 : 1,
                                child: _navIcon(
                                    context, widget.items[i], false),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: _dragX == null
                      ? _navDuration(context, const Duration(milliseconds: 460))
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  left: centre - 26,
                  top: 8,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: context.springFlood,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35)),
                      boxShadow: [
                        BoxShadow(
                          color: context.springPrimary.withValues(alpha: 0.45),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: SpringDecorative(
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Icon(widget.items[nearest].icon,
                              color: Colors.white,
                              size: (widget.iconSize ?? 25)),
                          _navBadge(widget.items[nearest].badge),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: _navItemSlotRow(
                    items: widget.items,
                    index: widget.index,
                    onSelect: (i) => _select(i * slot + slot / 2, slot),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ));
  }

  void _select(double x, double slot) {
    final i = (x / slot).floor().clamp(0, widget.items.length - 1);
    if (i != widget.index) {
      SpringHaptics.selection();
      widget.onChanged(i);
    }
  }
}

class _SagPainter extends CustomPainter {
  const _SagPainter({
    required this.centreX,
    required this.fill,
    required this.rim,
  });

  final double centreX;
  final Color fill;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 24.0;
    const dip = 13.0;
    final path = Path()..moveTo(radius, 0);
    // Top edge with a smooth Gaussian-style dip under the ball.
    for (var x = radius; x <= size.width - radius; x += 4) {
      final d = (x - centreX) / 52;
      final y = dip * math.exp(-d * d);
      path.lineTo(x, y);
    }
    path
      ..arcToPoint(Offset(size.width, radius),
          radius: const Radius.circular(radius))
      ..lineTo(size.width, size.height - radius)
      ..arcToPoint(Offset(size.width - radius, size.height),
          radius: const Radius.circular(radius))
      ..lineTo(radius, size.height)
      ..arcToPoint(Offset(0, size.height - radius),
          radius: const Radius.circular(radius))
      ..lineTo(0, radius)
      ..arcToPoint(const Offset(radius, 0),
          radius: const Radius.circular(radius))
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
        path,
        Paint()
          ..color = rim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
  }

  @override
  bool shouldRepaint(_SagPainter old) =>
      old.centreX != centreX || old.fill != fill || old.rim != rim;
}

/// A dark navigation bar with a travelling wave notch; the selected
/// icon lifts into the dip inside a gradient circle. Drag to move.
class WavyNavBar extends StatefulWidget {
  /// Creates a wavy navigation bar.
  const WavyNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
    this.iconSize,
  });

  /// The destinations shown in the bar.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is tapped or dragged to.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<WavyNavBar> createState() => _WavyNavBarState();
}

class _WavyNavBarState extends State<WavyNavBar> {
  double? _dragX;

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final slot = width / widget.items.length;
        final centre = (_dragX ?? (widget.index * slot + slot / 2))
            .clamp(slot / 2, width - slot / 2);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _select(d.localPosition.dx, slot),
          onHorizontalDragUpdate: (d) {
            setState(() => _dragX = d.localPosition.dx);
            _select(d.localPosition.dx, slot);
          },
          onHorizontalDragEnd: (_) => setState(() => _dragX = null),
          onHorizontalDragCancel: () => setState(() => _dragX = null),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: centre),
            duration: _dragX == null
                ? _navDuration(context, const Duration(milliseconds: 520))
                : Duration.zero,
            curve: Curves.easeOutCubic,
            builder: (context, animCentre, _) {
              final animNearest = (animCentre / slot)
                  .floor()
                  .clamp(0, widget.items.length - 1);
              return SizedBox(
            height: 96,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 72,
                  child: RepaintBoundary(child: CustomPaint(
                    painter: _WavePainter(
                      centreX: animCentre,
                      fill: context.springIsDark
                          ? const Color(0xFF141C2E)
                          : context.springOpaqueCard,
                      rim: context.springPrimary.withValues(alpha: 0.14),
                    ),
                  )),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 72,
                  child: SpringDecorative(
                    child: Row(
                    children: [
                      for (var i = 0; i < widget.items.length; i++)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: 32,
                                child: Center(
                                  child: Opacity(
                                    opacity: i == animNearest ? 0 : 1,
                                    child: _navIcon(
                                        context, widget.items[i], false),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                                Text(widget.items[i].label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: i == animNearest
                                          ? context.springPrimary
                                          : context.springMutedIcon)),
                                const SizedBox(height: 9),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: animCentre - 26,
                  top: 4,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: context.springFlood,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35)),
                      boxShadow: [
                        BoxShadow(
                          color: context.springPrimary.withValues(alpha: 0.45),
                          blurRadius: 16,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: SpringDecorative(
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Icon(widget.items[animNearest].icon,
                              color: Colors.white,
                              size: (widget.iconSize ?? 25)),
                          _navBadge(widget.items[animNearest].badge),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: _navItemSlotRow(
                    items: widget.items,
                    index: widget.index,
                    onSelect: (i) => _select(i * slot + slot / 2, slot),
                  ),
                ),
              ],
            ),
              );
            },
          ),
        );
      },
    ));
  }

  void _select(double x, double slot) {
    final i = (x / slot).floor().clamp(0, widget.items.length - 1);
    if (i != widget.index) {
      SpringHaptics.selection();
      widget.onChanged(i);
    }
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter({
    required this.centreX,
    required this.fill,
    required this.rim,
  });

  final double centreX;
  final Color fill;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 26.0;
    const dip = 27.0;
    double topY(double x) {
      final d = (x - centreX) / 36;
      return dip * math.exp(-d * d);
    }

    final path = Path()
      ..moveTo(0, radius)
      ..quadraticBezierTo(0, topY(0), radius, topY(radius));
    for (var x = radius; x <= size.width - radius; x += 3) {
      path.lineTo(x, topY(x));
    }
    path
      ..quadraticBezierTo(size.width, topY(size.width),
          size.width, radius)
      ..lineTo(size.width, size.height - radius)
      ..arcToPoint(Offset(size.width - radius, size.height),
          radius: const Radius.circular(radius))
      ..lineTo(radius, size.height)
      ..arcToPoint(Offset(0, size.height - radius),
          radius: const Radius.circular(radius))
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
        path,
        Paint()
          ..color = rim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.centreX != centreX || old.fill != fill || old.rim != rim;
}

/// A navigation bar where the selected icon hops like a pogo stick,
/// with squash and stretch and a breathing shadow pill.
class PogoNavBar extends StatelessWidget {
  /// Creates a pogo navigation bar.
  const PogoNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
    this.iconSize,
  });

  /// The destinations shown in the bar.
  final List<NavItem> items;

  /// Index of the selected destination.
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
  Widget build(BuildContext context) {
    return springCustomize(color: color, height: height, iconSize: iconSize, child: Container(
      height: 70,
      decoration: _navBarDecoration(context, radius: 28),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: _NavItemAccess(
                label: _navItemLabel(items[i]),
                selected: i == index,
                onActivate: () {
                  SpringHaptics.selection();
                  onChanged(i);
                },
                onNext: () => onChanged(
                  (i + 1).clamp(0, items.length - 1),
                ),
                onPrevious: () => onChanged(
                  (i - 1).clamp(0, items.length - 1),
                ),
                canNext: i < items.length - 1,
                canPrevious: i > 0,
                child: PressScale(
                  onTap: () => onChanged(i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      key: ValueKey('pogo-$i-${i == index}'),
                      tween: Tween(begin: 0, end: i == index ? 1 : 0),
                      duration: _navDuration(context, const Duration(milliseconds: 640)),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, child) {
                        final hop = i == index
                            ? math.sin(math.pi * t) * 11 * (1 - t * 0.35)
                            : 0.0;
                        return Transform.translate(
                          offset: Offset(0, -hop),
                          child: Transform.scale(
                            scaleY: 1 + hop * 0.012,
                            child: child,
                          ),
                        );
                      },
                      child: _navIcon(context, items[i], i == index),
                    ),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: _navDuration(context, const Duration(milliseconds: 380)),
                      curve: Curves.easeOutCubic,
                      width: i == index ? 22 : 12,
                      height: 4,
                      decoration: BoxDecoration(
                        color: i == index
                            ? context.springPrimary
                            : context.springMutedIcon.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 3),
                      Text(items[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: i == index
                                  ? context.springPrimary
                                  : context.springMutedIcon)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ));
  }
}

/// A dock-style navigation bar: icons magnify by finger proximity
/// while dragging along the bar, with live selection.
class MagneticNavBar extends StatefulWidget {
  /// Creates a magnetic navigation bar.
  const MagneticNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
    this.iconSize,
  });

  /// The destinations shown in the bar.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when selection changes.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<MagneticNavBar> createState() => _MagneticNavBarState();
}

class _MagneticNavBarState extends State<MagneticNavBar> {
  double? _dragX;

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: LayoutBuilder(
      builder: (context, c) {
        final slot = c.maxWidth / widget.items.length;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _select(d.localPosition.dx, slot),
          onHorizontalDragStart: (d) =>
              setState(() => _dragX = d.localPosition.dx),
          onHorizontalDragUpdate: (d) {
            setState(() => _dragX = d.localPosition.dx);
            _select(d.localPosition.dx, slot);
          },
          onHorizontalDragEnd: (_) => setState(() => _dragX = null),
          onHorizontalDragCancel: () => setState(() => _dragX = null),
          child: Container(
            height: 68,
            decoration: _navBarDecoration(context),
            child: Row(
              children: [
                for (var i = 0; i < widget.items.length; i++)
                  Expanded(
                    child: _NavItemAccess(
                      label: _navItemLabel(widget.items[i]),
                      selected: i == widget.index,
                      onActivate: () =>
                          _select(i * slot + slot / 2, slot),
                      onNext: () => _select(
                        ((i + 1).clamp(0, widget.items.length - 1)) *
                                slot +
                            slot / 2,
                        slot,
                      ),
                      onPrevious: () => _select(
                        ((i - 1).clamp(0, widget.items.length - 1)) *
                                slot +
                            slot / 2,
                        slot,
                      ),
                      canNext: i < widget.items.length - 1,
                      canPrevious: i > 0,
                      child: _item(context, i, slot),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ));
  }

  Widget _item(BuildContext context, int i, double slot) {
    final centre = i * slot + slot / 2;
    var scale = i == widget.index ? 1.12 : 1.0;
    var lift = 0.0;
    if (_dragX != null) {
      final d = (_dragX! - centre) / slot;
      final falloff = math.exp(-d * d * 1.6);
      scale = 1 + 0.42 * falloff;
      lift = 9 * falloff;
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Transform.translate(
          offset: Offset(0, -lift),
          child: AnimatedScale(
            scale: scale,
            duration: _navDuration(context, const Duration(milliseconds: 160)),
            curve: Curves.easeOutCubic,
            child: _navIcon(context, widget.items[i], i == widget.index,
                size: (widget.iconSize ?? 24)),
          ),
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
                    : context.springMutedIcon)),
      ],
    );
  }

  void _select(double x, double slot) {
    final i = (x / slot).floor().clamp(0, widget.items.length - 1);
    if (i != widget.index) {
      SpringHaptics.selection();
      widget.onChanged(i);
    }
  }
}

/// A navigation bar where the selected region fills with a gradient
/// ink wipe that stretches from the previous slot to the new one;
/// icons and labels invert to white inside the wipe.
class InkWipeNavBar extends StatefulWidget {
  /// Creates an ink-wipe navigation bar.
  const InkWipeNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
    this.iconSize,
  });

  /// The destinations shown in the bar.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is tapped or dragged to.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<InkWipeNavBar> createState() => _InkWipeNavBarState();
}

class _InkWipeNavBarState extends State<InkWipeNavBar> {
  int _from = 0;

  @override
  void didUpdateWidget(InkWipeNavBar old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _from = old.index;
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: LayoutBuilder(
      builder: (context, c) {
        final slot = c.maxWidth / widget.items.length;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _select(d.localPosition.dx, slot),
          onHorizontalDragUpdate: (d) => _select(d.localPosition.dx, slot),
          child: Container(
            height: 68,
            decoration: _navBarDecoration(context, radius: 28),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                children: [
                  TweenAnimationBuilder<double>(
                    key: ValueKey('wipe-${widget.index}'),
                    tween: Tween(begin: 0, end: 1),
                    duration: _navDuration(context, const Duration(milliseconds: 560)),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, _) {
                      final fromLeft = _from * slot;
                      final toLeft = widget.index * slot;
                      final left = fromLeft + (toLeft - fromLeft) * t;
                      final stretch = math.sin(math.pi * t) * slot * 0.35;
                      final wipeLeft =
                          toLeft > fromLeft ? left - stretch : left;
                      final wipeWidth = slot + stretch;
                      return Stack(
                        children: [
                          Positioned(
                            left: wipeLeft,
                            top: 0,
                            bottom: 0,
                            width: wipeWidth,
                            child: DecoratedBox(
                              decoration:
                                  BoxDecoration(gradient: context.springFlood),
                            ),
                          ),
                          ClipRect(
                            clipper: _WipeClipper(
                                left: wipeLeft, width: wipeWidth),
                            child: SpringDecorative(
                              child: _row(context, inverted: true),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  _row(context, inverted: false),
                ],
              ),
            ),
          ),
        );
      },
    ));
  }

  Widget _row(BuildContext context, {required bool inverted}) {
    return Row(
      children: [
        for (var i = 0; i < widget.items.length; i++)
          Expanded(
            child: inverted
                ? _wipeColumn(context, i, inverted: true)
                : _NavItemAccess(
                    label: _navItemLabel(widget.items[i]),
                    selected: i == widget.index,
                    onActivate: () {
                      SpringHaptics.selection();
                      if (i != widget.index) widget.onChanged(i);
                    },
                    onNext: () {
                      final next =
                          (i + 1).clamp(0, widget.items.length - 1);
                      if (next != widget.index) {
                        SpringHaptics.selection();
                        widget.onChanged(next);
                      }
                    },
                    onPrevious: () {
                      final previous =
                          (i - 1).clamp(0, widget.items.length - 1);
                      if (previous != widget.index) {
                        SpringHaptics.selection();
                        widget.onChanged(previous);
                      }
                    },
                    canNext: i < widget.items.length - 1,
                    canPrevious: i > 0,
                    child: _wipeColumn(context, i, inverted: false),
                  ),
          ),
      ],
    );
  }

  Widget _wipeColumn(BuildContext context, int i,
      {required bool inverted}) {
    return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(widget.items[i].icon,
                        size: (widget.iconSize ?? 23),
                        color: inverted
                            ? Colors.white
                            : (i == widget.index
                                ? Colors.transparent
                                : context.springMutedIcon)),
                    if (!inverted) _navBadge(widget.items[i].badge),
                  ],
                ),
                const SizedBox(height: 3),
            Text(widget.items[i].label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: inverted
                        ? Colors.white
                        : (i == widget.index
                            ? Colors.transparent
                            : context.springMutedIcon))),
          ],
    );
  }

  void _select(double x, double slot) {
    final i = (x / slot).floor().clamp(0, widget.items.length - 1);
    if (i != widget.index) {
      SpringHaptics.selection();
      widget.onChanged(i);
    }
  }
}

class _WipeClipper extends CustomClipper<Rect> {
  const _WipeClipper({required this.left, required this.width});

  final double left;
  final double width;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(left, 0, width, size.height);

  @override
  bool shouldReclip(_WipeClipper old) =>
      old.left != left || old.width != width;
}

