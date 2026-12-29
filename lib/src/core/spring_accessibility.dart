import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Guarantees a minimum touch target size around [child]
/// without changing how the child itself is laid out.
///
/// Small visual controls (a 32 px icon button, a tiny chip) stay
/// visually small while their tappable area grows to at least
/// [minSize] in both dimensions, aligned by [alignment]. The
/// default 48 matches the platform accessibility guideline.
class SpringTouchTarget extends StatelessWidget {
  /// Creates a minimum-size touch target.
  const SpringTouchTarget({
    super.key,
    required this.child,
    this.minSize = 48,
    this.alignment = Alignment.center,
  }) : assert(minSize >= 0, 'minSize must not be negative');

  /// The visual control inside the target.
  final Widget child;

  /// Minimum width and height of the target, in logical pixels.
  final double minSize;

  /// Where [child] sits inside the grown target.
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minSize,
        minHeight: minSize,
      ),
      child: Align(
        alignment: alignment,
        widthFactor: 1,
        heightFactor: 1,
        child: child,
      ),
    );
  }
}

/// Marks [child] as purely decorative for assistive technology.
///
/// Use it for artwork, background shapes and icon glyphs that a
/// neighbouring label already describes, so screen readers do
/// not announce them as separate, meaningless elements.
class SpringDecorative extends StatelessWidget {
  /// Creates a decorative wrapper.
  const SpringDecorative({
    super.key,
    required this.child,
  });

  /// The decorative subtree.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(child: child);
  }
}

/// Makes a custom control reachable and operable without touch:
/// keyboard focus with a visible focus ring, button semantics
/// for screen readers, and key handling.
///
/// Enter and Space call [onActivate]; Arrow Up and Arrow Right
/// call [onIncrease], Arrow Down and Arrow Left call
/// [onDecrease] (holding an arrow repeats, for sliders and
/// steppers). Provide [label] so assistive technology can name
/// the control; when a label is given the child's own semantics
/// are excluded so the control is announced once, and without
/// one the child's semantics are merged into the button instead.
/// Pointer gestures stay with the child, so wrapping an existing
/// tappable widget does not double its gesture semantics.
class SpringFocusable extends StatefulWidget {
  /// Creates a focusable, keyboard-operable wrapper.
  const SpringFocusable({
    super.key,
    required this.child,
    this.label,
    this.enabled = true,
    this.onActivate,
    this.onIncrease,
    this.onDecrease,
    this.autofocus = false,
    this.focusNode,
  });

  /// The visual control.
  final Widget child;

  /// Name announced by assistive technology.
  final String? label;

  /// Disabled controls cannot take focus or activate, and are
  /// announced as disabled.
  final bool enabled;

  /// Called on Enter, Space, or a screen-reader activation.
  final VoidCallback? onActivate;

  /// Called on Arrow Up or Arrow Right.
  final VoidCallback? onIncrease;

  /// Called on Arrow Down or Arrow Left.
  final VoidCallback? onDecrease;

  /// Whether to request focus when first built.
  final bool autofocus;

  /// Optional externally owned focus node.
  final FocusNode? focusNode;

  @override
  State<SpringFocusable> createState() => _SpringFocusableState();
}

class _SpringFocusableState extends State<SpringFocusable> {
  late FocusNode _node;
  late bool _ownsNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _node = widget.focusNode ?? FocusNode();
    _ownsNode = widget.focusNode == null;
    _focused = _node.hasFocus;
    _node.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(SpringFocusable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      _node.removeListener(_onFocusChange);
      if (_ownsNode) _node.dispose();
      _node = widget.focusNode ?? FocusNode();
      _ownsNode = widget.focusNode == null;
      _focused = _node.hasFocus;
      _node.addListener(_onFocusChange);
    }
  }

  @override
  void dispose() {
    _node.removeListener(_onFocusChange);
    if (_ownsNode) _node.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted && _focused != _node.hasFocus) {
      setState(() => _focused = _node.hasFocus);
    }
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (!widget.enabled) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final isActivateKey = key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space;
    if (isActivateKey) {
      // Activation fires once per press, not on key repeat.
      if (event is KeyDownEvent && widget.onActivate != null) {
        widget.onActivate!();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    final isIncreaseKey = key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.pageUp;
    final isDecreaseKey = key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.pageDown;
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      if (isIncreaseKey && widget.onIncrease != null) {
        widget.onIncrease!();
        return KeyEventResult.handled;
      }
      if (isDecreaseKey && widget.onDecrease != null) {
        widget.onDecrease!();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final ringColor = Theme.of(context).colorScheme.primary;
    final showRing = _focused && widget.enabled;
    final visual = Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: showRing
                      ? ringColor
                      : ringColor.withValues(alpha: 0),
                  width: 2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
    final labelled = widget.label != null
        ? ExcludeSemantics(child: visual)
        : MergeSemantics(child: visual);
    return Semantics(
      button: true,
      enabled: widget.enabled,
      focusable: widget.enabled,
      focused: _focused,
      label: widget.label,
      onTap: widget.enabled && widget.onActivate != null
          ? widget.onActivate
          : null,
      onIncrease: widget.enabled ? widget.onIncrease : null,
      onDecrease: widget.enabled ? widget.onDecrease : null,
      child: Focus(
        focusNode: _node,
        autofocus: widget.autofocus,
        canRequestFocus: widget.enabled,
        onKeyEvent: _onKeyEvent,
        child: MouseRegion(
          cursor: widget.enabled && widget.onActivate != null
              ? SystemMouseCursors.click
              : MouseCursor.defer,
          child: labelled,
        ),
      ),
    );
  }
}

/// A ready-made accessible button around any visual [child]:
/// minimum touch target, tap handling, keyboard activation,
/// visible focus ring and button semantics in one widget.
///
/// The button is enabled exactly when [onPressed] is non-null.
/// Give it a [label] for assistive technology; the child's own
/// semantics are then excluded so it is announced once.
class SpringAccessibleButton extends StatelessWidget {
  /// Creates an accessible button.
  const SpringAccessibleButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.label,
    this.minSize = 48,
    this.autofocus = false,
    this.focusNode,
  });

  /// The visual button content.
  final Widget child;

  /// Called on tap, Enter, Space, or screen-reader activation.
  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Name announced by assistive technology.
  final String? label;

  /// Minimum touch target size, in logical pixels.
  final double minSize;

  /// Whether to request focus when first built.
  final bool autofocus;

  /// Optional externally owned focus node.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return SpringFocusable(
      label: label,
      enabled: onPressed != null,
      onActivate: onPressed,
      autofocus: autofocus,
      focusNode: focusNode,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onPressed,
        child: SpringTouchTarget(
          minSize: minSize,
          child: child,
        ),
      ),
    );
  }
}
