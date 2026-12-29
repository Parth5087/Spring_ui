part of 'navigation.dart';

// ===========================================================================
// Navigation bar variants
// ===========================================================================

Widget _navBadge(int badge) {
  if (badge <= 0) return const SizedBox.shrink();
  return Positioned(
    top: -4,
    right: -8,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: SpringColors.danger,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text('$badge',
          style: const TextStyle(
              color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
    ),
  );
}

/// A floating pill navigation bar where the selected item expands to
/// reveal its label with a springy width animation.
class FloatingPillNavBar extends StatelessWidget {
  /// Creates a floating pill navigation bar.
  const FloatingPillNavBar({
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
    return springCustomize(color: color, height: height, iconSize: iconSize, child: Center(
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: context.springCard,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: SpringColors.primary.withValues(alpha: 0.18)),
          boxShadow: [
            BoxShadow(
              color: SpringColors.deep.withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++)
              _NavItemAccess(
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
                child: AnimatedContainer(
                  duration: _navDuration(context, Duration(milliseconds: 380)),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.symmetric(
                      horizontal: i == index ? 16 : 12, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: i == index ? context.springFlood : null,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(items[i].icon,
                              size: (iconSize ?? 22),
                              color: i == index
                                  ? Colors.white
                                  : context.springMutedIcon),
                          _navBadge(items[i].badge),
                        ],
                      ),
                      AnimatedSize(
                        duration: _navDuration(context, const Duration(milliseconds: 380)),
                        curve: Curves.easeOutCubic,
                        child: i == index
                            ? Padding(
                                padding: const EdgeInsets.only(left: 7),
                                child: Text(items[i].label,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800)),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ));
  }
}

/// A clean navigation bar with an animated dot that glides under the
/// selected icon.
class DotIndicatorNavBar extends StatelessWidget {
  /// Creates a dot-indicator navigation bar.
  const DotIndicatorNavBar({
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
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: context.springCard,
        borderRadius: BorderRadius.circular(24),
        border:
            Border.all(color: SpringColors.primary.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: SpringColors.deep.withValues(alpha: 0.10),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slot = constraints.maxWidth / items.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: _navDuration(context, const Duration(milliseconds: 420)),
                curve: Curves.easeOutCubic,
                left: slot * index + slot / 2 - 3,
                bottom: 0,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: SpringColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Row(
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
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Center(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                AnimatedScale(
                                  scale: i == index ? 1.15 : 1,
                                  duration: _navDuration(context, const Duration(milliseconds: 300)),
                                  curve: Curves.easeOutBack,
                                  child: Icon(items[i].icon,
                                      size: (iconSize ?? 24),
                                      color: i == index
                                          ? context.springPrimary
                                          : context.springMutedIcon),
                                ),
                                _navBadge(items[i].badge),
                              ],
                            ),
                          ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ));
  }
}

/// A navigation bar with a raised gradient action button in the centre
/// and two destinations on each side.
class CenterFabNavBar extends StatefulWidget {
  /// Creates a centre-FAB navigation bar. [items] should hold four
  /// destinations; the centre button is separate.
  const CenterFabNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    required this.onCenterTap,
    this.centerIcon = Icons.add_rounded,
    this.color,
    this.height,
    this.iconSize,
  });

  /// The four destinations shown around the centre button.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is tapped.
  final ValueChanged<int> onChanged;

  /// Called when the centre action button is tapped.
  final VoidCallback onCenterTap;

  /// Icon shown in the centre button.
  final IconData centerIcon;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  State<CenterFabNavBar> createState() => _CenterFabNavBarState();
}

class _CenterFabNavBarState extends State<CenterFabNavBar> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final index = widget.index;
    final onChanged = widget.onChanged;
    final centerIcon = widget.centerIcon;
    Widget slot(int i) => Expanded(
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
            child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedScale(
                    scale: i == index ? 1.15 : 1,
                    duration: _navDuration(context, const Duration(milliseconds: 300)),
                    curve: Curves.easeOutBack,
                    child: Icon(items[i].icon,
                        size: (widget.iconSize ?? 25),
                        color: i == index
                            ? context.springPrimary
                            : context.springMutedIcon),
                  ),
                  _navBadge(items[i].badge),
                ],
              ),
              ),
            ),
          ),
        );
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          height: 64,
          decoration: BoxDecoration(
            color: context.springCard,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
                color: SpringColors.primary.withValues(alpha: 0.14)),
            boxShadow: [
              BoxShadow(
                color: SpringColors.deep.withValues(alpha: 0.12),
                blurRadius: 22,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Row(
            children: [
              slot(0),
              slot(1),
              const SizedBox(width: 76),
              slot(2),
              slot(3),
            ],
          ),
        ),
        Positioned(
          top: -20,
          child: _NavItemAccess(
            label: _open ? 'Close centre action' : 'Open centre action',
            selected: _open,
            onActivate: () {
              SpringHaptics.selection();
              setState(() => _open = !_open);
              widget.onCenterTap();
            },
            child: PressScale(
              onTap: () {
                setState(() => _open = !_open);
                widget.onCenterTap();
              },
            child: AnimatedContainer(
              duration: _navDuration(context, const Duration(milliseconds: 420)),
              curve: Curves.easeOutBack,
              width: _open ? 64 : 58,
              height: _open ? 64 : 58,
              decoration: BoxDecoration(
                gradient: context.springFlood,
                shape: BoxShape.circle,
                // Transparent glass rim instead of a solid border.
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: context.springPrimary
                        .withValues(alpha: _open ? 0.55 : 0.35),
                    blurRadius: _open ? 26 : 18,
                    spreadRadius: _open ? 6 : 2,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: AnimatedRotation(
                turns: _open ? 0.125 : 0,
                duration: _navDuration(context, const Duration(milliseconds: 420)),
                curve: Curves.easeOutBack,
                child: Icon(centerIcon, color: Colors.white, size: (widget.iconSize ?? 28)),
              ),
              ),
            ),
          ),
        ),
      ],
    ));
  }
}

