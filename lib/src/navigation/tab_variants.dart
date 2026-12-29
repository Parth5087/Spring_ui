part of 'navigation.dart';

// ===========================================================================
// TAB VARIANTS
// ===========================================================================

/// Shared drag/tap handling for the tab variants below.
mixin _TabDrag<T extends StatefulWidget> on State<T> {
  double? dragX;
  int get tabCount;
  int get tabIndex;
  ValueChanged<int> get tabChanged;

  void selectTab(int i) {
    if (i != tabIndex) {
      SpringHaptics.selection();
      tabChanged(i);
    }
  }

  int tabAt(double dx, double slot) =>
      (dx / slot).floor().clamp(0, tabCount - 1);

  Widget tabGesture({
    required double slot,
    required double width,
    required Widget child,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => selectTab(tabAt(d.localPosition.dx, slot)),
      onHorizontalDragUpdate: (d) {
        setState(() =>
            dragX = d.localPosition.dx.clamp(slot / 2, width - slot / 2));
        selectTab(tabAt(d.localPosition.dx, slot));
      },
      onHorizontalDragEnd: (_) => setState(() => dragX = null),
      onHorizontalDragCancel: () => setState(() => dragX = null),
      child: child,
    );
  }

  Widget tabLabels(List<String> labels,
      {Color? selectedColor, double fontSize = 14}) {
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: _NavItemAccess(
              label: labels[i],
              selected: i == tabIndex,
              onActivate: () => selectTab(i),
              onNext: () => selectTab(
                (i + 1).clamp(0, labels.length - 1),
              ),
              onPrevious: () => selectTab(
                (i - 1).clamp(0, labels.length - 1),
              ),
              canNext: i < labels.length - 1,
              canPrevious: i > 0,
              child: Center(
                child: AnimatedDefaultTextStyle(
                  duration: _navDuration(
                    context,
                    const Duration(milliseconds: 220),
                  ),
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    color: i == tabIndex
                        ? (selectedColor ?? context.springInk)
                        : context.springMutedIcon,
                  ),
                  child: Text(labels[i],
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Tabs with a clear liquid-glass lens that slides and stretches over
/// the labels, like the iOS 26 tab bar. Drag the lens or tap a tab.
class LiquidLensTabs extends StatefulWidget {
  /// Creates liquid lens tabs.
  const LiquidLensTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels, left to right.
  final List<String> labels;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<LiquidLensTabs> createState() => _LiquidLensTabsState();
}

class _LiquidLensTabsState extends State<LiquidLensTabs>
    with _TabDrag<LiquidLensTabs> {
  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  Widget build(BuildContext context) {
    final dark = context.springIsDark;
    return springCustomize(color: widget.color, height: widget.height, child: Container(
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: dark ? const Color(0xFF2C2C2E) : Colors.white,
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.black.withValues(alpha: 0.08),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final lensW = slot - 8;
          final centre = dragX ?? (widget.index * slot + slot / 2);
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedPositioned(
                  duration: dragX == null
                      ? _navDuration(context, const Duration(milliseconds: 380))
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  left: (centre - lensW / 2)
                      .clamp(4.0, c.maxWidth - lensW - 4),
                  top: 4,
                  width: lensW,
                  height: 50,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: (dark ? Colors.white : Colors.black)
                          .withValues(alpha: 0.06),
                      border: Border.all(
                        color: (dark ? Colors.white : Colors.black)
                            .withValues(alpha: dark ? 0.35 : 0.16),
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(child: tabLabels(widget.labels)),
              ],
            ),
          );
        },
      ),
    ));
  }
}

/// Tabs where the selection is a gooey metaball blob that stretches
/// between tabs as it travels. Drag or tap.
class GooeyTabs extends StatefulWidget {
  /// Creates gooey tabs.
  const GooeyTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels, left to right.
  final List<String> labels;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<GooeyTabs> createState() => _GooeyTabsState();
}

class _GooeyTabsState extends State<GooeyTabs> with _TabDrag<GooeyTabs> {
  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, child: Container(
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: context.springSurface,
        border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.18)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final target = widget.index * slot + slot / 2;
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: dragX ?? target),
              duration: dragX == null
                  ? _navDuration(context, const Duration(milliseconds: 460))
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              builder: (context, centre, _) {
                final stretch =
                    1 + ((centre - target).abs() / slot).clamp(0.0, 0.9);
                return Stack(
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(child: CustomPaint(
                        painter: _GooeyTabPainter(
                          centre: centre,
                          radius: 22,
                          slot: slot,
                          stretch: stretch,
                          gradient: context.springFlood,
                        ),
                      )),
                    ),
                    Positioned.fill(
                      child: tabLabels(widget.labels,
                          selectedColor: Colors.white),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    ));
  }
}

