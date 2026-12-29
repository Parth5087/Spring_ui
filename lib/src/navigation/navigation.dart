/// Spring UI navigation widgets.
///
/// This library is split into part files purely for maintainability;
/// the public API and private helpers are unchanged, and every part
/// shares this library's imports and private scope:
///
/// * `liquid_glass_nav.dart` — LiquidTabs, NavItem and LiquidGlassNavBar.
/// * `navigation_actions.dart` — Pagination, swipe rows, expanding
///   search/actions and reorder list.
/// * `tabs_and_menus.dart` — TapPillGlide, OriginMenu, AccordionReveal and
///   DirectionalTabs.
/// * `dock_and_menus.dart` — MagneticDock, launch pin, FAB/radial menus and
///   ElasticDrawer.
/// * `nav_bars.dart` — Floating pill, dot, centre-FAB, label, top-segment and
///   side-rail bars.
/// * `trending_nav_bars.dart` — Scroll-shrink, gooey-centre, sagging, wavy,
///   pogo, magnetic and ink-wipe bars.
/// * `premium_nav_bars.dart` — Dynamic Island, orbit, elastic-rope, liquid-
///   split and particle-trail bars.
/// * `tab_variants.dart` — The shared tab-drag mixin and the tab variant
///   widgets.
/// * `dock_toolbar_lists.dart` — Coverflow dock, toolbars, command palette and
///   list/row widgets.
/// * `next_gen_nav.dart` — NextGenNavStyle, NextGenNavBar and its
///   painters/clippers.
/// * `glassy_tabs.dart` — GlassyTabsV5 and GlassyTabsV7.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../core/glass.dart';
import '../core/liquid_glass.dart';
import '../core/spring_accessibility.dart';
import '../core/spring_haptics.dart';
import '../core/spring_motion.dart';
import '../theme/spring_colors.dart';
import '../theme/spring_palettes.dart';

part 'liquid_glass_nav.dart';
part 'navigation_actions.dart';
part 'tabs_and_menus.dart';
part 'dock_and_menus.dart';
part 'nav_bars.dart';
part 'trending_nav_bars.dart';
part 'premium_nav_bars.dart';
part 'tab_variants.dart';
part 'dock_toolbar_lists.dart';
part 'next_gen_nav.dart';
part 'glassy_tabs.dart';

// ---------------------------------------------------------------------------
// System wiring shared by every part below: motion-theme durations,
// accessible item semantics/focus/keyboard, and slot overlays for the
// whole-bar gesture widgets. None of this changes the designed visuals;
// the only new paint is the keyboard focus ring from [SpringFocusable],
// shown solely while an item holds keyboard focus.
// ---------------------------------------------------------------------------

/// A designed [base] duration run through the ambient motion theme:
/// scaled by `durationScale`, and zero when motion should be reduced
/// (theme or platform setting), so tween-based travel settles at once.
Duration _navDuration(BuildContext context, Duration base) {
  final motion = context.springMotion;
  if (motion.shouldReduceMotion(context)) return Duration.zero;
  return motion.durationFor(base);
}

/// Accessible name for a [NavItem], including its badge count so the
/// badge is announced with the destination instead of as a stray number.
String _navItemLabel(NavItem item) {
  if (item.badge <= 0) return item.label;
  return '${item.label}, ${item.badge} badge';
}

/// One accessible control in a navigation bar, tab strip, dock, toolbar
/// or list: button semantics with a label and selected/checked/disabled
/// state, keyboard focus with a visible ring, Enter/Space activation,
/// and arrow-key movement to the neighbouring control.
///
/// Arrow keys call [onNext]/[onPrevious] and move keyboard focus to the
/// adjacent control, so repeated presses keep travelling instead of
/// re-selecting the same neighbour. Set [vertical] for rails and lists,
/// where Arrow Down means next and Arrow Up means previous (the core
/// focusable maps Up/Right to increase and Down/Left to decrease, so
/// the callbacks are swapped to match the visual direction).
///
/// [hidden] removes a collapsed control (closed menu, hidden toolbar,
/// covered swipe action) from semantics and focus traversal entirely,
/// rather than announcing it as a disabled button. [minTarget] grows
/// the hit area to 48 logical pixels around a smaller visual, with an
/// opaque tap layer so the grown ring is actually tappable; it is only
/// used where the surrounding layout can absorb the growth without
/// moving the designed geometry.
class _NavItemAccess extends StatefulWidget {
  const _NavItemAccess({
    required this.label,
    required this.child,
    this.selected,
    this.checked,
    this.enabled = true,
    this.hidden = false,
    this.minTarget = false,
    this.vertical = false,
    this.onActivate,
    this.onNext,
    this.onPrevious,
    this.canNext = true,
    this.canPrevious = true,
  });

