/// Spring UI inputs widgets.
///
/// This library is split into part files purely for maintainability;
/// the public API and private helpers are unchanged, and every part
/// shares this library's imports and private scope:
///
/// * `otp_and_calendar.dart` — OtpFusion and LiquidGlassCalendar.
/// * `classic_controls.dart` — ElasticToggle, SeatStepper,
///   PasswordStrengthField, LiquidRating and ToggleSquash.
/// * `scrubbers_and_limits.dart` — VelocityTiltSlider, DetentScrubber and
///   HeavyLimitCard.
/// * `text_fields_and_selectors.dart` — SpringTextField, selectors, seat map,
///   schedule, PIN pad, chat composer and AppTextField alias.
/// * `checkbox_quantity_toggle.dart` — SpringCheckbox, QuantityStepper,
///   SpringToggle and their painters.
/// * `premium_checkbox_painters.dart` — Shared premium-input helpers and
///   checkbox painters.
/// * `quantity_variants.dart` — Quantity stepper variant widgets and painters.
/// * `radio.dart` — SpringRadioStyle and SpringRadio.
/// * `slider.dart` — SpringSliderStyle, SpringSlider and slider/rating
///   painters.
/// * `rating.dart` — SpringRatingStyle, SpringRating and reel rating mechanics.
/// * `text_inputs.dart` — Search, tag, amount and phone fields plus
///   OtpVerification.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/glass.dart';
import '../core/spring_accessibility.dart';
import '../core/spring_haptics.dart';
import '../core/spring_motion.dart';
import '../effects/effects.dart';
import '../theme/spring_colors.dart';
import '../theme/spring_palettes.dart';

part 'otp_and_calendar.dart';
part 'classic_controls.dart';
part 'scrubbers_and_limits.dart';
part 'text_fields_and_selectors.dart';
part 'checkbox_quantity_toggle.dart';
part 'premium_checkbox_painters.dart';
part 'quantity_variants.dart';
part 'radio.dart';
part 'slider.dart';
part 'rating.dart';
part 'text_inputs.dart';

// ---------------------------------------------------------------------------
// Accessibility + quality helpers (private; public APIs unchanged).
//
// [_springA11y] gives a tappable surface a button role, label and
// selected / checked / toggled / disabled state with keyboard
// activation: [SpringFocusable] supplies the labelled button node,
// focus ring and Enter/Space/arrow handling, and the outer [Semantics]
// merges the state into that node. [touchTarget] enforces the 48px
// minimum through [SpringTouchTarget] without resizing the painted
// control. [_SpringAdjustable] is the slider-style variant for
// steppers, sliders and ratings: arrow keys adjust, and the semantics
// carry the value plus its increased/decreased neighbours.
// ---------------------------------------------------------------------------

/// True when the active motion quality asks for cheaper rendering
/// (fewer particles, softer blur) without changing visual identity.
bool _isLite(BuildContext context) =>
    context.springQuality == SpringMotionQuality.lite;

/// True when the user asked for reduced motion (system setting or
/// the ambient [SpringMotionTheme]).
bool _reduceMotion(BuildContext context) =>
    context.springMotion.shouldReduceMotion(context);

/// Scales a designed duration through the active motion theme, so
/// reduced-motion and duration-scale preferences reach the widget.
Duration _motionDuration(BuildContext context, Duration base) =>
    context.springMotion.durationFor(base);

Widget _springA11y({
  required String label,
  required Widget child,
  VoidCallback? onActivate,
  VoidCallback? onIncrease,
  VoidCallback? onDecrease,
  bool? selected,
  bool? checked,
  bool? toggled,
  bool? expanded,
  bool inMutuallyExclusiveGroup = false,
  bool enabled = true,
  String? value,
  String? hint,
  bool touchTarget = false,
}) {
  return Semantics(
    selected: selected,
    checked: checked,
    toggled: toggled,
    expanded: expanded,
    inMutuallyExclusiveGroup: inMutuallyExclusiveGroup,
    value: value,
    hint: hint,
    child: SpringFocusable(
      label: label,
      enabled: enabled,
      onActivate: enabled ? onActivate : null,
      onIncrease: enabled ? onIncrease : null,
      onDecrease: enabled ? onDecrease : null,
      child: touchTarget ? SpringTouchTarget(child: child) : child,
    ),
  );
}

/// Adjustable (slider-style) semantics for drag/step controls, so
/// screen-reader and keyboard users can change the value without
/// dragging. A null increase/decrease callback announces that end
/// of the range as reached.
class _SpringAdjustable extends StatelessWidget {
  const _SpringAdjustable({
    required this.label,
    required this.value,
    required this.increasedValue,
    required this.decreasedValue,
    required this.onIncrease,
    required this.onDecrease,
    required this.child,
    this.enabled = true,
    this.hint,
    this.touchTarget = false,
  });

  final String label;
  final String value;
  final String increasedValue;
  final String decreasedValue;
  final VoidCallback? onIncrease;
  final VoidCallback? onDecrease;
  final Widget child;
  final bool enabled;
  final String? hint;
  final bool touchTarget;

  @override
  Widget build(BuildContext context) {
    final active = enabled && (onIncrease != null || onDecrease != null);
    return Semantics(
      slider: true,
      value: value,
      increasedValue: increasedValue,
      decreasedValue: decreasedValue,
      hint: hint,
      child: SpringFocusable(
        label: label,
        enabled: active,
        onActivate: active ? onIncrease : null,
        onIncrease: active ? onIncrease : null,
        onDecrease: active ? onDecrease : null,
        child: touchTarget ? SpringTouchTarget(child: child) : child,
      ),
    );
  }
}