class _GooeyTabPainter extends CustomPainter {
  const _GooeyTabPainter({
    required this.centre,
    required this.radius,
    required this.stretch,
    required this.gradient,
    required this.slot,
  });

  final double centre;
  final double slot;
  final double radius;
  final double stretch;
  final LinearGradient gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final t = (stretch - 1).clamp(0.0, 0.9) / 0.9; // 0 rest, 1 travelling
    final cy = size.height / 2;
    final rect = Rect.fromCenter(
      center: Offset(centre, cy),
      width: slot - 10,
      height: radius * 2,
    );
    final paint = Paint()..shader = gradient.createShader(
        Rect.fromLTWH(0, 0, size.width, size.height));
    if (t < 0.03) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(radius)), paint);
      return;
    }
    // Two blobs split apart with a thinning metaball bridge between.
    final sep = (slot * 0.55) * t;
    final r = radius * (1 - 0.18 * t);
    // Clamp so blobs never overflow the bar ends.
    final cx = centre.clamp(r + sep / 2 + 4, size.width - r - sep / 2 - 4);
    final left = Offset(cx - sep / 2, cy);
    final right = Offset(cx + sep / 2, cy);
    final bridgeH = r * 2 * (1 - 0.72 * t);
    final bridge = Path()
      ..moveTo(left.dx, cy - bridgeH / 2)
      ..quadraticBezierTo(cx, cy - bridgeH * 0.18, right.dx, cy - bridgeH / 2)
      ..lineTo(right.dx, cy + bridgeH / 2)
      ..quadraticBezierTo(cx, cy + bridgeH * 0.18, left.dx, cy + bridgeH / 2)
      ..close();
    canvas.drawPath(bridge, paint);
    canvas.drawCircle(left, r, paint);
    canvas.drawCircle(right, r * 0.92, paint);
  }

  @override
  bool shouldRepaint(_GooeyTabPainter old) =>
      old.centre != centre || old.stretch != stretch || old.slot != slot;
}

/// Minimal text tabs with a gradient underline that morphs in width
/// and glides between tabs. Drag or tap.
class UnderlineMorphTabs extends StatefulWidget {
  /// Creates underline morph tabs.
  const UnderlineMorphTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels, left to right.
  final List<String> labels;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<UnderlineMorphTabs> createState() => _UnderlineMorphTabsState();
}

class _UnderlineMorphTabsState extends State<UnderlineMorphTabs>
    with _TabDrag<UnderlineMorphTabs> {
  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, child: SizedBox(
      height: 52,
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final centre = dragX ?? (widget.index * slot + slot / 2);
          final lineW = dragX == null ? slot * 0.52 : slot * 0.78;
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 6,
                  child: Container(
                    height: 2,
                    color: context.springMutedIcon.withValues(alpha: 0.25),
                  ),
                ),
                AnimatedPositioned(
                  duration: dragX == null
                      ? _navDuration(context, const Duration(milliseconds: 420))
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  left: (centre - lineW / 2)
                      .clamp(0.0, c.maxWidth - lineW),
                  bottom: 4,
                  width: lineW,
                  height: 5,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: context.springFlood,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: tabLabels(widget.labels,
                        selectedColor: context.springPrimary, fontSize: 15),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ));
  }
}

