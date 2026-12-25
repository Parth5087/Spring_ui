import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/spring_colors.dart';

/// Shared glass decoration tokens built from [SpringColors].
class Glass {
  static const LinearGradient flood = LinearGradient(
    colors: [SpringColors.primaryColor, SpringColors.shadeColorTwo],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Frosted surface that adapts to [brightness]: bright white glass in
  /// light mode, smoked translucent glass with a light rim in dark mode,
  /// where the liquid-glass effect reads best.
  static BoxDecoration surface({
    double radius = 28,
    Brightness brightness = Brightness.light,
  }) {
    final dark = brightness == Brightness.dark;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: dark
            ? [
                Colors.white.withValues(alpha: 0.16),
                Colors.white.withValues(alpha: 0.07),
              ]
            : [
                Colors.white.withValues(alpha: 0.78),
                Colors.white.withValues(alpha: 0.55),
              ],
      ),
      border: Border.all(
        color: Colors.white.withValues(alpha: dark ? 0.28 : 0.9),
      ),
      boxShadow: [
        BoxShadow(
          color: dark
              ? Colors.black.withValues(alpha: 0.35)
              : SpringColors.shadeColorTwo.withValues(alpha: 0.14),
          blurRadius: 28,
          offset: const Offset(0, 12),
        ),
      ],
    );
  }
}

/// A frosted glass layer: content behind it is blurred, with a bright rim.
class GlassBox extends StatelessWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: Glass.surface(
            radius: radius,
            brightness: Theme.of(context).brightness,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// The press feel for every button: 0.965 scale, spring back, haptic tick.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.onTap, this.haptic = true});

  final Widget child;
  final VoidCallback? onTap;
  final bool haptic;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: (_down && !reduceMotion) ? 0.965 : 1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// A number that rolls like an odometer when its value changes.
class RollingNumber extends StatelessWidget {
  const RollingNumber({super.key, required this.value, required this.style});

  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.65),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack));
        return ClipRect(
          child: SlideTransition(
            position: slide,
            child: FadeTransition(opacity: animation, child: child),
          ),
        );
      },
      child: Text('$value', key: ValueKey<int>(value), style: style),
    );
  }
}

/// Internal helper: wraps a gradient in a [BoxDecoration].
extension SpringGradientBox on LinearGradient {
  BoxDecoration createShaderBox() => BoxDecoration(gradient: this);
}

/// Brightness-aware colours so Spring UI widgets look right in both
/// light and dark themes. Widgets read these from [BuildContext]
/// instead of hardcoding light-mode ink.
extension SpringThemeColors on BuildContext {
  /// True when the ambient theme is dark.
  bool get springIsDark => Theme.of(this).brightness == Brightness.dark;

  /// Primary text/icon colour for the current brightness.
  Color get springInk => springIsDark ? Colors.white : SpringColors.ink;

  /// Secondary text/icon colour for the current brightness.
  Color get springSubInk => springIsDark
      ? Colors.white.withValues(alpha: 0.72)
      : SpringColors.navy;

  /// Card/bar surface: white in light mode, smoked glass in dark mode.
  Color get springCard => springIsDark
      ? Colors.white.withValues(alpha: 0.10)
      : Colors.white;

  /// Soft card/row surface colour for the current brightness.
  Color get springSurface => springIsDark
      ? Colors.white.withValues(alpha: 0.08)
      : SpringColors.surface;

  /// Fully opaque card colour. Use where a translucent surface would
  /// let content behind show through, e.g. a swipe-to-delete row
  /// covering its red delete background.
  Color get springOpaqueCard =>
      springIsDark ? const Color(0xFF18263F) : Colors.white;

  /// Unselected icon colour, readable on glass in both themes.
  Color get springMutedIcon => springIsDark
      ? Colors.white.withValues(alpha: 0.68)
      : SpringColors.navy.withValues(alpha: 0.55);
}
