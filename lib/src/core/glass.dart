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
                Colors.white.withValues(alpha: 0.14),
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
        color: Colors.white.withValues(alpha: dark ? 0.32 : 0.85),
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

/// The package glass: the shine recipe used everywhere glass appears.
///
/// ClipRRect at [radius], BackdropFilter blur 24, a white gradient
/// shine border (0.45 fading to 0.10 in dark theme, brighter in
/// light), a soft radial inner glow from the top-left, a faint tint
/// from the selected palette (so `color:` overrides recolour it),
/// and a light band that sweeps across every four seconds. The
/// sweep and glow sit behind [child], so content stays sharp.
class GlassBox extends StatefulWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding,
    this.sweep = true,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;

  /// Whether the shine band sweeps across. Turn off for tiny or
  /// densely repeated glass where motion would distract.
  final bool sweep;

  @override
  State<GlassBox> createState() => _GlassBoxState();
}

class _GlassBoxState extends State<GlassBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.sweep || MediaQuery.disableAnimationsOf(context)) {
      _shine.stop();
    } else if (!_shine.isAnimating) {
      _shine.repeat();
    }
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.springIsDark;
    final primary = context.springPrimary;
    final radius = widget.radius;
    return ClipRRect(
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
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.6, -0.8),
                      radius: 1.2,
                      colors: [
                        Color.lerp(
                          Colors.white,
                          primary,
                          dark ? 0.25 : 0.12,
                        )!.withValues(alpha: dark ? 0.25 : 0.45),
                        primary.withValues(alpha: dark ? 0.08 : 0.06),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                    color: Colors.white.withValues(
                      alpha: dark ? 0.08 : 0.42,
                    ),
                  ),
                ),
              ),
              if (widget.sweep)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _shine,
                      builder: (context, _) {
                        final p = (_shine.value / 0.4).clamp(0.0, 1.0);
                        return DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment(-3 + 5 * p, -1),
                              end: Alignment(-1 + 5 * p, 1),
                              colors: [
                                Colors.white.withValues(alpha: 0),
                                Colors.white.withValues(
                                  alpha: dark ? 0.20 : 0.35,
                                ),
                                Colors.white.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              Padding(
                padding: widget.padding ?? EdgeInsets.zero,
                child: widget.child,
              ),
            ],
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
  const _ShineBorderPainter({required this.radius, required this.dark});

  final double radius;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: dark ? 0.45 : 0.95),
          Colors.white.withValues(alpha: dark ? 0.10 : 0.35),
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
      oldDelegate.radius != radius || oldDelegate.dark != dark;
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
