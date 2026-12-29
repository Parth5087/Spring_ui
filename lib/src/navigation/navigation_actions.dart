part of 'navigation.dart';

// ===========================================================================
// ===========================================================================
/// Flat two-stop gradient in a single [color]. Animated containers in
/// the dock/list widgets always paint a gradient (flood when active,
/// flat when not), so state changes lerp gradient-to-gradient and
/// never flash through a gradient-to-colour swap.
LinearGradient _flatGradient(Color color) =>
    LinearGradient(colors: [color, color]);

/// Pagination with a liquid lens and a floating page tooltip.
class PaginationPill extends StatelessWidget {
  const PaginationPill({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onChanged,
    this.visibleCount = 5,
  });

  final int page; // 1-based
  final int totalPages;
  final ValueChanged<int> onChanged;
  final int visibleCount;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveVisible = constraints.maxWidth.isFinite
            ? math.min(
                visibleCount,
                math.max(
                  1,
                  ((constraints.maxWidth - 12) / 44).floor() - 2,
                ),
              )
            : visibleCount;
        final int start = (page - 1)
                .clamp(0, math.max(0, totalPages - effectiveVisible))
                .toInt() +
            1;
        final pages = [
          for (var i = 0;
              i < effectiveVisible && start + i <= totalPages;
              i++)
            start + i
        ];
        final selectedSlot = pages.indexOf(page);
        return Column(
      children: [
        SizedBox(
          height: 34,
          child: LayoutBuilder(
            builder: (context, c) {
              final barWidth = 44.0 + pages.length * 44.0 + 44.0 + 12;
              final slotCentre =
                  (c.maxWidth - barWidth) / 2 + 6 + 44 + selectedSlot * 44 + 22;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: _navDuration(context, const Duration(milliseconds: 520)),
                    curve: Curves.easeOutBack,
                    left: slotCentre - 34,
                    top: 0,
                    child: SpringDecorative(
                      child: Container(
                        width: 68,
                        padding:
                            const EdgeInsets.symmetric(vertical: 5),
                      decoration: BoxDecoration(
                        // Palette gradient (not springSubInk, which is
                        // near-white in dark mode) so the white label
                        // stays readable in both themes.
                        gradient: LinearGradient(
                          colors: [context.springDeep, context.springPrimary],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                        child: Text(
                          'Page $page/$totalPages',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        GlassBox(
          radius: 999,
          padding: const EdgeInsets.all(6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _pageButton(
                context,
                Icons.chevron_left_rounded,
                'Previous page',
                page > 1 ? () => onChanged(page - 1) : null,
              ),
              Stack(
                children: [
                  AnimatedPositioned(
                    duration: _navDuration(context, const Duration(milliseconds: 540)),
                    curve: Curves.easeOutBack,
                    left: selectedSlot * 44.0,
                    top: 0,
                    bottom: 0,
                    width: 44,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: context.springFlood,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final p in pages)
                        _NavItemAccess(
                          label: 'Page $p',
                          selected: p == page,
                          onActivate: () {
                            SpringHaptics.selection();
                            onChanged(p);
                          },
                          onNext: () => onChanged(
                            (p + 1).clamp(1, totalPages),
                          ),
                          onPrevious: () => onChanged(
                            (p - 1).clamp(1, totalPages),
                          ),
                          canNext: p < totalPages,
                          canPrevious: p > 1,
                          child: PressScale(
                            onTap: () => onChanged(p),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: AnimatedScale(
                                scale: p == page ? 1.18 : 1,
                                duration: _navDuration(context, const Duration(milliseconds: 380)),
                                curve: Curves.easeOutBack,
                                  child: Text(
                                    '$p',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: p == page
                                          ? Colors.white
                                          : context.springSubInk
                                              .withValues(alpha: 0.7),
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
              _pageButton(
                context,
                Icons.chevron_right_rounded,
                'Next page',
                page < totalPages ? () => onChanged(page + 1) : null,
              ),
            ],
          ),
        ),
        ],
        );
      },
    );
  }

  Widget _pageButton(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback? onTap,
  ) {
    return _NavItemAccess(
      label: label,
      // Prev/next announce as disabled at the first/last page.
      enabled: onTap != null,
      onActivate: onTap,
      onNext: page < totalPages ? () => onChanged(page + 1) : null,
      onPrevious: page > 1 ? () => onChanged(page - 1) : null,
      canNext: page < totalPages,
      canPrevious: page > 1,
      child: PressScale(
        onTap: onTap,
      child: AnimatedOpacity(
        opacity: onTap == null ? 0.3 : 1,
        duration: _navDuration(context, const Duration(milliseconds: 300)),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              color: onTap == null
                  ? context.springMutedIcon
                  : context.springPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A list row that reveals delete on swipe, with undo.
class SwipeDeleteRow extends StatefulWidget {
  const SwipeDeleteRow({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onDelete,
  });

  final String title;
  final String subtitle;
  final String? trailing;
  final VoidCallback? onDelete;

  @override
  State<SwipeDeleteRow> createState() => _SwipeDeleteRowState();
}

class _SwipeDeleteRowState extends State<SwipeDeleteRow> {
  void _delete() {
    SpringHaptics.medium();
    setState(() {
      _deleted = true;
      _armed = false;
    });
    widget.onDelete?.call();
  }

  double _offset = 0;
  bool _deleted = false;
  bool _armed = false; // past the delete threshold (haptic fired once)

  @override
  Widget build(BuildContext context) {
    if (_deleted) {
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: _navDuration(context, const Duration(milliseconds: 420)),
        curve: Curves.easeOutBack,
        builder: (context, v, child) => Opacity(
          opacity: 0.35 + 0.65 * v.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.96 + 0.04 * v, child: child),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: context.springOpaqueCard,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: SpringColors.danger.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: SpringColors.danger.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.delete_outline_rounded,
                    color: SpringColors.danger, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Trip deleted',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.springInk)),
              ),
              _NavItemAccess(
                label: 'Undo delete',
                minTarget: true,
                onActivate: () {
                  SpringHaptics.selection();
                  setState(() {
                    _deleted = false;
                    _offset = 0;
                    _armed = false;
                  });
                },
                child: PressScale(
                  onTap: () => setState(() {
                    _deleted = false;
                    _offset = 0;
                    _armed = false;
                  }),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: context.springFlood,
                  ),
                    child: const Text('Undo',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final progress = (-_offset / 96).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Positioned.fill(
            child: SpringDecorative(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFB4232A), SpringColors.danger],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 22),
              // The label grows and brightens with the swipe, and pops
              // once the delete threshold is armed.
              child: Transform.scale(
                scale: 0.72 + 0.28 * progress + (_armed ? 0.08 : 0),
                alignment: Alignment.centerRight,
                child: Opacity(
                  opacity: 0.55 + 0.45 * progress,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.delete_rounded, color: Colors.white),
                      SizedBox(width: 6),
                        Text('Delete',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          _NavItemAccess(
            label: widget.trailing == null
                ? '${widget.title}, ${widget.subtitle}'
                : '${widget.title}, ${widget.subtitle}, '
                    '${widget.trailing}',
            // Keyboard/screen-reader alternative to the swipe.
            onActivate: _delete,
            child: GestureDetector(
              excludeFromSemantics: true,
              onHorizontalDragUpdate: (d) {
              setState(
                () => _offset = (_offset + d.delta.dx).clamp(-132.0, 0.0),
              );
              final armed = _offset < -72;
              if (armed != _armed) {
                _armed = armed;
                SpringHaptics.selection();
              }
            },
            onHorizontalDragEnd: (d) {
              final flung = (d.primaryVelocity ?? 0) < -420;
              if (_offset < -72 || (flung && _offset < -28)) {
                _delete();
              } else {
                setState(() {
                  _offset = 0;
                  _armed = false;
                });
              }
            },
            onHorizontalDragCancel: () => setState(() {
              _offset = 0;
              _armed = false;
            }),
            child: AnimatedContainer(
              duration: _offset == 0
                  ? Duration(milliseconds: 380)
                  : Duration.zero,
              curve: Curves.easeOutBack,
              transform: Matrix4.translationValues(_offset, 0, 0),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: context.springOpaqueCard,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: context.springPrimary.withValues(alpha: 0.16)),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep
                        .withValues(alpha: 0.06 + 0.14 * progress),
                    blurRadius: 10 + 14 * progress,
                    offset: Offset(-6 * progress, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: context.springFlood,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: context.springDeep.withValues(alpha: 0.30),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.event_rounded,
                        color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: context.springInk)),
                        Text(widget.subtitle,
                            style: TextStyle(
                                color: context.springSubInk, fontSize: 12)),
                      ],
                    ),
                  ),
                  if (widget.trailing != null)
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: context.springPrimary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(widget.trailing!,
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: context.springIsDark
                                  ? Colors.white
                                  : context.springDeep,
                              fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A search button that expands into a full search field.
class QuickSearchExpand extends StatefulWidget {
  const QuickSearchExpand({super.key, this.onSearch});

  final ValueChanged<String>? onSearch;

  @override
  State<QuickSearchExpand> createState() => _QuickSearchExpandState();
}

class _QuickSearchExpandState extends State<QuickSearchExpand> {
  void _toggleSearch() {
    setState(() {
      _open = !_open;
      if (!_open) {
        _query = '';
        _controller.clear();
      }
    });
    if (_open) {
      _node.requestFocus();
    } else {
      _node.unfocus();
      widget.onSearch?.call('');
    }
  }

  bool _open = false;
  String _query = '';
  final TextEditingController _controller = TextEditingController();
  final FocusNode _node = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Width follows the space actually available (not the screen), so
    // the field never overflows inside a padded card.
    return LayoutBuilder(
      builder: (context, constraints) {
        final openWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width - 40;
        final fieldWidth = (openWidth - 68).clamp(0.0, double.infinity);
        return Align(
          alignment: Alignment.centerRight,
          child: AnimatedContainer(
            duration: _navDuration(context, const Duration(milliseconds: 540)),
            curve: Curves.easeOutCubic,
            width: _open ? openWidth : 56,
            height: 56,
            child: GlassBox(
              radius: 999,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  _NavItemAccess(
                    label: _open ? 'Close search' : 'Open search',
                    selected: _open,
                    onActivate: () {
                      SpringHaptics.selection();
                      _toggleSearch();
                    },
                    child: PressScale(
                      onTap: _toggleSearch,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: context.springFlood,
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: AnimatedSwitcher(
                        duration: _navDuration(context, const Duration(milliseconds: 340)),
                        switchInCurve: Curves.easeOutBack,
                        transitionBuilder: (child, animation) =>
                            RotationTransition(
                          turns: Tween<double>(begin: -0.25, end: 0)
                              .animate(animation),
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.6, end: 1)
                                .animate(animation),
                            child: child,
                          ),
                        ),
                          child: Icon(
                            _open
                                ? Icons.close_rounded
                                : Icons.search_rounded,
                            key: ValueKey<bool>(_open),
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // The field stays mounted and is revealed by the
                  // growing width (clipped), sliding in as it opens —
                  // it never pops in or reserves space while closed.
                  AnimatedContainer(
                    duration: _navDuration(context, const Duration(milliseconds: 540)),
                    curve: Curves.easeOutCubic,
                    width: _open ? fieldWidth : 0,
                    child: ClipRect(
                      child: OverflowBox(
                        minWidth: 0,
                        maxWidth: fieldWidth,
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: fieldWidth,
                          child: ExcludeSemantics(
                            excluding: !_open,
                            child: ExcludeFocus(
                              excluding: !_open,
                              child: AnimatedSlide(
                                offset: _open
                                    ? Offset.zero
                                    : const Offset(-0.06, 0),
                            duration: _navDuration(context, const Duration(milliseconds: 460)),
                            curve: Curves.easeOutCubic,
                            child: TextField(
                              controller: _controller,
                              focusNode: _node,
                              textInputAction: TextInputAction.search,
                              cursorColor: context.springPrimary,
                              style: TextStyle(
                                color: context.springInk,
                                fontWeight: FontWeight.w600,
                              ),
                              onChanged: (value) {
                                setState(() => _query = value);
                                widget.onSearch?.call(value);
                              },
                              onSubmitted: widget.onSearch,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: 'Search people or routes...',
                                hintStyle: TextStyle(
                                  color: context.springMutedIcon,
                                  fontWeight: FontWeight.w600,
                                ),
                                contentPadding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                  suffixIcon: _query.isEmpty
                                      ? null
                                      : _NavItemAccess(
                                          label: 'Clear search',
                                          onActivate: () {
                                            SpringHaptics.selection();
                                            _controller.clear();
                                            setState(() => _query = '');
                                            widget.onSearch?.call('');
                                          },
                                          child: PressScale(
                                            onTap: () {
                                              _controller.clear();
                                              setState(() => _query = '');
                                              widget.onSearch?.call('');
                                            },
                                            child: Icon(
                                              Icons.cancel_rounded,
                                              size: 20,
                                              color:
                                                  context.springMutedIcon,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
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
          ),
        );
      },
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A drag-to-reorder list with numbered gradient markers.
class ReorderStops extends StatefulWidget {
  const ReorderStops({super.key, this.onReordered});

  final ValueChanged<List<String>>? onReordered;

  @override
  State<ReorderStops> createState() => _ReorderStopsState();
}

class _ReorderStopsState extends State<ReorderStops> {
  void _moveStop(int from, int to) {
    if (to < 0 || to >= _stops.length || to == from) return;
    SpringHaptics.selection();
    setState(() {
      final item = _stops.removeAt(from);
      _stops.insert(to, item);
    });
    widget.onReordered?.call(List.of(_stops));
  }

  final List<String> _stops = [
    'Emma · Home gate',
    'Liam · Maple Square',
    'Noah · Bus stop',
    'Sara · Central Park',
  ];

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      // The lifted row scales up with a slight tilt and a deepening
      // shadow, so the drag reads as physically picking the row up.
      proxyDecorator: (child, index, animation) => AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          final t = Curves.easeOutCubic.transform(animation.value);
          return Transform.rotate(
            angle: -0.012 * t,
            child: Transform.scale(scale: 1 + 0.035 * t, child: child),
          );
        },
        child: Material(
          color: Colors.transparent,
          shadowColor: context.springDeep.withValues(alpha: 0.45),
          elevation: 14,
          borderRadius: BorderRadius.circular(20),
          child: child,
        ),
      ),
      onReorderStart: (_) => SpringHaptics.selection(),
      itemCount: _stops.length,
      onReorder: (oldIndex, newIndex) {
        setState(() {
          if (newIndex > oldIndex) newIndex--;
          final item = _stops.removeAt(oldIndex);
          _stops.insert(newIndex, item);
        });
        SpringHaptics.selection();
        widget.onReordered?.call(List.of(_stops));
      },
      itemBuilder: (context, i) {
        final parts = _stops[i].split(' · ');
        return Container(
          key: ValueKey<String>(_stops[i]),
          margin: EdgeInsets.only(bottom: i == _stops.length - 1 ? 0 : 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: context.springOpaqueCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: context.springPrimary.withValues(alpha: 0.16)),
            boxShadow: [
              BoxShadow(
                color: context.springDeep
                    .withValues(alpha: context.springIsDark ? 0.35 : 0.08),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: context.springFlood,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: context.springDeep.withValues(alpha: 0.30),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  // Number pops as the row lands in its new slot.
                  child: AnimatedSwitcher(
                    duration: _navDuration(context, const Duration(milliseconds: 320)),
                    switchInCurve: Curves.easeOutBack,
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: Tween<double>(begin: 0.55, end: 1)
                          .animate(animation),
                      child: child,
                    ),
                    child: Text('${i + 1}',
                        key: ValueKey<int>(i),
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(parts.first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: context.springInk)),
                    if (parts.length > 1)
                      Text(parts.sublist(1).join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.springSubInk)),
                  ],
                ),
              ),
              ReorderableDragStartListener(
                index: i,
                child: _NavItemAccess(
                  label: 'Reorder ${_stops[i]}, '
                      'position ${i + 1} of ${_stops.length}',
                  vertical: true,
                  // 48px hit area around the small handle; the row
                  // is tall enough to absorb it.
                  minTarget: true,
                  onNext: () => _moveStop(i, i + 1),
                  onPrevious: () => _moveStop(i, i - 1),
                  canNext: i < _stops.length - 1,
                  canPrevious: i > 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 5),
                    decoration: BoxDecoration(
                      color:
                          context.springPrimary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Icon(Icons.drag_handle_rounded,
                        size: 20, color: context.springPrimary),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A plus button that expands into staggered actions.
class ExpandingActionBar extends StatefulWidget {
  const ExpandingActionBar({super.key, this.onAction});

  final ValueChanged<String>? onAction;

  @override
  State<ExpandingActionBar> createState() => _ExpandingActionBarState();
}

class _ExpandingActionBarState extends State<ExpandingActionBar> {
  bool _open = false;
  String? _last; // last tapped action, highlighted as feedback
  static const _actions = [
    (Icons.call_rounded, 'Call'),
    (Icons.chat_bubble_rounded, 'Message'),
    (Icons.navigation_rounded, 'Navigate'),
    (Icons.share_rounded, 'Share'),
  ];

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: GlassBox(
          radius: 999,
          padding: const EdgeInsets.all(6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _NavItemAccess(
                label: _open ? 'Close actions' : 'Open actions',
              selected: _open,
              onActivate: () {
                SpringHaptics.selection();
                setState(() => _open = !_open);
              },
              child: PressScale(
                onTap: () => setState(() => _open = !_open),
              child: AnimatedScale(
                scale: _open ? 0.92 : 1,
                duration: _navDuration(context, const Duration(milliseconds: 420)),
                curve: Curves.easeOutBack,
                child: AnimatedRotation(
                  turns: _open ? 0.125 : 0,
                  duration: _navDuration(context, const Duration(milliseconds: 420)),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: context.springFlood,
                      boxShadow: [
                        BoxShadow(
                          color: context.springDeep.withValues(alpha: 0.40),
                          blurRadius: 16,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                      child: const Icon(Icons.add_rounded,
                          color: Colors.white, size: 28),
                    ),
                  ),
                ),
              ),
            ),
            for (var i = 0; i < _actions.length; i++)
              // Width grows from the plus with a per-action stagger;
              // the action itself slides/scales in (clipped by the
              // width while closed, so nothing is reserved or faded
              // out of existence).
              AnimatedContainer(
                duration: _navDuration(context, Duration(milliseconds: 400 + i * 65)),
                curve: Curves.easeOutBack,
                width: _open ? 62 : 0,
                child: ClipRect(
                  child: AnimatedSlide(
                    offset: _open ? Offset.zero : const Offset(-0.35, 0),
                    duration: _navDuration(context, Duration(milliseconds: 400 + i * 65)),
                    curve: Curves.easeOutBack,
                    child: AnimatedScale(
                      scale: _open ? 1 : 0.65,
                      duration: _navDuration(context, Duration(milliseconds: 400 + i * 65)),
                      curve: Curves.easeOutBack,
                      child: _NavItemAccess(
                        label: _actions[i].$2,
                        selected: _last == _actions[i].$2,
                        // Collapsed actions are not announced/focusable.
                        hidden: !_open,
                        onActivate: () {
                          SpringHaptics.selection();
                          setState(() => _last = _actions[i].$2);
                          widget.onAction?.call(_actions[i].$2);
                        },
                        onNext: () {},
                        onPrevious: () {},
                        canNext: i < _actions.length - 1,
                        canPrevious: i > 0,
                        child: PressScale(
                          onTap: _open
                              ? () {
                                  setState(
                                      () => _last = _actions[i].$2);
                                  widget.onAction
                                      ?.call(_actions[i].$2);
                                }
                              : null,
                        child: SizedBox(
                          width: 62,
                          height: 56,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: _navDuration(context, const Duration(milliseconds: 300)),
                                curve: Curves.easeOutBack,
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  // Gradient in both states: flood when
                                  // last-tapped, flat tint otherwise.
                                  gradient: _last == _actions[i].$2
                                      ? context.springFlood
                                      : _flatGradient(context.springPrimary
                                          .withValues(alpha: 0.12)),
                                  boxShadow: _last == _actions[i].$2
                                      ? [
                                          BoxShadow(
                                            color: context.springDeep
                                                .withValues(alpha: 0.35),
                                            blurRadius: 12,
                                            offset: const Offset(0, 5),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Icon(
                                  _actions[i].$1,
                                  size: 19,
                                  color: _last == _actions[i].$2
                                      ? Colors.white
                                      : context.springPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                                Text(_actions[i].$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.clip,
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: _last == _actions[i].$2
                                            ? context.springPrimary
                                            : context.springSubInk)),
                              ],
                            ),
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
      ),
    );
  }
}