/// Icon tabs where the selected tab expands to reveal its label inside
/// a gradient pill; the others stay icon-only.
class IconExpandTabs extends StatefulWidget {
  /// Creates icon expand tabs.
  const IconExpandTabs({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
    this.iconSize,
  });

  /// Tab items (icon and label), left to right.
  final List<NavItem> items;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<IconExpandTabs> createState() => _IconExpandTabsState();
}

class _IconExpandTabsState extends State<IconExpandTabs> {
  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: Container(
      height: 58,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: context.springSurface,
        border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < widget.items.length; i++)
            Expanded(
              flex: i == widget.index ? 22 : 10,
              child: _NavItemAccess(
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
                child: PressScale(
                  onTap: () {
                    if (i != widget.index) widget.onChanged(i);
                  },
                child: AnimatedContainer(
                  duration: _navDuration(context, const Duration(milliseconds: 420)),
                  curve: Curves.easeOutCubic,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient:
                        i == widget.index ? context.springFlood : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        widget.items[i].icon,
                        size: (widget.iconSize ?? 22),
                        color: i == widget.index
                            ? Colors.white
                            : context.springMutedIcon,
                      ),
                      if (i == widget.index) ...[
                        const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              widget.items[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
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
              ),
            ),
        ],
      ),
    ));
  }
}

/// Separate pill tabs with a gradient pill that slides underneath the
/// labels. Drag or tap.
class PillSlideTabs extends StatefulWidget {
  /// Creates pill slide tabs.
  const PillSlideTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels, left to right.
  final List<String> labels;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<PillSlideTabs> createState() => _PillSlideTabsState();
}

class _PillSlideTabsState extends State<PillSlideTabs>
    with _TabDrag<PillSlideTabs> {
  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, child: SizedBox(
      height: 50,
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final centre = dragX ?? (widget.index * slot + slot / 2);
          final pillW = slot - 10;
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: Stack(
              children: [
                for (var i = 0; i < widget.labels.length; i++)
                  Positioned(
                    left: i * slot + 5,
                    top: 3,
                    width: pillW,
                    height: 44,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: context.springSurface,
                        border: Border.all(
                          color: context.springPrimary
                              .withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                  ),
                AnimatedPositioned(
                  duration: dragX == null
                      ? _navDuration(context, const Duration(milliseconds: 420))
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  left: (centre - pillW / 2)
                      .clamp(5.0, c.maxWidth - pillW - 5),
                  top: 3,
                  width: pillW,
                  height: 44,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: context.springFlood,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: tabLabels(widget.labels,
                      selectedColor: Colors.white),
                ),
              ],
            ),
          );
        },
      ),
    ));
  }
}

/// iOS-style segmented control on frosted glass: an opaque card thumb
/// slides between segments with hairline dividers. Drag or tap.
class SegmentedGlassTabs extends StatefulWidget {
  /// Creates segmented glass tabs.
  const SegmentedGlassTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Segment labels, left to right.
  final List<String> labels;

  /// Selected segment index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<SegmentedGlassTabs> createState() => _SegmentedGlassTabsState();
}

