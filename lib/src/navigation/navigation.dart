import 'dart:math' as math;
import 'dart:ui' as ui;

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
      HapticFeedback.selectionClick();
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
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..addStatusListener((status) {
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

  double get _eased => Curves.easeOutCubic.transform(_ctrl.value);

  double get _currentPos =>
      _travelling ? _fromPos + (_toPos - _fromPos) * _eased : _toPos;

  double get _currentMorph {
    if (!_travelling) return _dragX != null ? 1 : 0;
    final e = _eased;
    // Pill -> lens -> pill; from a drag (morph 1) it simply shrinks.
    return _fromMorph * (1 - e) + math.sin(e * math.pi) * (1 - _fromMorph);
  }

  void _startTravel(double toPos) {
    _fromPos = _currentPos;
    _fromMorph = _currentMorph;
    _toPos = toPos;
    _travelling = true;
    _ctrl.forward(from: 0);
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
      HapticFeedback.selectionClick();
      widget.onChanged(i);
    }
  }

  @override
  Widget build(BuildContext context) {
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
              onHorizontalDragEnd: (_) {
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
                _travelling = true;
                _ctrl.forward(from: 0);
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
                  final w = (slot * 1.25) * (1 - t) +
                      (slot * 1.62 * _stretch) * t;
                  final h = (height - 16) * (1 - t) + (height + 8) * t;
                  final left =
                      (centre - w / 2).clamp(6.0, c.maxWidth - w - 6);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Bar: white in light, smoked #2C2C2E in dark.
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(height / 2),
                            color: dark
                                ? const Color(0xFF2C2C2E)
                                : Colors.white,
                            border: Border.all(
                              color: dark
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : Colors.black.withValues(alpha: 0.08),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                    alpha: dark ? 0.45 : 0.10),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Pill/lens BELOW icons, driven by the same
                      // controller value as everything else.
                      Positioned(
                        left: left,
                        top: (height - h) / 2,
                        width: w,
                        height: h,
                        child: _GlassLens(dark: dark, t: t),
                      ),
                      // Icons ABOVE pill/lens. Shift, scale and
                      // label opacity all derive from the same
                      // animated position/morph: no AnimatedSlide,
                      // AnimatedScale or AnimatedOpacity competing.
                      Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: inset),
                        child: Row(
                          children: [
                            for (var i = 0; i < widget.items.length; i++)
                              Expanded(
                                child: Semantics(
                                  label: widget.items[i].label,
                                  selected: i == widget.index,
                                  child: Center(
                                    child: Builder(builder: (context) {
                                      final iconCentre =
                                          inset + i * slot + slot / 2;
                                      final prox =
                                          (1 - (pos - i).abs()).clamp(0.0, 1.0);
                                      final pillW = slot * 1.25;
                                      final pillCentre =
                                          (iconCentre - pillW / 2).clamp(
                                                  6.0,
                                                  c.maxWidth - pillW - 6) +
                                              pillW / 2;
                                      final shift =
                                          (pillCentre - iconCentre) * prox;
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
                              ),
                          ],
                        ),
                      ),
                      // Badges above the lens.
                      for (var i = 0; i < widget.items.length; i++)
                        if (widget.items[i].badge > 0)
                          Positioned(
                            left: inset + i * slot + slot / 2 + 8,
                            top: 8,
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

/// Selection pill/lens: at rest (t=0) a flat grey pill inside the bar;
/// while sliding (t=1) a clean clear glass oval — plain thin rim only.
class _GlassLens extends StatelessWidget {
  const _GlassLens({required this.dark, required this.t});

  final bool dark;
  final double t;

  @override
  Widget build(BuildContext context) {
    final restFill =
        dark ? const Color(0xFF111113) : const Color(0xFFE9E9EB);
    final lensFill = Colors.white.withValues(alpha: dark ? 0.04 : 0.05);
    return CustomPaint(
      painter: _ChromaticRimPainter(dark: dark, t: t),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: Color.lerp(restFill, lensFill, t),
        ),
      ),
    );
  }
}

/// Plain thin rim all around, no colour tint.
class _ChromaticRimPainter extends CustomPainter {
  const _ChromaticRimPainter({required this.dark, required this.t});

  final bool dark;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0.01) return;
    final rect = (Offset.zero & size).deflate(0.75);
    final rrect =
        RRect.fromRectAndRadius(rect, Radius.circular(size.height / 2));
    // Sides: plain thin rim, no colour, no shadow.
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = (dark ? Colors.white : Colors.black)
          .withValues(alpha: (dark ? 0.30 : 0.16) * t);
    canvas.drawRRect(rrect, rim);
  }

  @override
  bool shouldRepaint(_ChromaticRimPainter old) =>
      old.dark != dark || old.t != t;
}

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
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutBack,
                    left: slotCentre - 34,
                    top: 0,
                    child: Container(
                      width: 68,
                      padding: const EdgeInsets.symmetric(vertical: 5),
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
                    duration: const Duration(milliseconds: 540),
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
                        PressScale(
                          onTap: () => onChanged(p),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: AnimatedScale(
                                scale: p == page ? 1.18 : 1,
                                duration: const Duration(milliseconds: 380),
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
      child: AnimatedOpacity(
        opacity: onTap == null ? 0.3 : 1,
        duration: const Duration(milliseconds: 300),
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
  bool _armed = false; // past the delete threshold (haptic fired once)

  @override
  Widget build(BuildContext context) {
    if (_deleted) {
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 420),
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
              PressScale(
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
                          color: Colors.white, fontWeight: FontWeight.w900)),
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
          GestureDetector(
            onHorizontalDragUpdate: (d) {
              setState(
                () => _offset = (_offset + d.delta.dx).clamp(-132.0, 0.0),
              );
              final armed = _offset < -72;
              if (armed != _armed) {
                _armed = armed;
                HapticFeedback.selectionClick();
              }
            },
            onHorizontalDragEnd: (d) {
              final flung = (d.primaryVelocity ?? 0) < -420;
              if (_offset < -72 || (flung && _offset < -28)) {
                HapticFeedback.mediumImpact();
                setState(() {
                  _deleted = true;
                  _armed = false;
                });
                widget.onDelete?.call();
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
            duration: const Duration(milliseconds: 540),
            curve: Curves.easeOutCubic,
            width: _open ? openWidth : 56,
            height: 56,
            child: GlassBox(
              radius: 999,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  PressScale(
                    onTap: () {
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
                    },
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
                        duration: const Duration(milliseconds: 340),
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
                          _open ? Icons.close_rounded : Icons.search_rounded,
                          key: ValueKey<bool>(_open),
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  // The field stays mounted and is revealed by the
                  // growing width (clipped), sliding in as it opens —
                  // it never pops in or reserves space while closed.
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 540),
                    curve: Curves.easeOutCubic,
                    width: _open ? fieldWidth : 0,
                    child: ClipRect(
                      child: OverflowBox(
                        minWidth: 0,
                        maxWidth: fieldWidth,
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: fieldWidth,
                          child: AnimatedSlide(
                            offset: _open ? Offset.zero : const Offset(-0.06, 0),
                            duration: const Duration(milliseconds: 460),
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
                                    : PressScale(
                                        onTap: () {
                                          _controller.clear();
                                          setState(() => _query = '');
                                          widget.onSearch?.call('');
                                        },
                                        child: Icon(
                                          Icons.cancel_rounded,
                                          size: 20,
                                          color: context.springMutedIcon,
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
      onReorderStart: (_) => HapticFeedback.selectionClick(),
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
                    duration: const Duration(milliseconds: 320),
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
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                  decoration: BoxDecoration(
                    color: context.springPrimary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Icon(Icons.drag_handle_rounded,
                      size: 20, color: context.springPrimary),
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
      child: GlassBox(
        radius: 999,
        padding: const EdgeInsets.all(6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PressScale(
              onTap: () => setState(() => _open = !_open),
              child: AnimatedScale(
                scale: _open ? 0.92 : 1,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                child: AnimatedRotation(
                  turns: _open ? 0.125 : 0,
                  duration: const Duration(milliseconds: 420),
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
            for (var i = 0; i < _actions.length; i++)
              // Width grows from the plus with a per-action stagger;
              // the action itself slides/scales in (clipped by the
              // width while closed, so nothing is reserved or faded
              // out of existence).
              AnimatedContainer(
                duration: Duration(milliseconds: 400 + i * 65),
                curve: Curves.easeOutBack,
                width: _open ? 62 : 0,
                child: ClipRect(
                  child: AnimatedSlide(
                    offset: _open ? Offset.zero : const Offset(-0.35, 0),
                    duration: Duration(milliseconds: 400 + i * 65),
                    curve: Curves.easeOutBack,
                    child: AnimatedScale(
                      scale: _open ? 1 : 0.65,
                      duration: Duration(milliseconds: 400 + i * 65),
                      curve: Curves.easeOutBack,
                      child: PressScale(
                        onTap: _open
                            ? () {
                                setState(() => _last = _actions[i].$2);
                                widget.onAction?.call(_actions[i].$2);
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
                                duration: const Duration(milliseconds: 300),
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
  String? _selected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _menuButton(Alignment.topLeft),
            _menuButton(Alignment.topRight),
          ],
        ),
        // Height collapses with the menu (heightFactor), so a closed
        // menu reserves no empty space; the card itself scales from
        // the exact corner whose button was tapped.
        ClipRect(
          child: AnimatedAlign(
            alignment: Alignment.topCenter,
            heightFactor: _open ? 1 : 0,
            duration: const Duration(milliseconds: 460),
            curve: Curves.easeOutCubic,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Align(
                alignment: _origin == Alignment.topLeft
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: AnimatedScale(
                  scale: _open ? 1 : 0.72,
                  alignment: _origin,
                  duration: const Duration(milliseconds: 460),
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    opacity: _open ? 1 : 0.35,
                    duration: const Duration(milliseconds: 300),
                    child: Container(
                      width: 238,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: context.springOpaqueCard,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color:
                                context.springPrimary.withValues(alpha: 0.18)),
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep.withValues(
                                alpha: context.springIsDark ? 0.45 : 0.18),
                            blurRadius: 26,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _menuItem(Icons.edit_rounded, 'Rename Layer', '⌘R'),
                          _menuItem(Icons.copy_rounded, 'Duplicate', '⌘D'),
                          _menuItem(
                              Icons.palette_rounded, 'Copy Styles', '⌥C'),
                          _menuItem(Icons.delete_rounded, 'Delete', '⌫',
                              danger: true),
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
    );
  }

  Widget _menuButton(Alignment origin) {
    final active = _open && _origin == origin;
    return PressScale(
      onTap: () => setState(() {
        if (_open && _origin == origin) {
          _open = false;
        } else {
          _origin = origin;
          _open = true;
        }
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient:
              active ? context.springFlood : _flatGradient(context.springSurface),
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.18),
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Icon(Icons.more_horiz_rounded,
            color: active ? Colors.white : context.springSubInk),
      ),
    );
  }

  Widget _menuItem(IconData icon, String label, String shortcut,
      {bool danger = false}) {
    final selected = _selected == label;
    final tint = danger ? SpringColors.danger : context.springPrimary;
    return PressScale(
      onTap: () => setState(() => _selected = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          gradient: selected
              ? _flatGradient(tint.withValues(alpha: 0.13))
              : _flatGradient(Colors.transparent),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: tint),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: danger ? SpringColors.danger : context.springInk)),
            ),
            AnimatedScale(
              scale: selected ? 1 : 0.6,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              child: AnimatedOpacity(
                opacity: selected ? 1 : 0.25,
                duration: const Duration(milliseconds: 240),
                child: Icon(Icons.check_circle_rounded,
                    size: 18, color: tint),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: context.springSurface,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(shortcut,
                  style:
                      TextStyle(color: context.springMutedIcon, fontSize: 11)),
            ),
          ],
        ),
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
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == _items.length - 1 ? 0 : 10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                // Gradient in both states (flat tint), so opening
                // lerps tint-to-tint with no colour/gradient flash.
                gradient: _flatGradient(_open == i
                    ? context.springPrimary
                        .withValues(alpha: context.springIsDark ? 0.16 : 0.08)
                    : context.springSurface),
                border: Border.all(
                  color: context.springPrimary
                      .withValues(alpha: _open == i ? 0.42 : 0.14),
                  width: _open == i ? 1.4 : 1,
                ),
                boxShadow: _open == i
                    ? [
                        BoxShadow(
                          color: context.springDeep.withValues(alpha: 0.14),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PressScale(
                    onTap: () => setState(() => _open = _open == i ? -1 : i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutBack,
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: _open == i
                                  ? context.springFlood
                                  : _flatGradient(context.springPrimary
                                      .withValues(alpha: 0.12)),
                            ),
                            child: Text('${i + 1}',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: _open == i
                                        ? Colors.white
                                        : context.springPrimary)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(_items[i].$1,
                                style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    color: context.springInk)),
                          ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutBack,
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: _open == i
                                  ? context.springFlood
                                  : _flatGradient(context.springPrimary
                                      .withValues(alpha: 0.10)),
                            ),
                            child: AnimatedRotation(
                              turns: _open == i ? 0.5 : 0,
                              duration: const Duration(milliseconds: 380),
                              curve: Curves.easeOutBack,
                              child: Icon(Icons.keyboard_arrow_down_rounded,
                                  size: 19,
                                  color: _open == i
                                      ? Colors.white
                                      : context.springPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Height collapses fully when closed (no reserved
                  // space) while the text slides/fades with it.
                  ClipRect(
                    child: AnimatedAlign(
                      alignment: Alignment.topLeft,
                      heightFactor: _open == i ? 1 : 0,
                      duration: const Duration(milliseconds: 460),
                      curve: Curves.easeOutCubic,
                      child: AnimatedSlide(
                        offset:
                            _open == i ? Offset.zero : const Offset(0, -0.18),
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        child: AnimatedOpacity(
                          opacity: _open == i ? 1 : 0.35,
                          duration: const Duration(milliseconds: 320),
                          child: Padding(
                            padding: const EdgeInsets.only(
                                left: 44, right: 6, bottom: 16),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(_items[i].$2,
                                  style: TextStyle(
                                      color: context.springSubInk,
                                      height: 1.45,
                                      fontWeight: FontWeight.w600)),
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
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Tabs whose content slides in the direction of travel.
class DirectionalTabs extends StatefulWidget {
  const DirectionalTabs({
    super.key,
    this.labels = const ['Overview', 'Metrics', 'Config'],
    this.index,
    this.onChanged,
    this.color,
    this.height,
  });

  /// Tab labels.
  final List<String> labels;

  /// Selected tab; null lets the widget manage its own selection.
  final int? index;

  /// Called with the new index when a tab is tapped.
  final ValueChanged<int>? onChanged;

  /// Recolors gradients and selected states; null uses the
  /// active palette.
  final Color? color;

  /// Overall height; null keeps the designed height.
  final double? height;

  @override
  State<DirectionalTabs> createState() => _DirectionalTabsState();
}

class _DirectionalTabsState extends State<DirectionalTabs> {
  int _index = 0;
  bool _forward = true;

  int get _selected => widget.index ?? _index;
  List<String> get _labels => widget.labels;

  @override
  void didUpdateWidget(DirectionalTabs old) {
    super.didUpdateWidget(old);
    if (widget.index != null && old.index != widget.index) {
      _forward = widget.index! > (old.index ?? _index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(color: widget.color, height: widget.height, child: GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < _labels.length; i++)
                Expanded(
                  child: PressScale(
                    onTap: () {
                      setState(() {
                        _forward = i > _selected;
                        _index = i;
                      });
                      widget.onChanged?.call(i);
                    },
                    child: Column(
                      children: [
                        Text(_labels[i],
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: i == _selected
                                  ? SpringColors.shadeColorTwo
                                  : context.springSubInk.withValues(alpha: 0.6),
                            )),
                        SizedBox(height: 8),
                        AnimatedContainer(
                          duration: Duration(milliseconds: 380),
                          curve: Curves.easeOutCubic,
                          height: 3.5,
                          width: i == _selected ? 54 : 0,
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
              key: ValueKey<int>(_selected),
              width: double.infinity,
              child: switch (_selected) {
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
    ));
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

  void _pointAt(double dx, double slot) {
    final next = (dx / slot).floor().clamp(0, _icons.length - 1);
    if (next != _selected) HapticFeedback.selectionClick();
    setState(() {
      _hoverX = dx;
      _selected = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Always meaningful (selected name + hint at rest, a palette
        // pill while dragging) — never an empty reserved strip.
        SizedBox(
          height: 34,
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: Tween<double>(begin: 0.8, end: 1).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: _hoverX != null
                  ? Container(
                      key: ValueKey<String>('pill-${_names[_selected]}'),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: context.springFlood,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Text(_names[_selected],
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800)),
                    )
                  : Text(
                      '${_names[_selected]} · drag across the dock',
                      key: ValueKey<String>('hint-${_names[_selected]}'),
                      style: TextStyle(
                        color: context.springSubInk,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        GlassBox(
          radius: 30,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: LayoutBuilder(
            builder: (context, c) {
              final slot = c.maxWidth / _icons.length;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _pointAt(d.localPosition.dx, slot),
                onTapUp: (_) => setState(() => _hoverX = null),
                onTapCancel: () => setState(() => _hoverX = null),
                onHorizontalDragUpdate: (d) =>
                    _pointAt(d.localPosition.dx, slot),
                onHorizontalDragEnd: (_) => setState(() => _hoverX = null),
                onHorizontalDragCancel: () =>
                    setState(() => _hoverX = null),
                child: SizedBox(
                  height: 72,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < _icons.length; i++)
                        Expanded(child: _tile(context, i, slot)),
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

  Widget _tile(BuildContext context, int i, double slot) {
    final centre = slot * i + slot / 2;
    final dist = _hoverX == null ? 999.0 : (_hoverX! - centre).abs();
    // Gaussian falloff: the nearest tile magnifies most and its
    // neighbours swell smoothly, macOS-dock style.
    final lift = _hoverX == null
        ? 0.0
        : math.exp(-math.pow(dist / slot, 2) * 1.6).toDouble();
    final selected = i == _selected;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Transform.translate(
          offset: Offset(0, -14 * lift),
          child: AnimatedScale(
            scale: 1 + 0.52 * lift,
            alignment: Alignment.bottomCenter,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                // Selected tile keeps the palette flood at rest too;
                // gradient in both states, so it lerps cleanly.
                gradient: selected
                    ? context.springFlood
                    : _flatGradient(context.springSurface),
                border: Border.all(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.5)
                      : context.springPrimary.withValues(alpha: 0.16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep
                        .withValues(alpha: selected ? 0.38 : 0.10),
                    blurRadius: selected ? 16 : 8,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(_icons[i],
                  color: selected ? Colors.white : context.springSubInk),
            ),
          ),
        ),
        const SizedBox(height: 7),
        AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          width: selected ? 18 : 5,
          height: 5,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: selected
                ? context.springFlood
                : _flatGradient(
                    context.springMutedIcon.withValues(alpha: 0.35)),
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
      mainAxisSize: MainAxisSize.min,
      children: [
        // The launched card collapses to zero height when closed —
        // no invisible card reserving space above the dock row.
        ClipRect(
          child: AnimatedAlign(
            alignment: Alignment.bottomCenter,
            heightFactor: _launched ? 1 : 0,
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: AnimatedScale(
                scale: _launched ? 1 : 0.82,
                alignment: Alignment.bottomCenter,
                duration: const Duration(milliseconds: 560),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: _launched ? 1 : 0.35,
                  duration: const Duration(milliseconds: 300),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: context.springOpaqueCard,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                          color: context.springPrimary.withValues(alpha: 0.18)),
                      boxShadow: [
                        BoxShadow(
                          color: context.springDeep.withValues(
                              alpha: context.springIsDark ? 0.45 : 0.18),
                          blurRadius: 28,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: context.springAccent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(Icons.folder_rounded,
                              color: context.springAccent, size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Files',
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: context.springInk)),
                              Text('Pass, receipts and photos',
                                  style: TextStyle(
                                      color: context.springSubInk,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: context.springMutedIcon),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PressScale(
              onTap: () => setState(() => _launched = !_launched),
              child: AnimatedScale(
                scale: _launched ? 0.92 : 1,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(19),
                    gradient: context.springFlood,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: context.springDeep.withValues(alpha: 0.40),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.folder_rounded,
                      color: Colors.white, size: 30),
                ),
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
                      // Gradient in both states: palette accent when
                      // pinned, flat surface otherwise.
                      gradient: _pinned
                          ? LinearGradient(
                              colors: [
                                context.springAccent,
                                Color.lerp(context.springAccent,
                                    const Color(0xFFB97E06), 0.45)!,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : _flatGradient(context.springSurface),
                      border: Border.all(
                        color: context.springPrimary.withValues(alpha: 0.16),
                      ),
                      boxShadow: _pinned
                          ? [
                              BoxShadow(
                                color: context.springAccent
                                    .withValues(alpha: 0.45),
                                blurRadius: 18,
                                offset: const Offset(0, 9),
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(Icons.description_rounded,
                        // Dark ink on the yellow accent in both themes.
                        color: _pinned
                            ? const Color(0xFF3A2A00)
                            : context.springSubInk,
                        size: 30),
                  ),
                  Positioned(
                    top: -8,
                    right: -8,
                    child: AnimatedScale(
                      scale: _pinned ? 1 : 0.82,
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutBack,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: _pinned
                              ? _flatGradient(SpringColors.success)
                              : context.springFlood,
                          border: Border.all(
                              color: context.springOpaqueCard, width: 2),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          switchInCurve: Curves.easeOutBack,
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(
                            scale: Tween<double>(begin: 0.5, end: 1)
                                .animate(animation),
                            child: child,
                          ),
                          child: Icon(
                              _pinned
                                  ? Icons.check_rounded
                                  : Icons.add_rounded,
                              key: ValueKey<bool>(_pinned),
                              color: Colors.white,
                              size: 16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: Text(
            _pinned
                ? 'Shortcut pinned to the dock'
                : 'Tap the folder to launch, tap a file to pin it',
            key: ValueKey<bool>(_pinned),
            textAlign: TextAlign.center,
            style: TextStyle(
                color: context.springSubInk,
                fontSize: 12,
                fontWeight: FontWeight.w700),
          ),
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
  int? _selected;
  static const _actions = [
    (Icons.call_rounded, 'Call'),
    (Icons.message_rounded, 'Message'),
    (Icons.location_on_rounded, 'Place'),
    (Icons.share_rounded, 'Share'),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        // Height grows only while open — closed, the menu is just
        // the FAB, with no tall empty stage reserved above it.
        return AnimatedContainer(
          duration: const Duration(milliseconds: 560),
          curve: Curves.easeOutCubic,
          height: _open ? 196 : 92,
          width: width,
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < _actions.length; i++)
                AnimatedPositioned(
                  duration: Duration(milliseconds: 540 + i * 70),
                  curve: Curves.easeOutBack,
                  bottom: _open ? 100 : 16,
                  left: _open ? width / 2 - 136 + i * 68 : width / 2 - 32,
                  child: AnimatedScale(
                    // Stretches tall as it leaves the FAB (gooey),
                    // settling round; never shrinks out of existence.
                    scale: _open ? 1 : 0.55,
                    duration: Duration(milliseconds: 500 + i * 70),
                    curve: Curves.easeOutBack,
                    child: PressScale(
                      onTap: _open
                          ? () => setState(() => _selected = i)
                          : null,
                      child: SizedBox(
                        width: 64,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutBack,
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: _selected == i
                                    ? context.springFlood
                                    : _flatGradient(context.springOpaqueCard),
                                border: Border.all(
                                  color: context.springPrimary
                                      .withValues(alpha: 0.22),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: context.springDeep.withValues(
                                        alpha: _selected == i ? 0.38 : 0.16),
                                    blurRadius: 18,
                                    offset: const Offset(0, 9),
                                  ),
                                ],
                              ),
                              child: Icon(_actions[i].$1,
                                  color: _selected == i
                                      ? Colors.white
                                      : context.springPrimary),
                            ),
                            const SizedBox(height: 5),
                            Text(_actions[i].$2,
                                maxLines: 1,
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: _selected == i
                                        ? context.springPrimary
                                        : context.springSubInk)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                bottom: 8,
                child: PressScale(
                  onTap: () => setState(() => _open = !_open),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 460),
                    curve: Curves.easeOutBack,
                    width: _open ? 58 : 68,
                    height: _open ? 58 : 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: context.springFlood,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: context.springDeep.withValues(alpha: 0.45),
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
        );
      },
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
  int? _selected;
  static const _actions = [
    (Icons.call_rounded, 'Call'),
    (Icons.message_rounded, 'Message'),
    (Icons.map_rounded, 'Map'),
    (Icons.share_rounded, 'Share'),
    (Icons.star_rounded, 'Star'),
    (Icons.settings_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          // The stage grows from the centre button to the full ring
          // only while open — no 260px empty square while closed.
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 560),
            curve: Curves.easeOutCubic,
            width: _open ? 264 : 104,
            height: _open ? 264 : 104,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Faint orbit ring the actions bloom onto.
                AnimatedScale(
                  scale: _open ? 1 : 0.42,
                  duration: const Duration(milliseconds: 560),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: _open ? 1 : 0.3,
                    duration: const Duration(milliseconds: 400),
                    child: Container(
                      width: 196,
                      height: 196,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: context.springPrimary.withValues(alpha: 0.22),
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
                for (var i = 0; i < _actions.length; i++)
                  AnimatedContainer(
                    duration: Duration(milliseconds: 580 + i * 55),
                    curve: Curves.easeOutBack,
                    transform: Matrix4.translationValues(
                      _open
                          ? math.cos(i / 6 * math.pi * 2 - math.pi / 2) * 94
                          : 0,
                      _open
                          ? math.sin(i / 6 * math.pi * 2 - math.pi / 2) * 94
                          : 0,
                      0,
                    ),
                    child: AnimatedRotation(
                      turns: _open ? 0 : -0.18,
                      duration: Duration(milliseconds: 540 + i * 55),
                      curve: Curves.easeOutBack,
                      child: AnimatedScale(
                        scale: _open ? 1 : 0.55,
                        duration: Duration(milliseconds: 540 + i * 55),
                        curve: Curves.easeOutBack,
                        child: PressScale(
                          onTap: _open
                              ? () => setState(() => _selected = i)
                              : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 320),
                            curve: Curves.easeOutBack,
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: _selected == i
                                  ? context.springFlood
                                  : _flatGradient(context.springOpaqueCard),
                              border: Border.all(
                                color: context.springPrimary
                                    .withValues(alpha: 0.22),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: context.springDeep.withValues(
                                      alpha: _selected == i ? 0.38 : 0.16),
                                  blurRadius: 18,
                                  offset: const Offset(0, 9),
                                ),
                              ],
                            ),
                            child: Icon(_actions[i].$1,
                                color: _selected == i
                                    ? Colors.white
                                    : context.springPrimary),
                          ),
                        ),
                      ),
                    ),
                  ),
                PressScale(
                  onTap: () => setState(() => _open = !_open),
                  child: AnimatedScale(
                    scale: _open ? 0.9 : 1,
                    duration: const Duration(milliseconds: 460),
                    curve: Curves.easeOutBack,
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: context.springFlood,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep.withValues(alpha: 0.45),
                            blurRadius: 28,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: AnimatedRotation(
                        turns: _open ? 0.375 : 0,
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutBack,
                        child: const Icon(Icons.add_rounded,
                            color: Colors.white, size: 36),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: Text(
            _selected != null
                ? '${_actions[_selected!].$2} selected'
                : _open
                    ? 'Tap an action on the ring'
                    : 'Tap + to bloom the ring',
            key: ValueKey<String>(
                '${_selected ?? -1}-${_open ? 'open' : 'closed'}'),
            style: TextStyle(
                color: context.springSubInk,
                fontSize: 12.5,
                fontWeight: FontWeight.w700),
          ),
        ),
      ],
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
  String _selected = 'Home';

  @override
  Widget build(BuildContext context) {
    final width = _open ? 248.0 : 74 + _pull;
    // 0 closed .. 1 open, following the finger while dragging.
    final progress = _open ? 1.0 : (_pull / 174).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 225,
        decoration: BoxDecoration(
          color: context.springSurface,
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.16),
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.only(left: 74),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.dashboard_rounded,
                        size: 30, color: context.springMutedIcon),
                    const SizedBox(height: 8),
                    Text('Main content',
                        style: TextStyle(
                            color: context.springSubInk,
                            fontWeight: FontWeight.w800)),
                    Text('$_selected selected',
                        style: TextStyle(
                            color: context.springMutedIcon,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
            AnimatedContainer(
              duration:
                  _pull == 0 ? const Duration(milliseconds: 580) : Duration.zero,
              // easeOutBack overshoots the target width slightly,
              // giving the elastic snap its rubber-band settle.
              curve: Curves.easeOutBack,
              width: width.clamp(74.0, 248.0),
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    context.springPrimary.withValues(alpha: 0.94),
                    context.springDeep.withValues(alpha: 0.90),
                  ],
                ),
                borderRadius:
                    const BorderRadius.horizontal(right: Radius.circular(30)),
                border: Border(
                  right: BorderSide(
                      color: Colors.white.withValues(alpha: 0.28)),
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep
                        .withValues(alpha: 0.18 + 0.22 * progress),
                    blurRadius: 18 + 14 * progress,
                    offset: const Offset(8, 0),
                  ),
                ],
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _open = !_open),
                onHorizontalDragUpdate: (d) => setState(() {
                  // Dragging from open starts at full width, so the
                  // drawer follows the finger instead of jumping shut.
                  final base = _open ? 174.0 : _pull;
                  _open = false;
                  _pull = (base + d.delta.dx).clamp(0.0, 190.0);
                }),
                onHorizontalDragEnd: (d) => setState(() {
                  final flung = (d.primaryVelocity ?? 0) > 420;
                  _open = _pull > 85 || flung;
                  _pull = 0;
                }),
                onHorizontalDragCancel: () => setState(() => _pull = 0),
                child: ClipRRect(
                  borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(30)),
                  child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedRotation(
                            turns: progress * 0.25,
                            duration: const Duration(milliseconds: 200),
                            child: const Icon(Icons.menu_rounded,
                                color: Colors.white, size: 30),
                          ),
                          const SizedBox(height: 22),
                          // Items are always mounted and ride the pull:
                          // each slides/fades in as the drawer widens
                          // past it (clipped by the drawer edge), so
                          // nothing pops in at a threshold.
                          _drawerItem(Icons.home_rounded, 'Home', 0, progress),
                          _drawerItem(
                              Icons.person_rounded, 'Profile', 1, progress),
                          _drawerItem(Icons.settings_rounded, 'Settings', 2,
                              progress),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 8,
                      bottom: 26,
                      child: Opacity(
                        opacity: (1 - progress * 1.6).clamp(0.0, 1.0),
                        child: const RotatedBox(
                          quarterTurns: 3,
                          child: Text('DRAG →',
                              style: TextStyle(
                                  color: Colors.white70,
                                  letterSpacing: 2,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900)),
                        ),
                      ),
                    ),
                    // Grip dots on the leading edge.
                    Positioned(
                      right: 9,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < 3; i++)
                              Container(
                                width: 5,
                                height: 5,
                                margin: const EdgeInsets.symmetric(vertical: 3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white
                                      .withValues(alpha: 0.35 + 0.4 * progress),
                                ),
                              ),
                          ],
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
    );
  }

  Widget _drawerItem(IconData icon, String label, int i, double progress) {
    final t = ((progress - i * 0.18) / 0.55).clamp(0.0, 1.0);
    final selected = _selected == label;
    // Full natural width via OverflowBox; the drawer's ClipRRect
    // reveals it as the drawer widens, so the row never overflows.
    return OverflowBox(
      minWidth: 0,
      maxWidth: 188,
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: 188,
        child: Opacity(
          opacity: 0.2 + 0.8 * t,
          child: Transform.translate(
            offset: Offset(-18 * (1 - t), 0),
            child: PressScale(
              onTap: progress > 0.6
                  ? () => setState(() => _selected = label)
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.only(bottom: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: _flatGradient(
                      Colors.white.withValues(alpha: selected ? 0.22 : 0.0)),
                  border: Border.all(
                    color:
                        Colors.white.withValues(alpha: selected ? 0.4 : 0.0),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: Colors.white),
                    const SizedBox(width: 13),
                    Text(label,
                        maxLines: 1,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800)),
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
                              size: (iconSize ?? 22),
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
          child: PressScale(
            onTap: () {
              setState(() => _open = !_open);
              widget.onCenterTap();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 420),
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
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                child: Icon(centerIcon, color: Colors.white, size: (widget.iconSize ?? 28)),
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
                                        size: (widget.iconSize ?? 22),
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
            ],
          ),
        ],
      ),
    ));
  }
}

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
          duration: const Duration(milliseconds: 620),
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
                            child: PressScale(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                onChanged(i);
                              },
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
                                              overflow: TextOverflow.clip,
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
                      ],
                    ),
                  ),
                  // Search orb is the TOP layer with an opaque,
                  // enlarged hit area so taps always land, in both
                  // expanded and minimised states.
                  Positioned(
                    left: orbLeft - 8,
                    top: (height - orb) / 2 - 8,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) {
                        HapticFeedback.mediumImpact();
                        setState(() => _orbPulse++);
                        widget.onSearchTap?.call();
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey(_orbPulse),
                        tween: Tween(begin: _orbPulse == 0 ? 1.0 : 0.82, end: 1.0),
                        duration: const Duration(milliseconds: 480),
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
                            color: Colors.white, size: (widget.iconSize ?? 26) - 2 * t),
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
          duration: const Duration(milliseconds: 520),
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
                      duration: const Duration(milliseconds: 520),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => CustomPaint(
                        painter: _GooeyPainter(
                          from: Offset(centreX, 208 - 34),
                          targets: targets,
                          progress: t,
                          color: context.springPrimary,
                        ),
                      ),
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
                            child: PressScale(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onChanged(i);
                              },
                              child: Center(
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 320),
                                  opacity: _open ? 0.30 : 1,
                                  child: _navIcon(context, widget.items[i],
                                      i == widget.index),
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
                  child: PressScale(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      setState(() => _open = !_open);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 420),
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
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutBack,
                        child: Icon(widget.centerIcon,
                            color: Colors.white, size: (widget.iconSize ?? 30)),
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
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutCubic,
      left: (_open ? target.dx : centreX) - 38,
      top: _open ? target.dy - 27 : 147,
      width: 76,
      child: AnimatedScale(
        scale: _open ? 1 : 0,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOutCubic,
        child: AnimatedOpacity(
        duration: const Duration(milliseconds: 260),
        opacity: _open ? 1 : 0,
        child: IgnorePointer(
          ignoring: !_open,
          child: PressScale(
            onTap: () {
              HapticFeedback.selectionClick();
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
                  child: CustomPaint(
                    painter: _SagPainter(
                      centreX: centre,
                      fill: context.springOpaqueCard,
                      rim: context.springPrimary.withValues(alpha: 0.16),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 68,
                  child: Row(
                    children: [
                      for (var i = 0; i < widget.items.length; i++)
                        Expanded(
                          child: Center(
                            child: Opacity(
                              opacity: i == nearest ? 0 : 1,
                              child: _navIcon(context, widget.items[i], false),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                AnimatedPositioned(
                  duration: _dragX == null
                      ? const Duration(milliseconds: 460)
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
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Icon(widget.items[nearest].icon,
                            color: Colors.white, size: (widget.iconSize ?? 25)),
                        _navBadge(widget.items[nearest].badge),
                      ],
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

  void _select(double x, double slot) {
    final i = (x / slot).floor().clamp(0, widget.items.length - 1);
    if (i != widget.index) {
      HapticFeedback.selectionClick();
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
                ? const Duration(milliseconds: 520)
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
                  child: CustomPaint(
                    painter: _WavePainter(
                      centreX: animCentre,
                      fill: context.springIsDark
                          ? const Color(0xFF141C2E)
                          : context.springOpaqueCard,
                      rim: context.springPrimary.withValues(alpha: 0.14),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 72,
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
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Icon(widget.items[animNearest].icon,
                            color: Colors.white, size: (widget.iconSize ?? 25)),
                        _navBadge(widget.items[animNearest].badge),
                      ],
                    ),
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
      HapticFeedback.selectionClick();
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
              child: PressScale(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(i);
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      key: ValueKey('pogo-$i-${i == index}'),
                      tween: Tween(begin: 0, end: i == index ? 1 : 0),
                      duration: const Duration(milliseconds: 640),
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
                      duration: const Duration(milliseconds: 380),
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
                  Expanded(child: _item(context, i, slot)),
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
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            child: _navIcon(context, widget.items[i], i == widget.index,
                size: (widget.iconSize ?? 24)),
          ),
        ),
        const SizedBox(height: 3),
        Text(widget.items[i].label,
            maxLines: 1,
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
      HapticFeedback.selectionClick();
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
                    duration: const Duration(milliseconds: 560),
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
                            child: _row(context, inverted: true),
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
            child: Column(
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
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: inverted
                            ? Colors.white
                            : (i == widget.index
                                ? Colors.transparent
                                : context.springMutedIcon))),
              ],
            ),
          ),
      ],
    );
  }

  void _select(double x, double slot) {
    final i = (x / slot).floor().clamp(0, widget.items.length - 1);
    if (i != widget.index) {
      HapticFeedback.selectionClick();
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

  void _handleTap(double dx, double width) {
    if (!_expanded) {
      HapticFeedback.selectionClick();
      setState(() => _expanded = true);
      return;
    }
    final slot = width / widget.items.length;
    final i = (dx / slot).floor().clamp(0, widget.items.length - 1);
    if (i != widget.index) {
      HapticFeedback.selectionClick();
      widget.onChanged(i);
    }
    setState(() => _expanded = false);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.items[widget.index];
    return springCustomize(color: widget.color, iconSize: widget.iconSize, child: LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: _expanded ? 1.0 : 0.0),
          duration: const Duration(milliseconds: 560),
          curve: Curves.easeOutBack,
          builder: (context, rawT, child) {
            final t = rawT.clamp(0.0, 1.0);
            // Island fits icon + label (+ badge) snugly, height 52.
            final fitWidth = 96 +
                selected.label.length * 8.5 +
                (selected.badge > 0 ? 30 : 0);
            final islandWidth =
                fitWidth.clamp(132.0, math.min(196.0, maxWidth * 0.62));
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
                                                duration: const Duration(
                                                    milliseconds: 280),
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
                          ],
                        ),
                      ),
                      // Collapsed island content.
                      IgnorePointer(
                        child: Opacity(
                          opacity: (1 - t * 1.6).clamp(0.0, 1.0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(selected.icon,
                                  size: (widget.iconSize ?? 21), color: context.springPrimary),
                              const SizedBox(width: 8),
                              Text(selected.label,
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
                                  color: Colors.white.withValues(alpha: 0.55)),
                            ],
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
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() => _open = !_open);
    if (_open) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  void _select(int i) {
    if (i != widget.index) {
      HapticFeedback.selectionClick();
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
            return SizedBox(
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Orbit ring.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _OrbitRingPainter(
                          centre: centre,
                          radiusX: 130 * tc,
                          radiusY: 120 * tc,
                          color: context.springPrimary
                              .withValues(alpha: 0.28 * tc),
                        ),
                      ),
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
                        centre.dx + math.cos(angle) * 130 * local,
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
                                child: GestureDetector(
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
                                          _navBadge(widget.items[i].badge),
                                    ],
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
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutBack,
                          child: Icon(widget.centerIcon,
                              color: Colors.white, size: (widget.iconSize ?? 28)),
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
  void dispose() {
    _spring.dispose();
    super.dispose();
  }

  void _release() {
    if (_drag.distance > 36) HapticFeedback.selectionClick();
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
          duration: const Duration(milliseconds: 560),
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
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  if (i == widget.index) return;
                                  HapticFeedback.selectionClick();
                                  _spring.stop();
                                  setState(() => _drag = Offset.zero);
                                  widget.onChanged(i);
                                },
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
                        ],
                      ),
                    ),
                  ),
                  // Elastic rope from the bar anchor to the icon.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _RopePainter(
                          anchor: Offset(anchorX, height - 66),
                          end: iconCentre,
                          color: context.springPrimary,
                        ),
                      ),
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
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: context.springFlood,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35)),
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
                                color: Colors.white, size: (widget.iconSize ?? 25)),
                            _navBadge(widget.items[widget.index].badge),
                          ],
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
    HapticFeedback.selectionClick();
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
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _select(i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 320),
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
          duration: const Duration(milliseconds: 620),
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
                      child: CustomPaint(
                        painter: _LiquidBridgePainter(
                          leftEdge: leftWidth,
                          rightEdge: leftWidth + gap,
                          color: context.springPrimary,
                        ),
                      ),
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
    for (var i = 0; i < count; i++) {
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
    if (_particles.length > 90) {
      _particles.removeRange(0, _particles.length - 90);
    }
    if (!_ticker.isActive) _ticker.start();
  }

  void _selectAt(double x, double slot) {
    final i = (x / slot).floor().clamp(0, widget.items.length - 1);
    if (i != widget.index) {
      HapticFeedback.selectionClick();
      widget.onChanged(i);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                      ? const Duration(milliseconds: 460)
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
                    child: CustomPaint(
                      painter: _ParticlePainter(
                        particles: _particles,
                        primary: context.springPrimary,
                        accent: context.springAccent,
                      ),
                    ),
                  ),
                ),
                Row(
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
      HapticFeedback.selectionClick();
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
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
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
                      ? const Duration(milliseconds: 380)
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
                  ? const Duration(milliseconds: 460)
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              builder: (context, centre, _) {
                final stretch =
                    1 + ((centre - target).abs() / slot).clamp(0.0, 0.9);
                return Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _GooeyTabPainter(
                          centre: centre,
                          radius: 22,
                          slot: slot,
                          stretch: stretch,
                          gradient: context.springFlood,
                        ),
                      ),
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
                      ? const Duration(milliseconds: 420)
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
              child: PressScale(
                onTap: () {
                  if (i != widget.index) widget.onChanged(i);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 420),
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
                      ? const Duration(milliseconds: 420)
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
                        duration: const Duration(milliseconds: 200),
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
                        ? const Duration(milliseconds: 380)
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
                  ? const Duration(milliseconds: 520)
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
  )..repeat();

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
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 5),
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
                                duration:
                                    const Duration(milliseconds: 650),
                                curve: Curves.easeOutCubic,
                                builder: (context, level, _) =>
                                    AnimatedBuilder(
                                  animation: _wave,
                                  builder: (context, _) => CustomPaint(
                                    painter: _WaveFillPainter(
                                      phase: _wave.value * math.pi * 2,
                                      level: level,
                                      gradient: context.springFlood,
                                    ),
                                  ),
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
  )..repeat();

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
                  ? const Duration(milliseconds: 460)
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
    if (oldWidget.index != widget.index) _flip.forward(from: 0);
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                  ? const Duration(milliseconds: 420)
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
                            Expanded(child: _label(i)),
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
                  ? const Duration(milliseconds: 680)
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
                      child: CustomPaint(
                        painter: _ElasticRopePainter(
                          centre: centre,
                          color: context.springPrimary,
                          gradient: context.springFlood,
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
    if (oldWidget.index != widget.index) _burst.forward(from: 0);
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                  ? const Duration(milliseconds: 440)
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
                          builder: (context, _) => CustomPaint(
                            painter: _BurstPainter(
                              centre: Offset(target, 42),
                              progress: _burst.value,
                              primary: context.springPrimary,
                              accent: context.springAccent,
                            ),
                          ),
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
  });

  final Offset centre;
  final double progress;
  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final eased = Curves.easeOutCubic.transform(progress);
    const count = 18;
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
      old.accent != accent;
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
    if (oldWidget.index != widget.index) _scramble.forward(from: 0);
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
                  ? const Duration(milliseconds: 420)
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
                                                : context.springMutedIcon,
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

// ===========================================================================
// Premium dock & toolbar + lists & rows (added locally; existing untouched)
// ===========================================================================

/// Status caption shared by the premium dock/list widgets below, so every
/// interaction produces immediately readable feedback.
class _NavStatus extends StatelessWidget {
  const _NavStatus(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.35),
          end: Offset.zero,
        ).animate(animation),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: Row(
        key: ValueKey<String>(text),
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: context.springFlood,
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: context.springSubInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A coverflow dock: app tiles fan out in 3D and the centred tile faces
/// you at full size. Drag to browse (it snaps to the nearest tile), tap a
/// side tile to centre it, tap the centre tile to "launch" it.
///
/// ```dart
/// CoverflowDock(onChanged: (i) => debugPrint('centred $i'))
/// ```
class CoverflowDock extends StatefulWidget {
  /// Creates a coverflow dock.
  const CoverflowDock({
    super.key,
    this.items = const [
      NavItem(Icons.home_rounded, 'Home'),
      NavItem(Icons.route_rounded, 'Routes'),
      NavItem(Icons.calendar_month_rounded, 'Calendar'),
      NavItem(Icons.notifications_rounded, 'Alerts', badge: 3),
      NavItem(Icons.person_rounded, 'Profile'),
    ],
    this.initialIndex = 2,
    this.color,
    this.onChanged,
  });

  /// Tiles shown in the dock.
  final List<NavItem> items;

  /// Tile centred when first built.
  final int initialIndex;

  /// Recolours the centred tile; null uses the active palette.
  final Color? color;

  /// Called with the centred index after a drag or tap settles.
  final ValueChanged<int>? onChanged;

  @override
  State<CoverflowDock> createState() => _CoverflowDockState();
}

class _CoverflowDockState extends State<CoverflowDock> {
  late double _pos = widget.initialIndex
      .clamp(0, math.max(0, widget.items.length - 1))
      .toDouble();
  bool _dragging = false;
  String? _launched;

  int get _centred => _pos.round().clamp(0, widget.items.length - 1);

  void _settle() {
    setState(() {
      _dragging = false;
      _pos = _centred.toDouble();
    });
    widget.onChanged?.call(_centred);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassBox(
              radius: 30,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              child: LayoutBuilder(
                builder: (context, c) {
                  final centreX = c.maxWidth / 2;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (_) =>
                        setState(() => _dragging = true),
                    onHorizontalDragUpdate: (d) => setState(() {
                      _launched = null;
                      _pos = (_pos - d.delta.dx / 64)
                          .clamp(0.0, (widget.items.length - 1).toDouble());
                    }),
                    onHorizontalDragEnd: (d) {
                      // A fling carries one extra tile in its
                      // direction before snapping to centre.
                      final velocity = d.primaryVelocity ?? 0;
                      if (velocity.abs() > 520) {
                        _pos = (_pos + (velocity < 0 ? 1 : -1)).clamp(
                            0.0, (widget.items.length - 1).toDouble());
                      }
                      HapticFeedback.selectionClick();
                      _settle();
                    },
                    onHorizontalDragCancel: _settle,
                    child: SizedBox(
                      height: 104,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (var i = 0; i < widget.items.length; i++)
                            _tile(context, i, centreX),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _launched != null
                  ? 'Launched $_launched'
                  : '${widget.items[_centred].label} · drag, or tap centre to launch',
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, int i, double centreX) {
    final offset = i - _pos;
    final distance = offset.abs();
    final scale = (1 - distance * 0.16).clamp(0.55, 1.0);
    final isCentre = i == _centred && distance < 0.5;
    return AnimatedPositioned(
      duration:
          _dragging ? Duration.zero : const Duration(milliseconds: 460),
      curve: Curves.easeOutBack,
      left: centreX - 34 + offset * 66,
      top: 8 + distance * 9,
      child: AnimatedContainer(
        duration: _dragging
            ? Duration.zero
            : const Duration(milliseconds: 460),
        curve: Curves.easeOutBack,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0016)
          ..rotateY((-offset * 0.62).clamp(-1.05, 1.05))
          ..scaleByDouble(scale, scale, 1, 1),
        transformAlignment: Alignment.center,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            if (isCentre) {
              setState(() => _launched = widget.items[i].label);
            } else {
              setState(() {
                _launched = null;
                _pos = i.toDouble();
              });
              widget.onChanged?.call(i);
            }
          },
          child: Opacity(
            opacity: (1 - distance * 0.22).clamp(0.35, 1.0),
            child: Container(
              width: 68,
              height: 84,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                // Gradient in both states so a tile becoming centred
                // lerps flood-to-flat with no colour/gradient flash.
                gradient: isCentre
                    ? context.springFlood
                    : _flatGradient(context.springSurface),
                border: Border.all(
                  color: isCentre
                      ? Colors.white.withValues(alpha: 0.55)
                      : context.springPrimary.withValues(alpha: 0.20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep
                        .withValues(alpha: isCentre ? 0.36 : 0.12),
                    blurRadius: isCentre ? 20 : 8,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.items[i].icon,
                          size: 30,
                          color: isCentre
                              ? Colors.white
                              : context.springSubInk,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          widget.items[i].label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isCentre
                                ? Colors.white
                                : context.springSubInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.items[i].badge > 0)
                    Positioned(
                      top: 7,
                      right: 7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: SpringColors.danger,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Text(
                          '${widget.items[i].badge}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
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
    );
  }
}

/// A contextual toolbar that morphs between Edit, Format and Share modes:
/// the pill resizes smoothly and its actions slide-swap. Tapping an action
/// highlights it and names it in the caption.
///
/// ```dart
/// MorphingToolbar(onAction: (mode, action) => debugPrint('$mode/$action'))
/// ```
class MorphingToolbar extends StatefulWidget {
  /// Creates a morphing contextual toolbar.
  const MorphingToolbar({super.key, this.color, this.onAction});

  /// Recolours the toolbar; null uses the active palette.
  final Color? color;

  /// Called with the mode name and action label when an action is tapped.
  final void Function(String mode, String action)? onAction;

  @override
  State<MorphingToolbar> createState() => _MorphingToolbarState();
}

class _MorphingToolbarState extends State<MorphingToolbar> {
  static const _modes = ['Edit', 'Format', 'Share'];
  static const _modeIcons = [
    Icons.edit_rounded,
    Icons.text_format_rounded,
    Icons.share_rounded,
  ];
  static const _actions = <List<NavItem>>[
    [
      NavItem(Icons.undo_rounded, 'Undo'),
      NavItem(Icons.redo_rounded, 'Redo'),
      NavItem(Icons.content_cut_rounded, 'Cut'),
      NavItem(Icons.content_copy_rounded, 'Copy'),
      NavItem(Icons.content_paste_rounded, 'Paste'),
    ],
    [
      NavItem(Icons.format_bold_rounded, 'Bold'),
      NavItem(Icons.format_italic_rounded, 'Italic'),
      NavItem(Icons.format_underlined_rounded, 'Underline'),
      NavItem(Icons.format_align_left_rounded, 'Align'),
    ],
    [
      NavItem(Icons.link_rounded, 'Copy link'),
      NavItem(Icons.mail_rounded, 'Email'),
      NavItem(Icons.chat_bubble_rounded, 'Message'),
      NavItem(Icons.qr_code_2_rounded, 'QR code'),
      NavItem(Icons.print_rounded, 'Print'),
      NavItem(Icons.download_rounded, 'Export'),
    ],
  ];

  int _mode = 0;
  int _direction = 1; // slide direction of the last mode change
  String? _lastAction;

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _modes.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  PressScale(
                    onTap: () => setState(() {
                      _direction = i >= _mode ? 1 : -1;
                      _mode = i;
                      _lastAction = null;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: i == _mode
                            ? context.springFlood
                            : _flatGradient(context.springSurface),
                        border: Border.all(
                          color: context.springPrimary.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _modeIcons[i],
                            size: 16,
                            color: i == _mode
                                ? Colors.white
                                : context.springSubInk,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _modes[i],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: i == _mode
                                  ? Colors.white
                                  : context.springSubInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedContainer(
              duration: const Duration(milliseconds: 480),
              curve: Curves.easeOutBack,
              width: 56.0 * _actions[_mode].length + 16,
              child: GlassBox(
                radius: 999,
                padding: const EdgeInsets.all(8),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 340),
                  switchInCurve: Curves.easeOutBack,
                  transitionBuilder: (child, animation) => SlideTransition(
                    position: Tween<Offset>(
                      begin: Offset(0.14 * _direction, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Row(
                    key: ValueKey<int>(_mode),
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final action in _actions[_mode])
                        _actionButton(context, action),
                    ],
                  ),
                ),
              ),
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _lastAction == null
                  ? '${_modes[_mode]} tools · tap an action'
                  : '${_modes[_mode]} → $_lastAction',
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton(BuildContext context, NavItem action) {
    final active = _lastAction == action.label;
    return PressScale(
      onTap: () {
        setState(() => _lastAction = action.label);
        widget.onAction?.call(_modes[_mode], action.label);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutBack,
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: active
              ? context.springFlood
              : _flatGradient(
                  context.springPrimary.withValues(alpha: 0.10)),
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.16),
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Icon(
          action.icon,
          size: 22,
          color: active ? Colors.white : context.springSubInk,
        ),
      ),
    );
  }
}

/// A morphing editing toolbar: a compact glass pill with quick actions
/// and a gradient plus button in the centre. Tapping the plus rotates it
/// into a close cross while the pill itself morphs open into a full
/// editing grid — Trim, Crop, Enhance, Text, Audio, Speed, Duplicate,
/// Undo, Share, Save, Delete and Close — whose cells rise in staggered.
/// Tapping an action selects it and names it in the caption; Close (or
/// the cross) morphs the panel back into the pill. The closed pill
/// reserves no empty space for the grid.
///
/// ```dart
/// MorphingEditToolbar(onAction: (a) => debugPrint('edit $a'))
/// ```
class MorphingEditToolbar extends StatefulWidget {
  /// Creates a morphing editing toolbar.
  const MorphingEditToolbar({super.key, this.color, this.onAction});

  /// Recolours the toolbar; null uses the active palette.
  final Color? color;

  /// Called with the action label when an editing action is tapped.
  final ValueChanged<String>? onAction;

  @override
  State<MorphingEditToolbar> createState() => _MorphingEditToolbarState();
}

class _MorphingEditToolbarState extends State<MorphingEditToolbar> {
  static const _actions = <NavItem>[
    NavItem(Icons.content_cut_rounded, 'Trim'),
    NavItem(Icons.crop_rounded, 'Crop'),
    NavItem(Icons.auto_awesome_rounded, 'Enhance'),
    NavItem(Icons.text_fields_rounded, 'Text'),
    NavItem(Icons.graphic_eq_rounded, 'Audio'),
    NavItem(Icons.speed_rounded, 'Speed'),
    NavItem(Icons.control_point_duplicate_rounded, 'Duplicate'),
    NavItem(Icons.undo_rounded, 'Undo'),
    NavItem(Icons.ios_share_rounded, 'Share'),
    NavItem(Icons.save_rounded, 'Save'),
    NavItem(Icons.delete_outline_rounded, 'Delete'),
    NavItem(Icons.close_rounded, 'Close'),
  ];

  // Quick actions flanking the plus button while closed.
  static const _quick = <int>[0, 1, 3, 8];

  bool _open = false;
  String? _selected;

  void _tapAction(NavItem action) {
    if (action.label == 'Close') {
      setState(() => _open = false);
      return;
    }
    setState(() => _selected = action.label);
    widget.onAction?.call(action.label);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) {
          final reduceMotion = MediaQuery.disableAnimationsOf(context);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final fullWidth = constraints.maxWidth;
                  final closedWidth = math.min(320.0, fullWidth);
                  return TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: _open ? 1 : 0),
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 560),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, _) {
                      final width =
                          closedWidth + (fullWidth - closedWidth) * t;
                      final radius = 999 - (999 - 34) * t;
                      return Center(
                        child: SizedBox(
                          width: width,
                          child: GlassBox(
                            radius: radius,
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _topBar(context, t),
                                if (t > 0.001)
                                  ClipRect(
                                    child: Align(
                                      alignment: Alignment.topCenter,
                                      heightFactor: t.clamp(0.0, 1.0),
                                      child: _grid(context, t),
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
              ),
              const SizedBox(height: 10),
              _NavStatus(
                _selected == null
                    ? (_open
                        ? 'Editing tools · tap an action'
                        : 'Tap + to expand editing tools')
                    : '$_selected selected',
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _topBar(BuildContext context, double t) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Expanded(child: _quickButton(context, _actions[_quick[0]])),
          Expanded(child: _quickButton(context, _actions[_quick[1]])),
          // The plus button: rotates into a close cross as the panel
          // morphs open, and back again as it closes.
          PressScale(
            onTap: () => setState(() => _open = !_open),
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: context.springFlood,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.55),
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.38),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Transform.rotate(
                angle: t * math.pi / 4,
                child: const Icon(
                  Icons.add_rounded,
                  size: 28,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          Expanded(child: _quickButton(context, _actions[_quick[2]])),
          Expanded(child: _quickButton(context, _actions[_quick[3]])),
        ],
      ),
    );
  }

  Widget _quickButton(BuildContext context, NavItem action) {
    final active = _selected == action.label;
    return PressScale(
      onTap: () => _tapAction(action),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutBack,
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: active
                ? context.springFlood
                : _flatGradient(
                    context.springPrimary.withValues(alpha: 0.10)),
            border: Border.all(
              color: context.springPrimary.withValues(alpha: 0.16),
            ),
          ),
          child: Icon(
            action.icon,
            size: 21,
            color: active ? Colors.white : context.springSubInk,
          ),
        ),
      ),
    );
  }

  Widget _grid(BuildContext context, double t) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var row = 0; row < 3; row++) ...[
            if (row > 0) const SizedBox(height: 8),
            Row(
              children: [
                for (var col = 0; col < 4; col++) ...[
                  if (col > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _cell(context, _actions[row * 4 + col],
                        row * 4 + col, t),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, NavItem action, int index, double t) {
    // Each cell rises and settles a beat after its neighbour, so the
    // grid cascades open instead of appearing all at once.
    final local = ((t - index * 0.035) / 0.55).clamp(0.0, 1.0);
    final eased = Curves.easeOutBack.transform(local);
    final active = _selected == action.label;
    final danger = action.label == 'Delete';
    return Transform.translate(
      offset: Offset(0, 18 * (1 - local)),
      child: Transform.scale(
        scale: 0.82 + 0.18 * eased,
        child: PressScale(
          onTap: () => _tapAction(action),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutBack,
            height: 74,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: active
                  ? context.springFlood
                  : _flatGradient(context.springSurface),
              border: Border.all(
                color: danger
                    ? SpringColors.danger.withValues(alpha: 0.45)
                    : context.springPrimary.withValues(alpha: 0.18),
              ),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: context.springDeep.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  action.icon,
                  size: 23,
                  color: active
                      ? Colors.white
                      : (danger
                          ? SpringColors.danger
                          : context.springSubInk),
                ),
                const SizedBox(height: 5),
                Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: active
                        ? Colors.white
                        : (danger
                            ? SpringColors.danger
                            : context.springSubInk),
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

/// A reading toolbar that hides while you scroll down through its mini
/// article and springs back the moment you scroll up, with a reading
/// progress line filling along its base.
///
/// ```dart
/// const ScrollHideToolbar(title: 'Morning routes')
/// ```
class ScrollHideToolbar extends StatefulWidget {
  /// Creates a scroll-aware toolbar over a mini article.
  const ScrollHideToolbar({
    super.key,
    this.title = 'Morning routes',
    this.color,
    this.onProgress,
  });

  /// Title shown in the toolbar.
  final String title;

  /// Recolours the toolbar; null uses the active palette.
  final Color? color;

  /// Called with reading progress (0 to 1) as the article scrolls.
  final ValueChanged<double>? onProgress;

  @override
  State<ScrollHideToolbar> createState() => _ScrollHideToolbarState();
}

class _ScrollHideToolbarState extends State<ScrollHideToolbar> {
  final ScrollController _scroll = ScrollController();
  double _progress = 0;
  bool _visible = true;
  double _lastOffset = 0;
  String? _action;

  static const _lines = [
    'Route 4 leaves the depot at 7:10 sharp.',
    'Aarav boards first, then Meera at the gate.',
    'The bridge crossing adds four quiet minutes.',
    'Guardians get a live ping at every stop.',
    'School gate handoff is confirmed by scan.',
    'Route 7 loops back through the market lane.',
    'Rain plan: covered pickup at the north porch.',
    'Every seat is named, every driver familiar.',
    'The afternoon run mirrors the morning one.',
    'Safe. Consistent. Every day.',
  ];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final offset = _scroll.offset;
    final max = _scroll.position.maxScrollExtent;
    final delta = offset - _lastOffset;
    setState(() {
      _progress = max <= 0 ? 0 : (offset / max).clamp(0.0, 1.0);
      if (offset <= 4) {
        _visible = true;
      } else if (delta > 3) {
        _visible = false;
      } else if (delta < -3) {
        _visible = true;
      }
    });
    _lastOffset = offset;
    widget.onProgress?.call(_progress);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Container(
                height: 248,
                decoration: BoxDecoration(
                  color: context.springSurface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: context.springPrimary.withValues(alpha: 0.20),
                  ),
                ),
                child: Stack(
                  children: [
                    ListView.builder(
                      controller: _scroll,
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 76, 18, 18),
                      itemCount: _lines.length,
                      itemBuilder: (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: context.springPrimary
                                    .withValues(alpha: 0.14),
                              ),
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: context.springPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _lines[i],
                                style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                  color: context.springInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 460),
                      curve: Curves.easeOutBack,
                      left: 12,
                      right: 12,
                      top: _visible ? 12 : -76,
                      child: AnimatedScale(
                        scale: _visible ? 1 : 0.92,
                        duration: const Duration(milliseconds: 460),
                        curve: Curves.easeOutCubic,
                        child: GlassBox(
                        radius: 999,
                        padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    widget.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: context.springInk,
                                    ),
                                  ),
                                ),
                                _toolIcon(context, Icons.bookmark_rounded,
                                    'Bookmarked'),
                                _toolIcon(context, Icons.share_rounded,
                                    'Share ready'),
                              ],
                            ),
                            const SizedBox(height: 7),
                            // Palette-gradient progress fill that
                            // tracks the scroll position exactly.
                            Container(
                              height: 5,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: context.springPrimary
                                    .withValues(alpha: 0.16),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: _progress.clamp(0.02, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    gradient: LinearGradient(
                                      colors: [
                                        context.springPrimary,
                                        context.springAccent,
                                      ],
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
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _action ??
                  (_visible
                      ? 'Scroll down — toolbar hides · ${(_progress * 100).round()}% read'
                      : 'Toolbar hidden · scroll up to reveal'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toolIcon(BuildContext context, IconData icon, String message) {
    final active = _action == message;
    return PressScale(
      onTap: () => setState(() => _action = active ? null : message),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        width: 38,
        height: 38,
        margin: const EdgeInsets.only(left: 6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: active
              ? context.springFlood
              : _flatGradient(
                  context.springPrimary.withValues(alpha: 0.12)),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Icon(icon,
            size: 19, color: active ? Colors.white : context.springPrimary),
      ),
    );
  }
}

/// A command bar that grows into a palette: tap it and quick actions
/// unfold beneath with a stagger; filter chips narrow the list, tapping
/// a command runs it (caption confirms) and collapses the palette.
/// Closed, it occupies only the bar's height — no reserved space.
///
/// ```dart
/// CommandPaletteBar(onCommand: (c) => debugPrint(c))
/// ```
class CommandPaletteBar extends StatefulWidget {
  /// Creates a command palette bar.
  const CommandPaletteBar({super.key, this.color, this.onCommand});

  /// Recolours the bar; null uses the active palette.
  final Color? color;

  /// Called with the chosen command label.
  final ValueChanged<String>? onCommand;

  @override
  State<CommandPaletteBar> createState() => _CommandPaletteBarState();
}

class _CommandPaletteBarState extends State<CommandPaletteBar> {
  static const _filters = ['All', 'Trips', 'People', 'Settings'];
  static const _commands = <(String, String, IconData)>[
    ('Trips', 'Start morning route', Icons.route_rounded),
    ('Trips', 'Add a new stop', Icons.add_location_alt_rounded),
    ('Trips', 'Share live tracking', Icons.share_location_rounded),
    ('People', 'Message guardian', Icons.chat_bubble_rounded),
    ('People', 'Assign a driver', Icons.person_add_rounded),
    ('Settings', 'Notification preferences', Icons.notifications_rounded),
    ('Settings', 'Appearance and palette', Icons.palette_rounded),
  ];

  bool _open = false;
  String _filter = 'All';
  String? _ran;

  List<(String, String, IconData)> get _visible => _filter == 'All'
      ? _commands
      : _commands.where((c) => c.$1 == _filter).toList();

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassBox(
              radius: 28,
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PressScale(
                    onTap: () => setState(() {
                      _open = !_open;
                      _ran = null;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: _open
                            ? context.springFlood
                            : _flatGradient(context.springSurface),
                        border: Border.all(
                          color:
                              context.springPrimary.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            color:
                                _open ? Colors.white : context.springPrimary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _open
                                  ? 'Choose a command…'
                                  : 'Quick commands',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: _open
                                    ? Colors.white
                                    : context.springInk,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(7),
                              color: (_open
                                      ? Colors.white
                                      : context.springPrimary)
                                  .withValues(alpha: 0.16),
                            ),
                            child: Text(
                              '⌘K',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: _open
                                    ? Colors.white
                                    : context.springPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          AnimatedRotation(
                            turns: _open ? 0.5 : 0,
                            duration: const Duration(milliseconds: 360),
                            curve: Curves.easeOutBack,
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _open
                                  ? Colors.white
                                  : context.springMutedIcon,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 460),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: !_open
                        ? const SizedBox(width: double.infinity)
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  for (final f in _filters) ...[
                                    if (f != _filters.first)
                                      const SizedBox(width: 7),
                                    _filterChip(context, f),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 10),
                              for (var i = 0; i < _visible.length; i++)
                                _commandRow(context, _visible[i], i),
                            ],
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _ran != null
                  ? 'Ran: $_ran'
                  : _open
                      ? '${_visible.length} commands · tap one to run it'
                      : 'Tap the bar to open the palette',
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(BuildContext context, String f) {
    final active = _filter == f;
    return PressScale(
      onTap: () => setState(() => _filter = f),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient:
              active ? context.springFlood : _flatGradient(context.springSurface),
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.22),
          ),
        ),
        child: Text(
          f,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: active ? Colors.white : context.springSubInk,
          ),
        ),
      ),
    );
  }

  Widget _commandRow(
    BuildContext context,
    (String, String, IconData) command,
    int i,
  ) {
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('${_filter}_${command.$2}'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + i * 70),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: 0.35 + 0.65 * v.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - v)),
          child: child,
        ),
      ),
      child: PressScale(
        onTap: () {
          setState(() {
            _ran = command.$2;
            _open = false;
          });
          widget.onCommand?.call(command.$2);
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: context.springSurface,
            border: Border.all(
              color: context.springPrimary.withValues(alpha: 0.16),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.springPrimary.withValues(alpha: 0.13),
                ),
                child: Icon(
                  command.$3,
                  size: 19,
                  color: context.springPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  command.$2,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: context.springInk,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: context.springAccent.withValues(alpha: 0.18),
                ),
                child: Text(
                  command.$1,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: context.springIsDark
                        ? context.springAccent
                        : const Color(0xFF8A5D00),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.arrow_forward_rounded,
                  size: 17, color: context.springMutedIcon),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row with two-way swipe actions: slide right to pin, slide left to
/// reveal Archive and Delete. It snaps open or shut, and Archive/Delete
/// collapse the row with an Undo in the caption.
///
/// ```dart
/// const SwipeActionRow(title: 'Saturday extra trip', subtitle: 'Route 4')
/// ```
class SwipeActionRow extends StatefulWidget {
  /// Creates a two-way swipe-action row.
  const SwipeActionRow({
    super.key,
    this.title = 'Saturday extra trip',
    this.subtitle = 'Dec 19 · 8:00 AM · Route 4',
    this.color,
    this.onAction,
  });

  /// Row headline.
  final String title;

  /// Row caption under the headline.
  final String subtitle;

  /// Recolours the row; null uses the active palette.
  final Color? color;

  /// Called with 'pin', 'unpin', 'archive' or 'delete'.
  final ValueChanged<String>? onAction;

  @override
  State<SwipeActionRow> createState() => _SwipeActionRowState();
}

class _SwipeActionRowState extends State<SwipeActionRow> {
  double _offset = 0;
  bool _dragging = false;
  bool _pinned = false;
  String? _gone; // 'archived' or 'deleted'

  void _snap() {
    setState(() {
      _dragging = false;
      _offset = _offset < -64 ? -148 : (_offset > 44 ? 84 : 0);
    });
  }

  void _act(String action) {
    HapticFeedback.mediumImpact();
    setState(() {
      _offset = 0;
      if (action == 'pin') _pinned = !_pinned;
      if (action == 'archive') _gone = 'archived';
      if (action == 'delete') _gone = 'deleted';
    });
    widget.onAction?.call(
      action == 'pin' ? (_pinned ? 'pin' : 'unpin') : action,
    );
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 440),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _gone != null
                  ? const SizedBox(width: double.infinity)
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: SizedBox(
                        height: 78,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Row(
                                children: [
                                  _actionZone(
                                    context,
                                    width: 84,
                                    icon: _pinned
                                        ? Icons.push_pin_rounded
                                        : Icons.push_pin_outlined,
                                    label: _pinned ? 'Unpin' : 'Pin',
                                    colour: context.springAccent,
                                    onTap: () => _act('pin'),
                                  ),
                                  const Spacer(),
                                  _actionZone(
                                    context,
                                    width: 74,
                                    icon: Icons.archive_rounded,
                                    label: 'Archive',
                                    colour: context.springPrimary,
                                    onTap: () => _act('archive'),
                                  ),
                                  _actionZone(
                                    context,
                                    width: 74,
                                    icon: Icons.delete_rounded,
                                    label: 'Delete',
                                    colour: SpringColors.danger,
                                    onTap: () => _act('delete'),
                                  ),
                                ],
                              ),
                            ),
                            AnimatedPositioned(
                              duration: _dragging
                                  ? Duration.zero
                                  : const Duration(milliseconds: 420),
                              curve: Curves.easeOutBack,
                              left: _offset,
                              right: -_offset,
                              top: 0,
                              bottom: 0,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onHorizontalDragStart: (_) =>
                                    setState(() => _dragging = true),
                                onHorizontalDragUpdate: (d) => setState(
                                  () => _offset = (_offset + d.delta.dx)
                                      .clamp(-148.0, 84.0),
                                ),
                                onHorizontalDragEnd: (_) => _snap(),
                                onHorizontalDragCancel: _snap,
                                onTap: () {
                                  if (_offset != 0) {
                                    setState(() => _offset = 0);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.springOpaqueCard,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: context.springPrimary
                                          .withValues(alpha: 0.20),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: context.springDeep.withValues(
                                            alpha: _offset == 0 ? 0.08 : 0.22),
                                        blurRadius: _offset == 0 ? 12 : 22,
                                        offset: Offset(
                                            _offset == 0
                                                ? 0
                                                : (_offset > 0 ? 6 : -6),
                                            6),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(15),
                                          gradient: context.springFlood,
                                        ),
                                        child: const Icon(
                                          Icons.directions_bus_rounded,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                      const SizedBox(width: 13),
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    widget.title,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 15.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: context.springInk,
                                                    ),
                                                  ),
                                                ),
                                                if (_pinned) ...[
                                                  const SizedBox(width: 6),
                                                  Icon(
                                                    Icons.push_pin_rounded,
                                                    size: 15,
                                                    color: context.springAccent,
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              widget.subtitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: context.springSubInk,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.swap_horiz_rounded,
                                        color: context.springMutedIcon,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 10),
            if (_gone != null)
              PressScale(
                onTap: () => setState(() => _gone = null),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: context.springFlood,
                  ),
                  child: Text(
                    'Row $_gone — tap to undo',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              )
            else
              _NavStatus(
                _pinned
                    ? 'Pinned · swipe right again to unpin'
                    : 'Swipe right to pin · left for archive/delete',
              ),
          ],
        ),
      ),
    );
  }

  Widget _actionZone(
    BuildContext context, {
    required double width,
    required IconData icon,
    required String label,
    required Color colour,
    required VoidCallback onTap,
  }) {
    // How far this zone is revealed (0..1), from the row offset.
    final reveal = (colour == context.springAccent
            ? (_offset / width)
            : (-_offset / (width * 2)))
        .clamp(0.0, 1.0);
    // Dark ink on the yellow accent; white on primary/danger.
    final ink =
        colour == context.springAccent ? const Color(0xFF3A2A00) : Colors.white;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color.lerp(colour, Colors.black, 0.14)!,
              colour,
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
        ),
        child: Transform.scale(
          scale: 0.78 + 0.22 * reveal,
          child: Opacity(
            opacity: 0.6 + 0.4 * reveal,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: ink, size: 22),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: ink,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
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

/// A journey timeline list: tap any stop and it expands in place with
/// detail while the progress line fills up to that stop.
///
/// ```dart
/// ExpandableTimelineList(onChanged: (i) => debugPrint('stop $i'))
/// ```
class ExpandableTimelineList extends StatefulWidget {
  /// Creates an expandable timeline list.
  const ExpandableTimelineList({super.key, this.color, this.onChanged});

  /// Recolours the timeline; null uses the active palette.
  final Color? color;

  /// Called with the expanded stop index.
  final ValueChanged<int>? onChanged;

  @override
  State<ExpandableTimelineList> createState() =>
      _ExpandableTimelineListState();
}

class _ExpandableTimelineListState extends State<ExpandableTimelineList> {
  static const _stops = <(String, String, String)>[
    ('Depot', '7:10 AM', 'Driver checks seats and route before leaving.'),
    ('Aarav — Maple Gate', '7:18 AM', 'Guardian notified; seat 4 reserved.'),
    ('Meera — Lake View', '7:26 AM', 'Covered pickup point if it rains.'),
    ('School gate', '7:40 AM', 'Handoff confirmed by guardian scan.'),
  ];

  int _open = 1;

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassBox(
              radius: 28,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < _stops.length; i++)
                    _stopRow(context, i),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              'Stop ${_open + 1} of ${_stops.length} · ${_stops[_open].$1}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _stopRow(BuildContext context, int i) {
    final stop = _stops[i];
    final reached = i <= _open;
    final open = i == _open;
    final last = i == _stops.length - 1;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  width: open ? 28 : 20,
                  height: open ? 28 : 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: reached
                        ? context.springFlood
                        : _flatGradient(
                            context.springMutedIcon.withValues(alpha: 0.25)),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.7),
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    open
                        ? Icons.directions_bus_rounded
                        : reached
                            ? Icons.check_rounded
                            : Icons.circle,
                    size: open ? 15 : 11,
                    color: Colors.white,
                  ),
                ),
                if (!last)
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 460),
                      width: 4,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: i < _open
                            ? LinearGradient(
                                colors: [
                                  context.springPrimary,
                                  context.springAccent,
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              )
                            : _flatGradient(context.springMutedIcon
                                .withValues(alpha: 0.22)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PressScale(
              onTap: () {
                setState(() => _open = i);
                widget.onChanged?.call(i);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 380),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: open
                      ? context.springPrimary.withValues(alpha: 0.13)
                      : context.springSurface,
                  border: Border.all(
                    color: context.springPrimary
                        .withValues(alpha: open ? 0.42 : 0.14),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            stop.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: context.springInk,
                            ),
                          ),
                        ),
                        Text(
                          stop.$2,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: context.springPrimary,
                          ),
                        ),
                      ],
                    ),
                    ClipRect(
                      child: AnimatedAlign(
                        alignment: Alignment.topLeft,
                        heightFactor: open ? 1 : 0,
                        duration: const Duration(milliseconds: 440),
                        curve: Curves.easeOutCubic,
                        child: AnimatedSlide(
                          offset: open ? Offset.zero : const Offset(0, -0.25),
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeOutCubic,
                          child: AnimatedOpacity(
                            opacity: open ? 1 : 0.35,
                            duration: const Duration(milliseconds: 300),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 7),
                              child: Text(
                                stop.$3,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                  color: context.springSubInk,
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
          ),
        ],
      ),
    );
  }
}

/// A sectioned list whose header sticks and morphs as you scroll: the
/// floating pill always names the section you are in, with its letter
/// badge swapping as sections pass underneath. Tap a row to select it.
///
/// ```dart
/// StickySectionList(onSelected: (name) => debugPrint(name))
/// ```
class StickySectionList extends StatefulWidget {
  /// Creates a sticky-section list.
  const StickySectionList({super.key, this.color, this.onSelected});

  /// Recolours the list; null uses the active palette.
  final Color? color;

  /// Called with the tapped row's name.
  final ValueChanged<String>? onSelected;

  @override
  State<StickySectionList> createState() => _StickySectionListState();
}

class _StickySectionListState extends State<StickySectionList> {
  static const _sections = <String, List<String>>{
    'Morning': ['Route 4 · 7:10 AM', 'Route 7 · 7:25 AM', 'Route 9 · 7:40 AM'],
    'Afternoon': ['Route 4 · 3:30 PM', 'Route 7 · 3:45 PM', 'Route 9 · 4:00 PM'],
    'Evening': ['Club run · 5:15 PM', 'Sports run · 6:00 PM', 'Late run · 6:40 PM'],
  };
  // Fixed geometry so the sticky header can track the section exactly.
  static const _headerH = 40.0;
  static const _rowH = 54.0;
  static const _sectionH = _headerH + _rowH * 3 + 10;

  final ScrollController _scroll = ScrollController();
  int _section = 0;
  String? _selected;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final index =
        (_scroll.offset / _sectionH).floor().clamp(0, _sections.length - 1);
    if (index != _section) {
      HapticFeedback.selectionClick();
      setState(() => _section = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final names = _sections.keys.toList();
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Container(
                height: 262,
                decoration: BoxDecoration(
                  color: context.springSurface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: context.springPrimary.withValues(alpha: 0.20),
                  ),
                ),
                child: Stack(
                  children: [
                    ListView(
                      controller: _scroll,
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 58, 14, 14),
                      children: [
                        for (final name in names) ...[
                          SizedBox(
                            height: _headerH,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                name.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.6,
                                  color: context.springMutedIcon,
                                ),
                              ),
                            ),
                          ),
                          for (final row in _sections[name]!)
                            _row(context, row),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      top: 10,
                      child: GlassBox(
                        radius: 999,
                        padding: const EdgeInsets.fromLTRB(8, 7, 16, 7),
                        child: Row(
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 340),
                              switchInCurve: Curves.easeOutBack,
                              transitionBuilder: (child, animation) =>
                                  ScaleTransition(
                                scale: animation,
                                child: FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                              ),
                              child: Container(
                                key: ValueKey<int>(_section),
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: context.springFlood,
                                ),
                                child: Text(
                                  names[_section][0],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: Align(
                                  key: ValueKey<String>(names[_section]),
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${names[_section]} runs',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: context.springInk,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            for (var i = 0; i < names.length; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutBack,
                                width: i == _section ? 20 : 7,
                                height: 7,
                                margin: const EdgeInsets.only(left: 5),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: i == _section
                                      ? context.springFlood
                                      : _flatGradient(context.springMutedIcon
                                          .withValues(alpha: 0.35)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _selected != null
                  ? 'Selected $_selected'
                  : 'Scroll — header sticks to ${names[_section]}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String row) {
    final active = _selected == row;
    return PressScale(
      onTap: () {
        setState(() => _selected = row);
        widget.onSelected?.call(row);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        height: _rowH - 8,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          gradient: active
              ? context.springFlood
              : _flatGradient(context.springOpaqueCard),
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.16),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.directions_bus_rounded,
              size: 20,
              color: active ? Colors.white : context.springPrimary,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                row,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : context.springInk,
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, animation) => ScaleTransition(
                scale:
                    Tween<double>(begin: 0.55, end: 1).animate(animation),
                child: child,
              ),
              child: Icon(
                active
                    ? Icons.check_circle_rounded
                    : Icons.chevron_right_rounded,
                key: ValueKey<bool>(active),
                size: 20,
                color: active ? Colors.white : context.springMutedIcon,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A multi-select list: tap rows to check them with a spring pop, use
/// Select all / Clear, and a batch action bar grows in only while
/// something is selected (no reserved empty space).
///
/// ```dart
/// MultiSelectList(onChanged: (picked) => debugPrint('$picked'))
/// ```
class MultiSelectList extends StatefulWidget {
  /// Creates a multi-select list.
  const MultiSelectList({super.key, this.color, this.onChanged});

  /// Recolours the list; null uses the active palette.
  final Color? color;

  /// Called with the selected row labels after every change.
  final ValueChanged<List<String>>? onChanged;

  @override
  State<MultiSelectList> createState() => _MultiSelectListState();
}

class _MultiSelectListState extends State<MultiSelectList> {
  static const _rows = <(String, String, IconData)>[
    ('Morning Route 4', '12 students · 7:10 AM', Icons.route_rounded),
    ('Morning Route 7', '9 students · 7:25 AM', Icons.route_rounded),
    ('Afternoon Route 4', '12 students · 3:30 PM', Icons.wb_sunny_rounded),
    ('Club run', '6 students · 5:15 PM', Icons.sports_soccer_rounded),
    ('Sports run', '8 students · 6:00 PM', Icons.emoji_events_rounded),
  ];

  final Set<int> _picked = {0};
  String? _batch;

  void _emit() => widget.onChanged?.call([
        for (final i in _picked.toList()..sort()) _rows[i].$1,
      ]);

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassBox(
              radius: 28,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_picked.length} of ${_rows.length} selected',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: context.springInk,
                          ),
                        ),
                      ),
                      PressScale(
                        onTap: () {
                          setState(() {
                            _batch = null;
                            if (_picked.length == _rows.length) {
                              _picked.clear();
                            } else {
                              _picked.addAll(
                                List.generate(_rows.length, (i) => i),
                              );
                            }
                          });
                          _emit();
                        },
                        child: Text(
                          _picked.length == _rows.length
                              ? 'Clear all'
                              : 'Select all',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: context.springPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < _rows.length; i++) _row(context, i),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 440),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _picked.isEmpty
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _batchButton(
                                    context,
                                    Icons.archive_rounded,
                                    'Archive ${_picked.length}',
                                    () => setState(() {
                                      _batch =
                                          'Archived ${_picked.length} run${_picked.length == 1 ? '' : 's'}';
                                      _picked.clear();
                                    }),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _batchButton(
                                    context,
                                    Icons.share_rounded,
                                    'Share ${_picked.length}',
                                    () => setState(() {
                                      _batch =
                                          'Share sheet ready for ${_picked.length} run${_picked.length == 1 ? '' : 's'}';
                                    }),
                                    primary: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _NavStatus(
              _batch ??
                  (_picked.isEmpty
                      ? 'Tap rows to select them'
                      : '${_picked.length} selected — batch bar is open'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _batchButton(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool primary = false,
  }) {
    return PressScale(
      onTap: () {
        onTap();
        _emit();
      },
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          // Share is the filled primary action; Archive is a flat
          // outlined secondary — the two no longer look identical.
          gradient: primary
              ? context.springFlood
              : _flatGradient(context.springSurface),
          border: Border.all(
            color: context.springPrimary.withValues(alpha: 0.35),
          ),
          boxShadow: primary
              ? [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.30),
                    blurRadius: 14,
                    offset: const Offset(0, 7),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: primary ? Colors.white : context.springPrimary,
                size: 19),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: primary ? Colors.white : context.springPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, int i) {
    final row = _rows[i];
    final active = _picked.contains(i);
    return PressScale(
      onTap: () {
        setState(() {
          _batch = null;
          if (active) {
            _picked.remove(i);
          } else {
            _picked.add(i);
          }
        });
        _emit();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: active
              ? context.springPrimary.withValues(alpha: 0.13)
              : context.springSurface,
          border: Border.all(
            color: context.springPrimary.withValues(alpha: active ? 0.45 : 0.14),
            width: active ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 340),
              curve: Curves.easeOutBack,
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(active ? 10 : 14),
                gradient: active
                    ? context.springFlood
                    : _flatGradient(context.springSurface),
                border: Border.all(
                  color: active
                      ? Colors.transparent
                      : context.springMutedIcon.withValues(alpha: 0.55),
                  width: 2,
                ),
              ),
              child: AnimatedScale(
                scale: active ? 1 : 0.55,
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: active ? 1 : 0.3,
                  duration: const Duration(milliseconds: 240),
                  child: Icon(
                    Icons.check_rounded,
                    color: active
                        ? Colors.white
                        : context.springMutedIcon,
                    size: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Icon(row.$3, size: 21, color: context.springPrimary),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: context.springInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    row.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.springSubInk,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
      _travel.duration = Duration(
        milliseconds: _style == NextGenNavStyle.hop ? 640 : 460,
      );
      _travel.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _travel.dispose();
    super.dispose();
  }

  void _select(int i) {
    if (i != widget.index) {
      HapticFeedback.selectionClick();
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
              _travel.forward(from: 0);
            }),
            onHorizontalDragCancel: () => setState(() {
              _dragPos = null;
              _dragging = false;
            }),
            child: SizedBox(
              height: _stageHeight,
              width: width,
              child: _buildStyle(context, width, slot),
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
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: dark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.white.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white
                        .withValues(alpha: dark ? 0.28 : 0.85),
                    width: 1.2,
                  ),
                ),
              ),
            ),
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
              filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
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
          child: CustomPaint(
            painter: _NextGenArcPainter(
              color: context.springPrimary,
              progress: widget.items.length == 1
                  ? 1
                  : _pos / (widget.items.length - 1),
              satellite: _motion,
            ),
          ),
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
            child: CustomPaint(
              painter: _NextGenScanlinePainter(
                line: context.springPrimary,
                grid: context.springAccent,
              ),
              child: ColoredBox(
                color: Color.lerp(context.springDeep, Colors.black, 0.78)!,
              ),
            ),
          ),
        ),
        Positioned(
          left: centre - slot * 0.42,
          top: 17,
          width: slot * 0.84,
          height: 50,
          child: CustomPaint(
            painter: _NextGenBracketPainter(
              color: Color.lerp(neon, magenta, _motion) ?? neon,
              glow: 0.45 + _motion * 0.55,
            ),
          ),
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
          child: CustomPaint(
            painter: _NextGenBlobPainter(
              pos: _pos,
              count: widget.items.length,
              motion: _motion,
              gradient: context.springFlood,
              track: context.springPrimary.withValues(alpha: 0.10),
            ),
          ),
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
        child: CustomPaint(painter: _NextGenWavePainter(_motion, context.springPrimary, context.springAccent))),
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
          // Clear glass body: blurred backdrop, faint palette tint.
          Positioned.fill(
            child: ClipOval(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.35, -0.45),
                      radius: 1.1,
                      colors: [
                        Colors.white.withValues(alpha: dark ? 0.30 : 0.55),
                        primary.withValues(alpha: dark ? 0.16 : 0.12),
                        deep.withValues(alpha: dark ? 0.14 : 0.08),
                      ],
                      stops: const [0, 0.55, 1],
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
          // Soft pooled highlight top-left, fading out — no chip.
          Positioned(
            left: size * 0.10,
            top: size * 0.05,
            width: size * 0.50,
            height: size * 0.36,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: dark ? 0.50 : 0.75),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
                shape: BoxShape.circle,
              ),
            ),
          ),
          // Palette light refracted along the lower inside edge.
          Positioned(
            left: size * 0.18,
            right: size * 0.18,
            bottom: size * 0.05,
            height: size * 0.22,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    primary.withValues(alpha: dark ? 0.38 : 0.30),
                    primary.withValues(alpha: 0),
                  ],
                ),
                shape: BoxShape.circle,
              ),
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
          child: ClipRRect(
            borderRadius: BorderRadius.circular(29),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // Liquid glass: bright at the top edge, clearer
                  // toward the bottom, thin bright rim all round.
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: dark
                        ? [
                            Colors.white.withValues(alpha: 0.20),
                            Colors.white.withValues(alpha: 0.06),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.78),
                            Colors.white.withValues(alpha: 0.42),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(29),
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: dark ? 0.42 : 0.95,
                    ),
                    width: 1.1,
                  ),
                ),
                child: Stack(
                  children: [
                    // Specular light caught along the top edge.
                    Positioned(
                      left: 29,
                      right: 29,
                      top: 1,
                      height: 1.2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(
                                alpha: dark ? 0.65 : 0.95,
                              ),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
              filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: barTop,
          height: barHeight,
          child: CustomPaint(
            painter: _LiquidNotchPainter(
              centreX: centre,
              half: notchHalf,
              depth: depth,
              // Liquid glass: bright top edge fading clearer below,
              // with a whisper of the palette in the glass.
              fillTop: Color.lerp(
                Colors.white.withValues(alpha: dark ? 0.22 : 0.80),
                context.springPrimary,
                0.10,
              )!,
              fillBottom: Color.lerp(
                Colors.white.withValues(alpha: dark ? 0.06 : 0.42),
                context.springPrimary,
                0.06,
              )!,
              rimTop: Colors.white.withValues(alpha: dark ? 0.62 : 0.98),
              rimBottom: Colors.white.withValues(alpha: dark ? 0.20 : 0.65),
            ),
          ),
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

/// Glassy tabs V5: frosted pill, gradient lens, icon+label.
class GlassyTabsV5 extends StatelessWidget {
  const GlassyTabsV5({super.key, required this.labels, required this.index, required this.onChanged, this.color});
  final List<String> labels; final int index; final ValueChanged<int> onChanged; final Color? color;
  @override Widget build(BuildContext context) => _GlassyTabs(labels:labels,index:index,onChanged:onChanged,color:color,variant:5);
}
/// Glassy tabs V7: clear glass, oval lens, dot indicator.
class GlassyTabsV7 extends StatelessWidget {
  const GlassyTabsV7({super.key, required this.labels, required this.index, required this.onChanged, this.color});
  final List<String> labels; final int index; final ValueChanged<int> onChanged; final Color? color;
  @override Widget build(BuildContext context) => _GlassyTabs(labels:labels,index:index,onChanged:onChanged,color:color,variant:7);
}
class _GlassyTabs extends StatelessWidget {
  const _GlassyTabs({required this.labels, required this.index, required this.onChanged, this.color, required this.variant});
  final List<String> labels; final int index; final ValueChanged<int> onChanged; final Color? color; final int variant;
  @override Widget build(BuildContext context) {
    final palette = color == null ? context.springPalette : SpringPalette.fromColor(color!);
    return LayoutBuilder(builder:(context,c){
      final slot=c.maxWidth/labels.length;
      return Container(height: variant==5?58:52, decoration: BoxDecoration(
        color: context.springSurface, borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha:.35))),
        child: Stack(children:[
          AnimatedPositioned(duration: const Duration(milliseconds:520), curve: Curves.easeOutCubic,
            left: slot*index+5, top:5, width: slot-10, height: (variant==5?58:52)-10,
            child: Container(decoration: BoxDecoration(gradient: variant==5?palette.flood:null,
              color: variant==7?Colors.white.withValues(alpha:context.springIsDark ? .16 : .75):null,
              borderRadius: BorderRadius.circular(999),
              border: variant==7?Border.all(color:Colors.white.withValues(alpha:.7)):null))),
          Row(children:[for(var i=0;i<labels.length;i++) Expanded(child: GestureDetector(
            behavior: HitTestBehavior.opaque, onTap:(){HapticFeedback.selectionClick();onChanged(i);},
            child: Center(child: Column(mainAxisSize:MainAxisSize.min,children:[
              Text(labels[i],style:TextStyle(fontWeight:FontWeight.w800,color:i==index?(variant==5?Colors.white:context.springInk):context.springMutedIcon)),
              if(variant==7) AnimatedContainer(duration:const Duration(milliseconds:360),width:i==index?18:5,height:5,
                decoration:BoxDecoration(gradient:palette.flood,borderRadius:BorderRadius.circular(99))),
            ]))))]),
        ]));
    });
  }
}
