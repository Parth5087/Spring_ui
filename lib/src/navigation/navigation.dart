import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/glass.dart';
import '../theme/spring_colors.dart';
import '../theme/spring_palettes.dart';

// ===========================================================================
// ===========================================================================
/// Segmented tabs with a draggable liquid lens and gradient flood.
class LiquidTabs extends StatefulWidget {
  const LiquidTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  State<LiquidTabs> createState() => _LiquidTabsState();
}

class _LiquidTabsState extends State<LiquidTabs> {
  double? _dragX;
  double _stretch = 1;

  void _select(int i) {
    if (i != widget.index) {
      HapticFeedback.selectionClick();
      widget.onChanged(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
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
                        ? const Duration(milliseconds: 460)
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
                  Row(
                    children: [
                      for (var i = 0; i < widget.labels.length; i++)
                        Expanded(
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: Duration(milliseconds: 220),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: i == widget.index
                                    ? Colors.white
                                    : context.springSubInk.withValues(alpha: 0.65),
                              ),
                              child: Text(widget.labels[i]),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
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
  });

  final List<NavItem> items; // 5 item recommended
  final int index;
  final ValueChanged<int> onChanged;
  final bool compact;

  @override
  State<LiquidGlassNavBar> createState() => _LiquidGlassNavBarState();
}

class _LiquidGlassNavBarState extends State<LiquidGlassNavBar> {
  double? _dragX;
  double _stretch = 1;
  bool _pressed = false;

  void _select(int i) {
    if (i != widget.index) {
      HapticFeedback.selectionClick();
      widget.onChanged(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.compact ? 54.0 : 64.0;
    return AnimatedScale(
      scale: _pressed ? 0.985 : 1,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height / 2),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: context.springIsDark
                      ? [
                          Colors.white.withValues(alpha: 0.13),
                          Colors.white.withValues(alpha: 0.05),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.38),
                          Colors.white.withValues(alpha: 0.16),
                        ],
                ),
                border: Border.all(
                    color: Colors.white
                        .withValues(alpha: context.springIsDark ? 0.34 : 0.70)),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.16),
                    blurRadius: 26,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  final slot = c.maxWidth / widget.items.length;
                  final lensW = (slot - 16) * _stretch;
                  final centre = _dragX ?? (widget.index * slot + slot / 2);
                  final left = (centre - lensW / 2).clamp(4.0, c.maxWidth - lensW - 4);
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) {
                      setState(() => _pressed = true);
                      _select((d.localPosition.dx / slot)
                          .floor()
                          .clamp(0, widget.items.length - 1));
                    },
                    onTapUp: (_) => setState(() => _pressed = false),
                    onTapCancel: () => setState(() => _pressed = false),
                    onHorizontalDragStart: (d) => setState(() {
                      _pressed = true;
                      _dragX = d.localPosition.dx.clamp(slot / 2, c.maxWidth - slot / 2);
                    }),
                    onHorizontalDragUpdate: (d) {
                      setState(() {
                        _dragX =
                            d.localPosition.dx.clamp(slot / 2, c.maxWidth - slot / 2);
                        final target = 1 + math.min(d.delta.dx.abs() * 0.025, 0.28);
                        _stretch = _stretch * 0.6 + target * 0.4;
                      });
                      _select((d.localPosition.dx / slot)
                          .floor()
                          .clamp(0, widget.items.length - 1));
                    },
                    onHorizontalDragEnd: (_) => setState(() {
                      _dragX = null;
                      _stretch = 1;
                      _pressed = false;
                    }),
                    onHorizontalDragCancel: () => setState(() {
                      _dragX = null;
                      _stretch = 1;
                      _pressed = false;
                    }),
                    child: Stack(
                      children: [
                        Positioned(
                          left: 24,
                          right: 24,
                          top: 1,
                          child: Container(
                            height: 1.5,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              gradient: LinearGradient(colors: [
                                Colors.white.withValues(alpha: 0),
                                Colors.white.withValues(alpha: 0.95),
                                Colors.white.withValues(alpha: 0),
                              ]),
                            ),
                          ),
                        ),
                        AnimatedPositioned(
                          duration: _dragX == null
                              ? const Duration(milliseconds: 460)
                              : Duration.zero,
                          curve: Curves.easeOutCubic,
                          left: left,
                          top: 6,
                          bottom: 6,
                          width: lensW,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular((height - 12) / 2),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: context.springIsDark
                                    ? [
                                        context.springPrimary
                                            .withValues(alpha: 0.42),
                                        context.springPrimary
                                            .withValues(alpha: 0.20),
                                      ]
                                    : [
                                        Colors.white.withValues(alpha: 0.55),
                                        Colors.white.withValues(alpha: 0.26),
                                      ],
                              ),
                              border: Border.all(
                                  color: Colors.white.withValues(
                                      alpha: context.springIsDark ? 0.45 : 0.85)),
                              boxShadow: [
                                BoxShadow(
                                  color: SpringColors.primaryColor.withValues(alpha: 0.16),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Container(
                                margin: const EdgeInsets.fromLTRB(10, 2, 10, 0),
                                height: 14,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.65),
                                      Colors.white.withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < widget.items.length; i++)
                              Expanded(
                                child: Semantics(
                                  label: widget.items[i].label,
                                  selected: i == widget.index,
                                  child: Center(
                                    child: SizedBox(
                                      width: 46,
                                      height: 46,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          AnimatedScale(
                                            scale: i == widget.index ? 1.14 : 1,
                                            duration: Duration(milliseconds: 300),
                                            curve: Curves.easeOutBack,
                                            child: Icon(
                                              widget.items[i].icon,
                                              size: widget.compact ? 22 : 25,
                                              color: i == widget.index
                                                  ? (context.springIsDark
                                                      ? Colors.white
                                                      : SpringColors.deep)
                                                  : context.springMutedIcon,
                                            ),
                                          ),
                                          if (widget.items[i].badge > 0)
                                            Positioned(
                                              top: 4,
                                              right: 4,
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
            ),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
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
    final int start =
        (page - 1).clamp(0, math.max(0, totalPages - visibleCount)).toInt() + 1;
    final pages = [
      for (var i = 0; i < visibleCount && start + i <= totalPages; i++) start + i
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
                    duration: const Duration(milliseconds: 460),
                    curve: Curves.easeOutCubic,
                    left: slotCentre - 34,
                    top: 0,
                    child: Container(
                      width: 68,
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      decoration: BoxDecoration(
                        color: context.springSubInk,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Page $page/$totalPages',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800),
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
                page > 1 ? () => onChanged(page - 1) : null,
              ),
              Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 460),
                    curve: Curves.easeOutCubic,
                    left: selectedSlot * 44.0,
                    top: 0,
                    bottom: 0,
                    width: 44,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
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
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final p in pages)
                        PressScale(
                          onTap: () => onChanged(p),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: Text(
                                '$p',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: p == page
                                      ? Colors.white
                                      : context.springSubInk.withValues(alpha: 0.7),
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
                page < totalPages ? () => onChanged(page + 1) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pageButton(BuildContext context, IconData icon, VoidCallback? onTap) {
    return PressScale(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.3 : 1,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: context.springSubInk),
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
  double _offset = 0;
  bool _deleted = false;

  @override
  Widget build(BuildContext context) {
    if (_deleted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: context.springOpaqueCard,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            const Icon(Icons.delete_outline_rounded, color: SpringColors.dangerRed),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('Trip deleted',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            PressScale(
              onTap: () => setState(() {
                _deleted = false;
                _offset = 0;
              }),
              child: const Text('Undo',
                  style: TextStyle(
                      color: SpringColors.shadeColorTwo, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              color: SpringColors.dangerRed,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 22),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.delete_rounded, color: Colors.white),
                  SizedBox(width: 6),
                  Text('Delete',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
          ),
          GestureDetector(
            onHorizontalDragUpdate: (d) => setState(() {
              _offset = (_offset + d.delta.dx).clamp(-120.0, 0.0);
            }),
            onHorizontalDragEnd: (_) {
              if (_offset < -72) {
                HapticFeedback.mediumImpact();
                setState(() => _deleted = true);
                widget.onDelete?.call();
              } else {
                setState(() => _offset = 0);
              }
            },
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
                    color: SpringColors.primaryColor.withValues(alpha: 0.12)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: SpringColors.primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.event_rounded,
                        color: SpringColors.shadeColorTwo),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title,
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 15)),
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
                              color: context.springSubInk,
                              fontSize: 12)),
                    ),
                ],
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
  bool _open = false;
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
    return Align(
      alignment: Alignment.centerRight,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 480),
        curve: Curves.easeOutCubic,
        width: _open ? MediaQuery.sizeOf(context).width - 40 : 56,
        height: 56,
        child: GlassBox(
          radius: 999,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              PressScale(
                onTap: () {
                  setState(() => _open = !_open);
                  if (_open) {
                    _node.requestFocus();
                  } else {
                    _controller.clear();
                    _node.unfocus();
                  }
                },
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: context.springFlood,
                  ),
                  child: Icon(
                    _open ? Icons.close_rounded : Icons.search_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
              if (_open)
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _node,
                    onChanged: widget.onSearch,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Search people or routes...',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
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
      itemCount: _stops.length,
      onReorder: (oldIndex, newIndex) {
        setState(() {
          if (newIndex > oldIndex) newIndex--;
          final item = _stops.removeAt(oldIndex);
          _stops.insert(newIndex, item);
        });
        HapticFeedback.selectionClick();
        widget.onReordered?.call(List.of(_stops));
      },
      itemBuilder: (context, i) {
        return Container(
          key: ValueKey<String>(_stops[i]),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: context.springCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: SpringColors.primaryColor.withValues(alpha: 0.14)),
            boxShadow: [
              BoxShadow(
                color: SpringColors.shadeColorTwo.withValues(alpha: 0.07),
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
                ),
                child: Center(
                  child: Text('${i + 1}',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(_stops[i],
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              ReorderableDragStartListener(
                index: i,
                child: Icon(Icons.drag_handle_rounded,
                    color: context.springSubInk),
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
      child: GlassBox(
        radius: 999,
        padding: const EdgeInsets.all(6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PressScale(
              onTap: () => setState(() => _open = !_open),
              child: AnimatedRotation(
                turns: _open ? 0.125 : 0,
                duration: Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: context.springFlood,
                  ),
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
                ),
              ),
            ),
            for (var i = 0; i < _actions.length; i++)
              AnimatedContainer(
                duration: Duration(milliseconds: 380 + i * 60),
                curve: Curves.easeOutCubic,
                width: _open ? 62 : 0,
                child: ClipRect(
                  child: AnimatedOpacity(
                  opacity: _open ? 1 : 0,
                  duration: Duration(milliseconds: 260 + i * 70),
                  child: PressScale(
                    onTap: _open ? () => widget.onAction?.call(_actions[i].$2) : null,
                    child: SizedBox(
                      width: 62,
                      height: 50,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_actions[i].$1, color: context.springPrimary),
                          SizedBox(height: 3),
                          Text(_actions[i].$2,
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: context.springSubInk)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
                ),
          ],
        ),
      ),
    );
  }
}

/// Tabs with an elastic gliding pill indicator.
class TapPillGlide extends StatefulWidget {
  const TapPillGlide({super.key});

  @override
  State<TapPillGlide> createState() => _TapPillGlideState();
}

class _TapPillGlideState extends State<TapPillGlide> {
  int _index = 1;
  static const _labels = ['Design', 'Motion', 'Code', 'Ship'];

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 999,
      padding: const EdgeInsets.all(5),
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / _labels.length;
          return SizedBox(
            height: 48,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 560),
                  curve: Curves.easeOutBack,
                  left: _index * slot + 2,
                  top: 0,
                  bottom: 0,
                  width: slot - 4,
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
                Row(
                  children: [
                    for (var i = 0; i < _labels.length; i++)
                      Expanded(
                        child: PressScale(
                          onTap: () => setState(() => _index = i),
                          child: Center(
                            child: Text(_labels[i],
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: i == _index
                                      ? Colors.white
                                      : context.springSubInk
                                          .withValues(alpha: 0.65),
                                )),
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
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A menu that scales open from the exact tap origin.
class OriginMenu extends StatefulWidget {
  const OriginMenu({super.key});

  @override
  State<OriginMenu> createState() => _OriginMenuState();
}

class _OriginMenuState extends State<OriginMenu> {
  bool _open = false;
  Alignment _origin = Alignment.topLeft;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _menuButton(Alignment.topLeft),
            _menuButton(Alignment.topRight),
          ],
        ),
        const SizedBox(height: 12),
        AnimatedScale(
          scale: _open ? 1 : 0.6,
          alignment: _origin,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: _open ? 1 : 0,
            duration: Duration(milliseconds: 260),
            child: Container(
              width: 230,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: context.springCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: SpringColors.primaryColor.withValues(alpha: 0.16)),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.18),
                    blurRadius: 26,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _menuItem(Icons.edit_rounded, 'Rename Layer', '⌘R'),
                  _menuItem(Icons.copy_rounded, 'Duplicate', '⌘D'),
                  _menuItem(Icons.palette_rounded, 'Copy Styles', '⌥C'),
                  _menuItem(Icons.delete_rounded, 'Delete', '⌫',
                      danger: true),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _menuButton(Alignment origin) {
    return PressScale(
      onTap: () => setState(() {
        _origin = origin;
        _open = !_open;
      }),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: context.springSurface,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Icon(Icons.more_horiz_rounded, color: context.springSubInk),
      ),
    );
  }

  Widget _menuItem(IconData icon, String label, String shortcut,
      {bool danger = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon,
              size: 18,
              color: danger ? SpringColors.dangerRed : context.springSubInk),
          SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: danger ? SpringColors.dangerRed : context.springInk)),
          ),
          Text(shortcut,
              style: TextStyle(color: context.springSubInk, fontSize: 12)),
        ],
      ),
    );
  }
}

/// An accordion with spring height and exit-first collapse.
class AccordionReveal extends StatefulWidget {
  const AccordionReveal({super.key});

  @override
  State<AccordionReveal> createState() => _AccordionRevealState();
}

class _AccordionRevealState extends State<AccordionReveal> {
  int _open = 0;
  static const _items = [
    ('Spring-Driven Height',
        'Height expands smoothly while text fades in late, so nothing clips at the edges.'),
    ('Exit-First Collapse',
        'On close, the inner text exits first, then the container collapses.'),
    ('Zero Layout Jank', 'Neighbouring cards stay put — no layout jank.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < _items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassBox(
              radius: 22,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: Column(
                children: [
                  PressScale(
                    onTap: () => setState(() => _open = _open == i ? -1 : i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(_items[i].$1,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900, fontSize: 15)),
                          ),
                          AnimatedRotation(
                            turns: _open == i ? 0.5 : 0,
                            duration: Duration(milliseconds: 380),
                            curve: Curves.easeOutBack,
                            child: Icon(Icons.keyboard_arrow_down_rounded,
                                color: context.springSubInk),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 460),
                    sizeCurve: Curves.easeOutCubic,
                    crossFadeState: _open == i
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    firstChild: SizedBox(width: double.infinity, height: 0),
                    secondChild: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(_items[i].$2,
                            style: TextStyle(
                                color: context.springSubInk, height: 1.45)),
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
}

// ===========================================================================
// ===========================================================================
/// Tabs whose content slides in the direction of travel.
class DirectionalTabs extends StatefulWidget {
  const DirectionalTabs({super.key});

  @override
  State<DirectionalTabs> createState() => _DirectionalTabsState();
}

class _DirectionalTabsState extends State<DirectionalTabs> {
  int _index = 0;
  bool _forward = true;
  static const _labels = ['Overview', 'Metrics', 'Config'];

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < _labels.length; i++)
                Expanded(
                  child: PressScale(
                    onTap: () => setState(() {
                      _forward = i > _index;
                      _index = i;
                    }),
                    child: Column(
                      children: [
                        Text(_labels[i],
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: i == _index
                                  ? SpringColors.shadeColorTwo
                                  : context.springSubInk.withValues(alpha: 0.6),
                            )),
                        SizedBox(height: 8),
                        AnimatedContainer(
                          duration: Duration(milliseconds: 380),
                          curve: Curves.easeOutCubic,
                          height: 3.5,
                          width: i == _index ? 54 : 0,
                          decoration: BoxDecoration(
                            gradient: context.springFlood,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 460),
            transitionBuilder: (child, animation) {
              final begin = Offset(_forward ? 0.35 : -0.35, 0);
              return ClipRect(
                child: SlideTransition(
                  position: Tween<Offset>(begin: begin, end: Offset.zero)
                      .animate(CurvedAnimation(
                          parent: animation, curve: Curves.easeOutCubic)),
                  child: FadeTransition(opacity: animation, child: child),
                ),
              );
            },
            child: SizedBox(
              key: ValueKey<int>(_index),
              width: double.infinity,
              child: switch (_index) {
                0 => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DAILY THROUGHPUT',
                          style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w900,
                              color: context.springSubInk)),
                      SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _Bar(34), _Bar(58), _Bar(44), _Bar(72),
                          _Bar(54), _Bar(82), _Bar(66),
                        ],
                      ),
                    ],
                  ),
                1 => const Column(
                    children: [
                      _ConfigRow('Spring Transitions', true),
                      _ConfigRow('GPU Acceleration', true),
                      _ConfigRow('Debug Telemetry', false),
                    ],
                  ),
                _ => Text(
                    'Config: all settings live here. Switch tabs and the content slides in the direction you travelled.',
                    style: TextStyle(color: context.springSubInk, height: 1.5),
                  ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar(this.height);

  final double height;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          gradient: context.springFlood,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
      ),
    );
  }
}

class _ConfigRow extends StatelessWidget {
  const _ConfigRow(this.label, this.on);

  final String label;
  final bool on;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
              child: Text(label,
                  style: TextStyle(fontWeight: FontWeight.w700))),
          Container(
            width: 46,
            height: 27,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: on ? context.springFlood : null,
              color: on ? null : context.springSubInk.withValues(alpha: 0.16),
            ),
            child: Align(
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 21,
                height: 21,
                decoration: BoxDecoration(
color: context.springCard, shape: BoxShape.circle),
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
/// A macOS-style dock with magnification and tooltips.
class MagneticDock extends StatefulWidget {
  const MagneticDock({super.key});

  @override
  State<MagneticDock> createState() => _MagneticDockState();
}

class _MagneticDockState extends State<MagneticDock> {
  double? _hoverX;
  int _selected = 0;
  static const _icons = [
    Icons.apps_rounded,
    Icons.music_note_rounded,
    Icons.photo_rounded,
    Icons.mail_rounded,
    Icons.map_rounded,
  ];
  static const _names = ['Apps', 'Music', 'Photos', 'Mail', 'Maps'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 34,
          child: _hoverX == null
              ? const SizedBox.shrink()
              : Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111827).withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22)),
                    ),
                    child: Text(_names[_selected],
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
        ),
        GlassBox(
          radius: 30,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: LayoutBuilder(
            builder: (context, c) {
              final slot = c.maxWidth / _icons.length;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => setState(() {
                  _hoverX = d.localPosition.dx;
                  _selected =
                      (d.localPosition.dx / slot).floor().clamp(0, 4);
                }),
                onHorizontalDragUpdate: (d) => setState(() {
                  _hoverX = d.localPosition.dx;
                  _selected =
                      (d.localPosition.dx / slot).floor().clamp(0, 4);
                }),
                onHorizontalDragEnd: (_) => setState(() => _hoverX = null),
                child: SizedBox(
                  height: 64,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < _icons.length; i++)
                        Expanded(
                          child: Builder(
                            builder: (context) {
                              final centre = slot * i + slot / 2;
                              final dist = _hoverX == null
                                  ? 999.0
                                  : (_hoverX! - centre).abs();
                              final scale =
                                  (1.55 - (dist / slot) * 0.45).clamp(1.0, 1.55);
                              return Center(
                                child: AnimatedScale(
                                  scale: _hoverX == null ? 1 : scale,
                                  alignment: Alignment.bottomCenter,
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOutBack,
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(15),
                                      gradient:
                                          i == _selected && _hoverX != null
                                              ? context.springFlood
                                              : null,
                                      color: i == _selected && _hoverX != null
                                          ? null
                                          : context.springSurface,
                                    ),
                                    child: Icon(_icons[i],
                                        color: i == _selected && _hoverX != null
                                            ? Colors.white
                                            : context.springSubInk),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// A folder that spring-launches, with pin-shortcut support.
class SpringLaunchPin extends StatefulWidget {
  const SpringLaunchPin({super.key});

  @override
  State<SpringLaunchPin> createState() => _SpringLaunchPinState();
}

class _SpringLaunchPinState extends State<SpringLaunchPin> {
  bool _launched = false;
  bool _pinned = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedScale(
          scale: _launched ? 1 : 0.55,
          alignment: Alignment.bottomCenter,
          duration: const Duration(milliseconds: 560),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: _launched ? 1 : 0,
            duration: Duration(milliseconds: 300),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: context.springCard,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                    color: SpringColors.primaryColor.withValues(alpha: 0.16)),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.18),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(Icons.folder_rounded,
                      color: SpringColors.accentYellow, size: 34),
                  SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Files',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w900)),
                      Text('Pass, receipts and photos',
                          style: TextStyle(
                              color: context.springSubInk, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PressScale(
              onTap: () => setState(() => _launched = !_launched),
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(19),
                  gradient: context.springFlood,
                  boxShadow: [
                    BoxShadow(
                      color: SpringColors.shadeColorTwo.withValues(alpha: 0.40),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(Icons.folder_rounded,
                    color: Colors.white, size: 30),
              ),
            ),
            const SizedBox(width: 22),
            PressScale(
              onTap: () {
                HapticFeedback.mediumImpact();
                setState(() => _pinned = !_pinned);
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutBack,
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                      color: _pinned
                          ? SpringColors.accentYellow
                          : context.springSurface,
                    ),
                    child: Icon(Icons.description_rounded,
                        color: _pinned
                            ? Colors.white
                            : context.springSubInk,
                        size: 30),
                  ),
                  Positioned(
                    top: -8,
                    right: -8,
                    child: AnimatedScale(
                      scale: _pinned ? 1 : 0.6,
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _pinned
                              ? SpringColors.successGreen
                              : SpringColors.shadeColorTwo,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Icon(
                            _pinned ? Icons.check_rounded : Icons.add_rounded,
                            color: Colors.white,
                            size: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 10),
        Text(
          _pinned ? 'Shortcut pinned ✓' : 'Tap the folder to launch, tap a file to pin it',
          style: TextStyle(color: context.springSubInk, fontSize: 12),
        ),
      ],
    );
  }
}

/// A FAB that springs its actions out in an arc.
class GooeyFabMenu extends StatefulWidget {
  const GooeyFabMenu({super.key});

  @override
  State<GooeyFabMenu> createState() => _GooeyFabMenuState();
}

class _GooeyFabMenuState extends State<GooeyFabMenu> {
  bool _open = false;
  static const _actions = [
    Icons.call_rounded,
    Icons.message_rounded,
    Icons.location_on_rounded,
    Icons.share_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: 190,
        width: constraints.maxWidth,
        child: Stack(
          alignment: Alignment.bottomCenter,
        children: [
          for (var i = 0; i < _actions.length; i++)
            AnimatedPositioned(
              duration: Duration(milliseconds: 520 + i * 70),
              curve: Curves.easeOutBack,
              bottom: _open ? 92 : 18,
              left: _open
                  ? constraints.maxWidth / 2 - 128 + i * 68
                  : constraints.maxWidth / 2 - 27,
              child: AnimatedScale(
                scale: _open ? 1 : 0.35,
                duration: Duration(milliseconds: 480 + i * 70),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.springOpaqueCard,
                    border: Border.all(
                        color: context.springIsDark
                            ? Colors.white.withValues(alpha: 0.24)
                            : SpringColors.primaryColor
                                .withValues(alpha: 0.2)),
                    boxShadow: [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.18),
                        blurRadius: 18,
                        offset: const Offset(0, 9),
                      ),
                    ],
                  ),
                  child: Icon(_actions[i], color: context.springPrimary),
                ),
              ),
            ),
          Positioned(
            bottom: 8,
            child: PressScale(
              onTap: () => setState(() => _open = !_open),
              child: AnimatedContainer(
                duration: Duration(milliseconds: 460),
                curve: Curves.easeOutBack,
                width: _open ? 58 : 68,
                height: _open ? 58 : 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: context.springFlood,
                  boxShadow: [
                    BoxShadow(
                      color: SpringColors.shadeColorTwo.withValues(alpha: 0.45),
                      blurRadius: 26,
                      offset: const Offset(0, 13),
                    ),
                  ],
                ),
                child: AnimatedRotation(
                  turns: _open ? 0.375 : 0,
                  duration: const Duration(milliseconds: 460),
                  curve: Curves.easeOutBack,
                  child: const Icon(Icons.add_rounded,
                      color: Colors.white, size: 32),
                ),
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }
}

/// A radial menu that blooms actions in a full circle.
class RadialMenu extends StatefulWidget {
  const RadialMenu({super.key});

  @override
  State<RadialMenu> createState() => _RadialMenuState();
}

class _RadialMenuState extends State<RadialMenu> {
  bool _open = false;
  static const _actions = [
    Icons.call_rounded,
    Icons.message_rounded,
    Icons.map_rounded,
    Icons.share_rounded,
    Icons.star_rounded,
    Icons.settings_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 260,
        height: 260,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < _actions.length; i++)
            AnimatedContainer(
              duration: Duration(milliseconds: 560 + i * 55),
              curve: Curves.easeOutBack,
              transform: Matrix4.translationValues(
                _open ? math.cos(i / 6 * math.pi * 2 - math.pi / 2) * 92 : 0,
                _open ? math.sin(i / 6 * math.pi * 2 - math.pi / 2) * 92 : 0,
                0,
              ),
              child: AnimatedScale(
                scale: _open ? 1 : 0.3,
                duration: Duration(milliseconds: 520 + i * 55),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.springOpaqueCard,
                    border: Border.all(
                        color: context.springIsDark
                            ? Colors.white.withValues(alpha: 0.24)
                            : SpringColors.primaryColor
                                .withValues(alpha: 0.2)),
                    boxShadow: [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 9),
                      ),
                    ],
                  ),
                  child: Icon(_actions[i], color: context.springPrimary),
                ),
              ),
            ),
          PressScale(
            onTap: () => setState(() => _open = !_open),
            child: Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: context.springFlood,
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.45),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: AnimatedRotation(
                turns: _open ? 0.375 : 0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutBack,
                child:
                    const Icon(Icons.add_rounded, color: Colors.white, size: 36),
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}

/// A drag-open drawer with elastic snap.
class ElasticDrawer extends StatefulWidget {
  const ElasticDrawer({super.key});

  @override
  State<ElasticDrawer> createState() => _ElasticDrawerState();
}

class _ElasticDrawerState extends State<ElasticDrawer> {
  double _pull = 0;
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final width = _open ? 248.0 : 74 + _pull;
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 225,
        color: context.springSurface,
        child: Stack(
          children: [
            Center(
              child: Text('Main content',
                  style: TextStyle(
                      color: context.springSubInk,
                      fontWeight: FontWeight.w800)),
            ),
            AnimatedContainer(
              duration: _pull == 0
                  ? Duration(milliseconds: 560)
                  : Duration.zero,
              curve: Curves.easeOutBack,
              width: width.clamp(74.0, 248.0),
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    context.springPrimary.withValues(alpha: 0.92),
                    context.springDeep.withValues(alpha: 0.88),
                  ],
                ),
                borderRadius:
                    const BorderRadius.horizontal(right: Radius.circular(30)),
                border: Border(
                  right: BorderSide(
                      color: Colors.white.withValues(alpha: 0.28)),
                ),
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (d) => setState(() {
                  _pull = (_pull + d.delta.dx).clamp(0.0, 190.0);
                }),
                onHorizontalDragEnd: (_) => setState(() {
                  _open = _pull > 85;
                  _pull = 0;
                }),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.menu_rounded,
                          color: Colors.white, size: 30),
                      const SizedBox(height: 24),
                      if (_open || _pull > 70) ...[
                        _drawerItem(Icons.home_rounded, 'Home'),
                        _drawerItem(Icons.person_rounded, 'Profile'),
                        _drawerItem(Icons.settings_rounded, 'Settings'),
                      ] else
                        const RotatedBox(
                          quarterTurns: 3,
                          child: Text('DRAG →',
                              style: TextStyle(
                                  color: Colors.white70,
                                  letterSpacing: 2,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 13),
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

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
  });

  /// The destinations shown in the bar.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is tapped.
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Center(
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
              PressScale(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 380),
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
                              size: 22,
                              color: i == index
                                  ? Colors.white
                                  : context.springMutedIcon),
                          _navBadge(items[i].badge),
                        ],
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 380),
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
          ],
        ),
      ),
    );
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
  });

  /// The destinations shown in the bar.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is tapped.
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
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
                duration: const Duration(milliseconds: 420),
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
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOutBack,
                                  child: Icon(items[i].icon,
                                      size: 24,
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
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A navigation bar with a raised gradient action button in the centre
/// and two destinations on each side.
class CenterFabNavBar extends StatelessWidget {
  /// Creates a centre-FAB navigation bar. [items] should hold four
  /// destinations; the centre button is separate.
  const CenterFabNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    required this.onCenterTap,
    this.centerIcon = Icons.add_rounded,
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

  @override
  Widget build(BuildContext context) {
    Widget slot(int i) => Expanded(
          child: PressScale(
            onTap: () => onChanged(i),
            child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedScale(
                    scale: i == index ? 1.15 : 1,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack,
                    child: Icon(items[i].icon,
                        size: 25,
                        color: i == index
                            ? context.springPrimary
                            : context.springMutedIcon),
                  ),
                  _navBadge(items[i].badge),
                ],
              ),
            ),
          ),
        );
    return Stack(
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
          child: PressScale(
            onTap: onCenterTap,
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                gradient: context.springFlood,
                shape: BoxShape.circle,
                border: Border.all(
                    color: context.springIsDark
                        ? const Color(0xFF0B1526)
                        : Colors.white,
                    width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.primary.withValues(alpha: 0.45),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(centerIcon, color: Colors.white, size: 28),
            ),
          ),
        ),
      ],
    );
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
  });

  /// The destinations shown in the bar.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is chosen.
  final ValueChanged<int> onChanged;

  @override
  State<LabelNavBar> createState() => _LabelNavBarState();
}

class _LabelNavBarState extends State<LabelNavBar> {
  int? _dragIndex;

  @override
  Widget build(BuildContext context) {
    final active = _dragIndex ?? widget.index;
    return Container(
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
              HapticFeedback.selectionClick();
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
                  duration: const Duration(milliseconds: 420),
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
                                        size: 22,
                                        color: i == active
                                            ? context.springPrimary
                                            : context.springMutedIcon),
                                    _navBadge(widget.items[i].badge),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(widget.items[i].label,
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
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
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
  });

  /// Segment labels.
  final List<String> labels;

  /// Index of the selected segment.
  final int index;

  /// Called with the new index when a segment is chosen.
  final ValueChanged<int> onChanged;

  @override
  State<TopSegmentNav> createState() => _TopSegmentNavState();
}

class _TopSegmentNavState extends State<TopSegmentNav> {
  int? _dragIndex;

  @override
  Widget build(BuildContext context) {
    final active = _dragIndex ?? widget.index;
    return Container(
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
              HapticFeedback.selectionClick();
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
                  duration: const Duration(milliseconds: 420),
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
                        child: PressScale(
                          onTap: () => widget.onChanged(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 300),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: i == active
                                      ? Colors.white
                                      : context.springSubInk,
                                ),
                                child: Text(widget.labels[i]),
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
    );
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
  });

  /// The destinations shown in the rail.
  final List<NavItem> items;

  /// Index of the selected destination.
  final int index;

  /// Called with the new index when a destination is tapped.
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    const slotHeight = 64.0;
    return Container(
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
            duration: const Duration(milliseconds: 420),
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
                  child: PressScale(
                    onTap: () => onChanged(i),
                    child: Center(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AnimatedScale(
                            scale: i == index ? 1.12 : 1,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutBack,
                            child: Icon(items[i].icon,
                                size: 24,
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
            ],
          ),
        ],
      ),
    );
  }
}