class _SegmentedGlassTabsState extends State<SegmentedGlassTabs>
    with _TabDrag<SegmentedGlassTabs> {
  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, child: GlassBox(
      radius: 16,
      padding: const EdgeInsets.all(4),
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final centre = dragX ?? (widget.index * slot + slot / 2);
          final thumbW = slot - 8;
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: SizedBox(
              height: 42,
              child: Stack(
                children: [
                  for (var i = 1; i < widget.labels.length; i++)
                    Positioned(
                      left: i * slot - 0.5,
                      top: 9,
                      width: 1,
                      height: 24,
                      child: AnimatedOpacity(
                        duration: _navDuration(context, const Duration(milliseconds: 200)),
                        opacity: ((i * slot) - centre).abs() < slot * 0.75
                            ? 0
                            : 1,
                        child: Container(
                          color: context.springMutedIcon
                              .withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                  AnimatedPositioned(
                    duration: dragX == null
                        ? _navDuration(context, const Duration(milliseconds: 380))
                        : Duration.zero,
                    curve: Curves.easeOutCubic,
                    left: (centre - thumbW / 2)
                        .clamp(2.0, c.maxWidth - thumbW - 2),
                    top: 0,
                    width: thumbW,
                    height: 42,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: context.springOpaqueCard,
                        border: Border.all(
                          color: context.springPrimary
                              .withValues(alpha: 0.30),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: tabLabels(widget.labels,
                        selectedColor: context.springPrimary),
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

/// Tabs where labels are pulled magnetically toward the finger and the
/// selection snaps into place with a spring. Drag or tap.
class MagneticSnapTabs extends StatefulWidget {
  /// Creates magnetic snap tabs.
  const MagneticSnapTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels, left to right.
  final List<String> labels;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<MagneticSnapTabs> createState() => _MagneticSnapTabsState();
}

class _MagneticSnapTabsState extends State<MagneticSnapTabs>
    with _TabDrag<MagneticSnapTabs> {
  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, child: SizedBox(
      height: 60,
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final target = widget.index * slot + slot / 2;
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: dragX ?? target),
              duration: dragX == null
                  ? _navDuration(context, const Duration(milliseconds: 520))
                  : Duration.zero,
              curve: Curves.elasticOut,
              builder: (context, centre, _) {
                return Stack(
                  children: [
                    // No pill: only a small dot under the selected label.
                    Positioned(
                      left: centre - 4,
                      bottom: 4,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: context.springFlood,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < widget.labels.length; i++)
                          Expanded(
                            child: _NavItemAccess(
                              label: widget.labels[i],
                              selected: i == widget.index,
                              onActivate: () => selectTab(i),
                              onNext: () => selectTab(
                                (i + 1)
                                    .clamp(0, widget.labels.length - 1),
                              ),
                              onPrevious: () => selectTab(
                                (i - 1)
                                    .clamp(0, widget.labels.length - 1),
                              ),
                              canNext: i < widget.labels.length - 1,
                              canPrevious: i > 0,
                              child: Builder(
                                builder: (context) {
                                final home = i * slot + slot / 2;
                                final pull =
                                    ((centre - home) / slot).clamp(-1.0, 1.0);
                                final near = 1 - pull.abs();
                                return Center(
                                  child: Transform.translate(
                                    offset: Offset(pull * 16 * near, 0),
                                    child: Transform.scale(
                                      scale: 1 + 0.28 * near,
                                      child: Text(
                                        widget.labels[i],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: i == widget.index
                                                ? context.springPrimary
                                                : context.springMutedIcon,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    ));
  }
}

/// Tabs where a liquid wave fills the selected pill from the bottom,
/// sloshing as it travels between tabs. Drag or tap.
class WaveFillTabs extends StatefulWidget {
  /// Creates wave fill tabs.
  const WaveFillTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels, left to right.
  final List<String> labels;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<WaveFillTabs> createState() => _WaveFillTabsState();
}

class _WaveFillTabsState extends State<WaveFillTabs>
    with _TabDrag<WaveFillTabs>, SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _wave.duration = _navDuration(
      context,
      const Duration(milliseconds: 1600),
    );
    // The slosh repeats forever; reduced motion and lite quality
    // hold it still instead of burning frames.
    final still = context.springMotion.shouldReduceMotion(context) ||
        context.springQuality == SpringMotionQuality.lite;
    if (still) {
      _wave.stop();
    } else if (!_wave.isAnimating) {
      _wave.repeat();
    }
  }

  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, child: SizedBox(
      height: 56,
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: Row(
              children: [
                for (var i = 0; i < widget.labels.length; i++)
                  Expanded(
                    child: _NavItemAccess(
                      label: widget.labels[i],
                      selected: i == widget.index,
                      onActivate: () => selectTab(i),
                      onNext: () => selectTab(
                        (i + 1).clamp(0, widget.labels.length - 1),
                      ),
                      onPrevious: () => selectTab(
                        (i - 1).clamp(0, widget.labels.length - 1),
                      ),
                      canNext: i < widget.labels.length - 1,
                      canPrevious: i > 0,
                      child: Container(
                        margin:
                            const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: context.springPrimary
                              .withValues(alpha: i == widget.index ? 0.9 : 0.35),
                          width: 1.6,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(
                                    end: i == widget.index ? 0.92 : 0.0),
                                duration: _navDuration(
                                  context,
                                  const Duration(milliseconds: 650),
                                ),
                                curve: Curves.easeOutCubic,
                                builder: (context, level, _) =>
                                    AnimatedBuilder(
                                  animation: _wave,
                                  builder: (context, _) => RepaintBoundary(child: CustomPaint(
                                    painter: _WaveFillPainter(
                                      phase: _wave.value * math.pi * 2,
                                      level: level,
                                      gradient: context.springFlood,
                                    ),
                                  )),
                                ),
                              ),
                            ),
                              Center(
                                child: Text(
                                  widget.labels[i],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: i == widget.index
                                        ? Colors.white
                                        : context.springMutedIcon,
                                  ),
                                ),
                              ),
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
      ),
    ));
  }
}

class _WaveFillPainter extends CustomPainter {
  const _WaveFillPainter({required this.phase, required this.level, required this.gradient});

  final double phase;
  final double level;
  final LinearGradient gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x += 4) {
      final y = size.height * (1 - level) +
          math.sin(phase + x / size.width * math.pi * 2) * 4;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
        path, Paint()..shader = gradient.createShader(rect));
  }

  @override
  bool shouldRepaint(_WaveFillPainter old) => old.phase != phase || old.level != level;
}

/// Minimal text tabs with a gradient dot that orbits under the labels,
/// arcing between tabs like a small planet. Drag or tap.
class OrbitDotTabs extends StatefulWidget {
  /// Creates orbit dot tabs.
  const OrbitDotTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels, left to right.
  final List<String> labels;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<OrbitDotTabs> createState() => _OrbitDotTabsState();
}

class _OrbitDotTabsState extends State<OrbitDotTabs>
    with _TabDrag<OrbitDotTabs>, SingleTickerProviderStateMixin {
  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _orbit.duration = _navDuration(
      context,
      const Duration(milliseconds: 2400),
    );
    final still = context.springMotion.shouldReduceMotion(context) ||
        context.springQuality == SpringMotionQuality.lite;
    if (still) {
      _orbit.stop();
    } else if (!_orbit.isAnimating) {
      _orbit.repeat();
    }
  }

  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  void dispose() {
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, child: SizedBox(
      height: 64,
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final target = widget.index * slot + slot / 2;
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: dragX ?? target),
              duration: dragX == null
                  ? _navDuration(context, const Duration(milliseconds: 460))
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              builder: (context, centre, _) {
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Faint elliptical orbit ring around selected label.
                    Positioned(
                      left: centre - slot * 0.44,
                      top: 6,
                      width: slot * 0.88,
                      height: 52,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: context.springPrimary
                                .withValues(alpha: 0.35),
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _orbit,
                      builder: (context, _) {
                        final a = _orbit.value * math.pi * 2;
                        final dx = centre + math.cos(a) * slot * 0.44;
                        final dy = 32 + math.sin(a) * 26;
                        return Positioned(
                          left: dx - 6,
                          top: dy - 6,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: context.springFlood,
                            ),
                          ),
                        );
                      },
                    ),
                    Positioned.fill(
                      child: tabLabels(widget.labels,
                          selectedColor: context.springPrimary,
                          fontSize: 15),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    ));
  }
}

/// Tabs whose selected label flips in 3D over a sliding gradient pill.
///
/// Tap a tab or drag across the bar. The pill glides with an ease-out
/// curve while the newly selected label performs a single smooth
/// rotateX flip, settling flat and fully readable.
class Flip3DTabs extends StatefulWidget {
  /// Creates flip 3D tabs.
  const Flip3DTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels, left to right.
  final List<String> labels;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<Flip3DTabs> createState() => _Flip3DTabsState();
}

class _Flip3DTabsState extends State<Flip3DTabs>
    with _TabDrag<Flip3DTabs>, SingleTickerProviderStateMixin {
  bool _reduceMotion = false;
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: 1,
  );

  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  void didUpdateWidget(Flip3DTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && !_reduceMotion) {
      _flip.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _flip.duration = _navDuration(
      context,
      const Duration(milliseconds: 560),
    );
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _reduceMotion =
        context.springMotion.shouldReduceMotion(context);
    return springCustomize(color: widget.color, height: widget.height, child: Container(
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: context.springSurface,
        border: Border.all(
          color: context.springPrimary.withValues(alpha: 0.18),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final target = widget.index * slot + slot / 2;
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: dragX ?? target),
              duration: dragX == null
                  ? _navDuration(context, const Duration(milliseconds: 420))
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              builder: (context, centre, _) {
                final pillW = math.max(0.0, slot - 8);
                final left =
                    (centre - pillW / 2).clamp(4.0, c.maxWidth - pillW - 4);
                return Stack(
                  children: [
                    Positioned(
                      left: left,
                      top: 4,
                      width: pillW,
                      height: 50,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: context.springFlood,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Row(
                        children: [
                          for (var i = 0; i < widget.labels.length; i++)
                            Expanded(
                              child: _NavItemAccess(
                                label: widget.labels[i],
                                selected: i == widget.index,
                                onActivate: () => selectTab(i),
                                onNext: () => selectTab(
                                  (i + 1)
                                      .clamp(0, widget.labels.length - 1),
                                ),
                                onPrevious: () => selectTab(
                                  (i - 1)
                                      .clamp(0, widget.labels.length - 1),
                                ),
                                canNext: i < widget.labels.length - 1,
                                canPrevious: i > 0,
                                child: _label(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    ));
  }

  Widget _label(int i) {
    final selected = i == widget.index;
    final text = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          widget.labels[i],
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : context.springMutedIcon,
          ),
        ),
      ),
    );
    if (!selected) return Center(child: text);
    return Center(
      child: AnimatedBuilder(
        animation: _flip,
        builder: (context, child) {
          final t = Curves.easeOutCubic.transform(_flip.value);
          final angle = math.sin(t * math.pi) * -1.15;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateX(angle),
            child: child,
          );
        },
        child: text,
      ),
    );
  }
}

/// Minimal tabs with a gradient dot riding an elastic rope under the
/// labels. The rope stretches and sags as the dot travels, then
/// settles with a soft elastic ease. Tap or drag.
class ElasticRopeTabs extends StatefulWidget {
  /// Creates elastic rope tabs.
  const ElasticRopeTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels, left to right.
  final List<String> labels;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<ElasticRopeTabs> createState() => _ElasticRopeTabsState();
}

class _ElasticRopeTabsState extends State<ElasticRopeTabs>
    with _TabDrag<ElasticRopeTabs> {
  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, child: SizedBox(
      height: 68,
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final target = widget.index * slot + slot / 2;
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: dragX ?? target),
              duration: dragX == null
                  ? _navDuration(context, const Duration(milliseconds: 680))
                  : Duration.zero,
              curve: Curves.elasticOut,
              builder: (context, rawCentre, _) {
                final centre =
                    rawCentre.clamp(slot / 2, c.maxWidth - slot / 2);
                return Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 4,
                      height: 36,
                      child: tabLabels(widget.labels,
                          selectedColor: context.springPrimary,
                          fontSize: 15),
                    ),
                    Positioned.fill(
                      child: RepaintBoundary(child: CustomPaint(
                        painter: _ElasticRopePainter(
                          centre: centre,
                          color: context.springPrimary,
                          gradient: context.springFlood,
                        ),
                      )),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    ));
  }
}

class _ElasticRopePainter extends CustomPainter {
  const _ElasticRopePainter({
    required this.centre,
    required this.color,
    required this.gradient,
  });

  final double centre;
  final Color color;
  final LinearGradient gradient;

  @override
  void paint(Canvas canvas, Size size) {
    const y = 52.0;
    final dot = Offset(centre, y + 4);
    final rope = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(10, y)
      ..quadraticBezierTo(centre / 2, y + 10, dot.dx, dot.dy)
      ..quadraticBezierTo(
          centre + (size.width - centre) / 2, y + 10, size.width - 10, y);
    canvas.drawPath(path, rope);
    for (final anchor in [const Offset(10, y), Offset(size.width - 10, y)]) {
      canvas.drawCircle(
          anchor, 3, Paint()..color = color.withValues(alpha: 0.7));
    }
    final rect = Rect.fromCircle(center: dot, radius: 8);
    canvas.drawCircle(
        dot, 8, Paint()..shader = gradient.createShader(rect));
    canvas.drawCircle(
        dot + const Offset(-2.5, -2.5),
        2.2,
        Paint()..color = Colors.white.withValues(alpha: 0.85));
  }

  @override
  bool shouldRepaint(_ElasticRopePainter old) =>
      old.centre != centre || old.color != color || old.gradient != gradient;
}

/// Tabs with a sliding gradient pill that bursts into small palette
/// particles every time the selection changes. Tap or drag; the
/// burst stays inside the widget bounds.
class ParticleBurstTabs extends StatefulWidget {
  /// Creates particle burst tabs.
  const ParticleBurstTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels, left to right.
  final List<String> labels;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<ParticleBurstTabs> createState() => _ParticleBurstTabsState();
}

class _ParticleBurstTabsState extends State<ParticleBurstTabs>
    with _TabDrag<ParticleBurstTabs>, SingleTickerProviderStateMixin {
  bool _reduceMotion = false;
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 680),
    value: 1,
  );

  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  void didUpdateWidget(ParticleBurstTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && !_reduceMotion) {
      _burst.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _burst.duration = _navDuration(
      context,
      const Duration(milliseconds: 680),
    );
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _reduceMotion =
        context.springMotion.shouldReduceMotion(context);
    return springCustomize(color: widget.color, height: widget.height, child: SizedBox(
      height: 84,
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final target = widget.index * slot + slot / 2;
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: dragX ?? target),
              duration: dragX == null
                  ? _navDuration(context, const Duration(milliseconds: 440))
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              builder: (context, centre, _) {
                final pillW = math.max(0.0, slot - 8);
                final left =
                    (centre - pillW / 2).clamp(4.0, c.maxWidth - pillW - 4);
                return Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 13,
                      height: 58,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: context.springSurface,
                          border: Border.all(
                            color: context.springPrimary
                                .withValues(alpha: 0.18),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: left,
                      top: 17,
                      width: pillW,
                      height: 50,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: context.springFlood,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 13,
                      height: 58,
                      child: tabLabels(widget.labels,
                          selectedColor: Colors.white, fontSize: 14),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _burst,
                          builder: (context, _) => RepaintBoundary(child: CustomPaint(
                              painter: _BurstPainter(
                                centre: Offset(target, 42),
                                progress: _burst.value,
                                primary: context.springPrimary,
                                accent: context.springAccent,
                                // Lite quality bursts fewer particles.
                                count: context.springQuality ==
                                        SpringMotionQuality.lite
                                    ? 8
                                    : 18,
                              ),
                          )),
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
    ));
  }
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter({
    required this.centre,
    required this.progress,
    required this.primary,
    required this.accent,
    this.count = 18,
  });

  final Offset centre;
  final double progress;
  final Color primary;
  final Color accent;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final eased = Curves.easeOutCubic.transform(progress);
    for (var i = 0; i < count; i++) {
      final angle = i / count * math.pi * 2 + (i.isEven ? 0.18 : -0.12);
      final distance = 18 + (i % 5) * 7.0;
      final raw = centre +
          Offset(math.cos(angle) * distance * eased,
              math.sin(angle) * distance * 0.72 * eased);
      final pos = Offset(
        raw.dx.clamp(5.0, size.width - 5),
        raw.dy.clamp(5.0, size.height - 5),
      );
      final fade = (1 - progress).clamp(0.0, 1.0);
      final radius = (2.6 - (i % 3) * 0.5) * fade + 0.4;
      canvas.drawCircle(
        pos,
        radius,
        Paint()
          ..color = (i.isEven ? primary : accent)
              .withValues(alpha: 0.9 * fade),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) =>
      old.progress != progress ||
      old.centre != centre ||
      old.primary != primary ||
      old.accent != accent ||
      old.count != count;
}

/// Tabs whose selected label scrambles in character by character,
/// resolving left to right into the real word. Tap or drag.
class TextScrambleTabs extends StatefulWidget {
  /// Creates text scramble tabs.
  const TextScrambleTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels, left to right.
  final List<String> labels;

  /// Selected tab index.
  final int index;

  /// Called with the new index on tap or drag.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<TextScrambleTabs> createState() => _TextScrambleTabsState();
}

class _TextScrambleTabsState extends State<TextScrambleTabs>
    with _TabDrag<TextScrambleTabs>, SingleTickerProviderStateMixin {
  bool _reduceMotion = false;
  static const _glyphs = '#%&@\$*+=<>/';

  late final AnimationController _scramble = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
    value: 1,
  );

  @override
  int get tabCount => widget.labels.length;
  @override
  int get tabIndex => widget.index;
  @override
  ValueChanged<int> get tabChanged => widget.onChanged;

  @override
  void didUpdateWidget(TextScrambleTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && !_reduceMotion) {
      _scramble.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scramble.duration = _navDuration(
      context,
      const Duration(milliseconds: 620),
    );
  }

  @override
  void dispose() {
    _scramble.dispose();
    super.dispose();
  }

  String _scrambled(String label, double t) {
    if (t >= 1) return label;
    final resolved = (t * label.length).floor();
    final tick = (t * 24).floor();
    final buffer = StringBuffer();
    for (var i = 0; i < label.length; i++) {
      final ch = label[i];
      if (ch == ' ' || i < resolved) {
        buffer.write(ch);
      } else {
        buffer.write(_glyphs[(i * 7 + tick * 3) % _glyphs.length]);
      }
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    _reduceMotion =
        context.springMotion.shouldReduceMotion(context);
    return springCustomize(color: widget.color, height: widget.height, child: Container(
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: context.springSurface,
        border: Border.all(
          color: context.springPrimary.withValues(alpha: 0.22),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / widget.labels.length;
          final target = widget.index * slot + slot / 2;
          return tabGesture(
            slot: slot,
            width: c.maxWidth,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: dragX ?? target),
              duration: dragX == null
                  ? _navDuration(context, const Duration(milliseconds: 420))
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              builder: (context, centre, _) {
                final pillW = math.max(0.0, slot - 8);
                final left =
                    (centre - pillW / 2).clamp(4.0, c.maxWidth - pillW - 4);
                return Stack(
                  children: [
                    Positioned(
                      left: left,
                      top: 4,
                      width: pillW,
                      height: 50,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color:
                              context.springPrimary.withValues(alpha: 0.14),
                          border: Border.all(
                            color: context.springPrimary
                                .withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _scramble,
                        builder: (context, _) {
                          final t =
                              Curves.easeOutCubic.transform(_scramble.value);
                          return Row(
                            children: [
                              for (var i = 0;
                                  i < widget.labels.length;
                                  i++)
                                Expanded(
                                  child: _NavItemAccess(
                                    // Announced as the real word,
                                    // never the scramble glyphs.
                                    label: widget.labels[i],
                                    selected: i == widget.index,
                                    onActivate: () => selectTab(i),
                                    onNext: () => selectTab(
                                      (i + 1).clamp(
                                          0, widget.labels.length - 1),
                                    ),
                                    onPrevious: () => selectTab(
                                      (i - 1).clamp(
                                          0, widget.labels.length - 1),
                                    ),
                                    canNext:
                                        i < widget.labels.length - 1,
                                    canPrevious: i > 0,
                                    child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          i == widget.index
                                              ? _scrambled(
                                                  widget.labels[i], t)
                                              : widget.labels[i],
                                          maxLines: 1,
                                          softWrap: false,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.4,
                                              color: i == widget.index
                                                  ? context.springPrimary
                                                  : context
                                                      .springMutedIcon,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    ));
  }
}

