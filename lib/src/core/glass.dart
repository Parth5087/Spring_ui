import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/spring_colors.dart';
import '../theme/spring_palettes.dart';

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
    Color? tint,
  }) {
    final dark = brightness == Brightness.dark;
    final base = tint ?? SpringColors.primaryColor;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? [
                Colors.white.withValues(alpha: 0.08),
                base.withValues(alpha: 0.10),
                Colors.white.withValues(alpha: 0.05),
              ]
            : [
                Colors.white.withValues(alpha: 0.72),
                base.withValues(alpha: 0.10),
                Colors.white.withValues(alpha: 0.48),
              ],
      ),
      border: Border.all(
        color: Colors.white.withValues(alpha: dark ? 0.45 : 0.95),
      ),
      boxShadow: [
        BoxShadow(
          color: dark
              ? Colors.black.withValues(alpha: 0.28)
              : base.withValues(alpha: 0.14),
          blurRadius: 28,
          offset: const Offset(0, 12),
        ),
      ],
    );
  }
}

/// The package glass: real glass with a minor transparency, used
/// everywhere glass appears (the B showcase style).
///
/// BackdropFilter blur 24 behind a diagonal palette tint (primary
/// top-left, accent bottom-right) so the glass reads even on a clean
/// background with no coloured blobs behind it, a white gradient
/// shine border bright at the top and soft at the bottom, a radial
/// inner glow from the top-left, a bright top highlight line, and a
/// soft outer shadow for depth. Still glass: no moving shine band,
/// and every layer sits behind [child] so content stays sharp.
class GlassBox extends StatelessWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding,
    this.borderColor,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;

  /// Optional focus/state rim colour. Null keeps the exact white
  /// gradient shine border (0.45 to 0.10 in dark theme).
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final dark = context.springIsDark;
    final primary = context.springPrimary;
    final accent = context.springAccent;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: dark
                ? Colors.black.withValues(alpha: 0.35)
                : primary.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 24,
          sigmaY: 24,
          tileMode: TileMode.mirror,
        ),
        child: CustomPaint(
          foregroundPainter: _ShineBorderPainter(
            radius: radius,
            dark: dark,
            borderColor: borderColor,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        primary.withValues(alpha: dark ? 0.28 : 0.22),
                        Colors.white.withValues(alpha: dark ? 0.10 : 0.38),
                        accent.withValues(alpha: dark ? 0.22 : 0.18),
                      ],
                      stops: const [0, 0.55, 1],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.7, -0.9),
                      radius: 1.1,
                      colors: [
                        Colors.white.withValues(
                          alpha: dark ? 0.28 : 0.55,
                        ),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 1,
                left: radius * 0.6,
                right: radius * 0.6,
                child: Container(
                  height: 1.5,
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
                  ),
                ),
              ),
              Padding(
                padding: padding ?? EdgeInsets.zero,
                child: child,
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// Gradient shine border: bright at the top-left, fading to the
/// bottom-right. Dark theme uses the recipe's white 0.45 to 0.10;
/// light theme runs brighter so the rim still reads on pale stages.
class _ShineBorderPainter extends CustomPainter {
  const _ShineBorderPainter({
    required this.radius,
    required this.dark,
    this.borderColor,
  });

  final double radius;
  final bool dark;
  final Color? borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: borderColor == null
            ? [
                Colors.white.withValues(alpha: dark ? 0.45 : 0.95),
                Colors.white.withValues(alpha: dark ? 0.10 : 0.35),
              ]
            : [
                borderColor!,
                borderColor!.withValues(alpha: 0.35),
              ],
      ).createShader(rect);
    final innerRadius = radius > 0.75 ? radius - 0.75 : radius;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(0.75),
        Radius.circular(innerRadius),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ShineBorderPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.dark != dark ||
      oldDelegate.borderColor != borderColor;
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