  /// Name announced by assistive technology.
  final String label;

  /// The visual control; its own semantics are excluded so the
  /// control is announced once, under [label].
  final Widget child;

  /// Selected state for destinations/tabs, or null when not applicable.
  final bool? selected;

  /// Checked state for multi-select rows, or null when not applicable.
  final bool? checked;

  /// Disabled controls cannot take focus or activate and are
  /// announced as disabled.
  final bool enabled;

  /// Collapsed controls are excluded from semantics and focus.
  final bool hidden;

  /// Grow the hit area to at least 48 logical pixels.
  final bool minTarget;

  /// Arrow Down/Up move next/previous instead of Right/Left.
  final bool vertical;

  /// Called on Enter, Space, screen-reader activation, and (when
  /// [minTarget] grows the hit area) taps on the grown ring.
  final VoidCallback? onActivate;

  /// Called on the next-direction arrow key.
  final VoidCallback? onNext;

  /// Called on the previous-direction arrow key.
  final VoidCallback? onPrevious;

  /// Whether a next control exists for focus to move to.
  final bool canNext;

  /// Whether a previous control exists for focus to move to.
  final bool canPrevious;

  @override
  State<_NavItemAccess> createState() => _NavItemAccessState();
}

class _NavItemAccessState extends State<_NavItemAccess> {
  final FocusNode _node = FocusNode();

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  void _move(bool next) {
    final callback = next ? widget.onNext : widget.onPrevious;
    if (callback == null) return;
    callback();
    // Focus travels with the selection; at the first/last control it
    // stays put instead of escaping into an unrelated widget.
    if (next ? widget.canNext : widget.canPrevious) {
      final scope = FocusScope.of(context);
      if (next) {
        scope.nextFocus();
      } else {
        scope.previousFocus();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content = widget.child;
    if (widget.minTarget) {
      content = GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.enabled && !widget.hidden
            ? widget.onActivate
            : null,
        child: SpringTouchTarget(child: content),
      );
    }
    final accessible = Semantics(
      selected: widget.selected,
      checked: widget.checked,
      child: SpringFocusable(
        label: widget.label,
        enabled: widget.enabled && !widget.hidden,
        focusNode: _node,
        onActivate: widget.onActivate,
        // Only offer increase/decrease when arrows actually move.
        onIncrease: (widget.vertical
                ? widget.onPrevious
                : widget.onNext) ==
            null
            ? null
            : () => _move(!widget.vertical),
        onDecrease: (widget.vertical
                ? widget.onNext
                : widget.onPrevious) ==
            null
            ? null
            : () => _move(widget.vertical),
        child: content,
      ),
    );
    if (!widget.hidden) return accessible;
    return ExcludeSemantics(
      child: ExcludeFocus(child: accessible),
    );
  }
}

/// Accessible slot row overlaid on a whole-bar gesture widget (tap or
/// drag anywhere selects): one focusable, labelled, selected-aware
/// slot per destination, laid out exactly over the visual slots. The
/// overlay carries no gesture recognizers, so the bar's own tap/drag
/// handling is untouched; pair it with [SpringDecorative] around the
/// visual row so labels are not announced twice.
Widget _navSlotRow({
  required List<String> labels,
  required int index,
  required ValueChanged<int> onSelect,
}) {
  return Row(
    children: [
      for (var i = 0; i < labels.length; i++)
        Expanded(
          child: _NavItemAccess(
            label: labels[i],
            selected: i == index,
            onActivate: () => onSelect(i),
            onNext: () => onSelect(
              (i + 1).clamp(0, labels.length - 1),
            ),
            onPrevious: () => onSelect(
              (i - 1).clamp(0, labels.length - 1),
            ),
            canNext: i < labels.length - 1,
            canPrevious: i > 0,
            child: const SizedBox.expand(),
          ),
        ),
    ],
  );
}

/// [_navSlotRow] for [NavItem] destinations, badge counts included in
/// the accessible names.
Widget _navItemSlotRow({
  required List<NavItem> items,
  required int index,
  required ValueChanged<int> onSelect,
}) {
  return _navSlotRow(
    labels: [for (final item in items) _navItemLabel(item)],
    index: index,
    onSelect: onSelect,
  );
}