/// A navigation bar that always shows icon and label, with a soft pill
/// background sliding behind the selected item. Drag across it too.
class LabelNavBar extends StatefulWidget {
  /// Creates a labelled navigation bar with a sliding pill.
  const LabelNavBar({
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
  State<LabelNavBar> createState() => _LabelNavBarState();
}

class _LabelNavBarState extends State<LabelNavBar> {
  int? _dragIndex;

  @override
  Widget build(BuildContext context) {
    final active = _dragIndex ?? widget.index;
    return springCustomize(color: widget.color, height: widget.height, iconSize: widget.iconSize, child: Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: context.springSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.14)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slot = constraints.maxWidth / widget.items.length;
          void pick(double dx) {
            final i = (dx / slot).floor().clamp(0, widget.items.length - 1);
            if (i != _dragIndex) {
              SpringHaptics.selection();
              setState(() => _dragIndex = i);
            }
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (d) => pick(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
            onHorizontalDragEnd: (_) {
              if (_dragIndex != null) widget.onChanged(_dragIndex!);
              setState(() => _dragIndex = null);
            },
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: _navDuration(context, const Duration(milliseconds: 420)),
                  curve: Curves.easeOutCubic,
                  left: slot * active,
                  top: 0,
                  bottom: 0,
                  width: slot,
                  child: Container(
                    decoration: BoxDecoration(
                      color: context.springOpaqueCard,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: SpringColors.deep.withValues(alpha: 0.14),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < widget.items.length; i++)
                      Expanded(
                        child: _NavItemAccess(
                          label: _navItemLabel(widget.items[i]),
                          selected: i == widget.index,
                          onActivate: () {
                            SpringHaptics.selection();
                            widget.onChanged(i);
                          },
                          onNext: () => widget.onChanged(
                            (i + 1).clamp(0, widget.items.length - 1),
                          ),
                          onPrevious: () => widget.onChanged(
                            (i - 1).clamp(0, widget.items.length - 1),
                          ),
                          canNext: i < widget.items.length - 1,
                          canPrevious: i > 0,
                          child: PressScale(
                            onTap: () => widget.onChanged(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Icon(widget.items[i].icon,
                                        size: (widget.iconSize ?? 22),
                                        color: i == active
                                            ? context.springPrimary
                                            : context.springMutedIcon),
                                    _navBadge(widget.items[i].badge),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(widget.items[i].label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: i == active
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: i == active
                                            ? context.springPrimary
                                            : context.springMutedIcon)),
                              ],
                            ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    ));
  }
}

/// A segmented top navigation control with a sliding gradient thumb.
/// Drag across it or tap a segment.
class TopSegmentNav extends StatefulWidget {
  /// Creates a segmented top navigation control.
  const TopSegmentNav({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.color,
    this.height,
  });

  /// Segment labels.
  final List<String> labels;

  /// Index of the selected segment.
  final int index;

  /// Called with the new index when a segment is chosen.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<TopSegmentNav> createState() => _TopSegmentNavState();
}

class _TopSegmentNavState extends State<TopSegmentNav> {
  int? _dragIndex;

  @override
  Widget build(BuildContext context) {
    final active = _dragIndex ?? widget.index;
    return springCustomize(color: widget.color, height: widget.height, child: Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: context.springSurface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.14)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slot = constraints.maxWidth / widget.labels.length;
          void pick(double dx) {
            final i = (dx / slot).floor().clamp(0, widget.labels.length - 1);
            if (i != _dragIndex) {
              SpringHaptics.selection();
              setState(() => _dragIndex = i);
            }
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (d) => pick(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
            onHorizontalDragEnd: (_) {
              if (_dragIndex != null) widget.onChanged(_dragIndex!);
              setState(() => _dragIndex = null);
            },
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: _navDuration(context, const Duration(milliseconds: 420)),
                  curve: Curves.easeOutCubic,
                  left: slot * active,
                  top: 0,
                  bottom: 0,
                  width: slot,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: context.springFlood,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color:
                              SpringColors.primary.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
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
                          onActivate: () {
                            SpringHaptics.selection();
                            widget.onChanged(i);
                          },
                          onNext: () => widget.onChanged(
                            (i + 1).clamp(0, widget.labels.length - 1),
                          ),
                          onPrevious: () => widget.onChanged(
                            (i - 1).clamp(0, widget.labels.length - 1),
                          ),
                          canNext: i < widget.labels.length - 1,
                          canPrevious: i > 0,
                          child: PressScale(
                            onTap: () => widget.onChanged(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: _navDuration(context, const Duration(milliseconds: 300)),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: i == active
                                      ? Colors.white
                                      : context.springSubInk,
                                ),
                                child: Text(
                                  widget.labels[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ),
                          ),
                        ),
                      ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    ));
  }
}

/// A vertical icon rail for tablets and desktop layouts, with a sliding
/// indicator pill behind the selected icon.
class SideRailNav extends StatelessWidget {
  /// Creates a vertical side-rail navigation.
  const SideRailNav({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.color,
    this.iconSize,
  });

  /// The destinations shown in the rail.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is tapped.
  final ValueChanged<int> onChanged;
  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;
  /// Base icon size; null keeps the designed size.
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    const slotHeight = 64.0;
    return springCustomize(color: color, iconSize: iconSize, child: Container(
      width: 76,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: context.springCard,
        borderRadius: BorderRadius.circular(28),
        border:
            Border.all(color: SpringColors.primary.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: SpringColors.deep.withValues(alpha: 0.12),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: _navDuration(context, const Duration(milliseconds: 420)),
            curve: Curves.easeOutCubic,
            top: slotHeight * index + 6,
            left: 10,
            right: 10,
            height: slotHeight - 12,
            child: Container(
              decoration: BoxDecoration(
                gradient: context.springFlood,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < items.length; i++)
                SizedBox(
                  height: slotHeight,
                  child: _NavItemAccess(
                    label: _navItemLabel(items[i]),
                    selected: i == index,
                    vertical: true,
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
                    child: Center(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AnimatedScale(
                            scale: i == index ? 1.12 : 1,
                            duration: _navDuration(context, const Duration(milliseconds: 300)),
                            curve: Curves.easeOutBack,
                            child: Icon(items[i].icon,
                                size: (iconSize ?? 24),
                                color: i == index
                                    ? Colors.white
                                    : context.springMutedIcon),
                          ),
                          _navBadge(items[i].badge),
                        ],
                      ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ));
  }
}

