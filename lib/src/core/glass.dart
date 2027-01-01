import 'dart:async';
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
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      // Clear glass with optical depth: a low-opacity neutral
      // gradient (bright top, clearer bottom) so the backdrop
      // shows through, never a palette tint wash. An explicit
      // [tint] is ignored for colour; the surface stays neutral.
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? [
                Colors.white.withValues(alpha: 0.055),
                Colors.white.withValues(alpha: 0.018),
              ]
            : [
                Colors.white.withValues(alpha: 0.26),
                Colors.white.withValues(alpha: 0.10),
              ],
      ),
      border: Border.all(
        color: dark
            ? Colors.white.withValues(alpha: 0.42)
            : Colors.white.withValues(alpha: 0.95),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: dark ? 0.26 : 0.08),
          blurRadius: 28,
          offset: const Offset(0, 12),
        ),
      ],
    );
  }
}

/// The package glass: clear real glass, used everywhere glass
/// appears.
///
/// A real BackdropFilter blur behind a low-opacity neutral fill —
/// clear white in light theme, smoked in dark theme — with the
/// optical layers that make glass read as glass: a directional
/// rim (bright top-left, dark contour bottom-right), an inner
/// top highlight band, an inner bottom shadow, a feathered
/// top-left light falloff and a soft neutral shadow. No palette tint
/// wash, no coloured glow and no blobs, and every layer sits
/// behind [child] so content stays sharp.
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

  /// Optional focus/state rim colour. Null keeps the clear white
  /// rim (brighter at the top, softer at the bottom).
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final dark = context.springIsDark;
    // A pill radius (999) is clamped to half the shorter side,
    // so the rim, clip and depth layers all trace the same true
    // pill edge instead of an overscaled corner.
    return LayoutBuilder(
      builder: (context, constraints) {
        var effectiveRadius = radius;
        if (constraints.maxHeight.isFinite) {
          effectiveRadius =
              effectiveRadius.clamp(0, constraints.maxHeight / 2).toDouble();
        }
        if (constraints.maxWidth.isFinite) {
          effectiveRadius =
              effectiveRadius.clamp(0, constraints.maxWidth / 2).toDouble();
        }
        return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(effectiveRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.28 : 0.09),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
      borderRadius: BorderRadius.circular(effectiveRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 18,
          sigmaY: 18,
          tileMode: TileMode.mirror,
        ),
        child: CustomPaint(
          foregroundPainter: _ShineBorderPainter(
            radius: effectiveRadius,
            dark: dark,
            borderColor: borderColor,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _GlassDepthPainter(radius: effectiveRadius, dark: dark),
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
      },
    );
  }
}


/// Optical depth inside the glass, painted behind the content:
/// low-opacity neutral fill (so the backdrop blur actually shows),
/// a feathered top-left light falloff, an inner top highlight and an
/// inner bottom shadow. All neutral — no palette tint.
class _GlassDepthPainter extends CustomPainter {
  const _GlassDepthPainter({required this.radius, required this.dark});

  final double radius;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.save();
    canvas.clipRRect(rrect);

    // Low-opacity fill: bright at the top, clearer at the bottom.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [
                  Colors.white.withValues(alpha: 0.055),
                  Colors.white.withValues(alpha: 0.018),
                ]
              : [
                  Colors.white.withValues(alpha: 0.26),
                  Colors.white.withValues(alpha: 0.10),
                ],
        ).createShader(rect),
    );

    // Soft light falloff from the top-left corner: a feathered
    // multi-stop gradient with no band edge, so no sharp diagonal
    // line ever crosses the pane.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: dark ? 0.045 : 0.14),
            Colors.white.withValues(alpha: dark ? 0.015 : 0.05),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );

    // Inner top highlight band.
    final topBand = Rect.fromLTWH(0, 0, size.width, size.height * 0.30);
    canvas.drawRect(
      topBand,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: dark ? 0.07 : 0.26),
            Colors.white.withValues(alpha: dark ? 0.02 : 0.08),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(topBand),
    );

    // Inner bottom shadow, giving the pane thickness.
    final bottomBand = Rect.fromLTWH(
      0,
      size.height * 0.72,
      size.width,
      size.height * 0.28,
    );
    canvas.drawRect(
      bottomBand,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: dark ? 0.16 : 0.05),
          ],
        ).createShader(bottomBand),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlassDepthPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.dark != dark;
}

/// Clear rim: bright white at the top-left, dark contour at the
/// bottom-right. In light
/// theme the lower rim turns faint neutral grey so the edge still
/// reads on a near-white background without any colour tint.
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
            ? dark
                ? [
                    Colors.white.withValues(alpha: 0.55),
                    Colors.white.withValues(alpha: 0.30),
                    Colors.white.withValues(alpha: 0.22),
                  ]
                : [
                    Colors.white.withValues(alpha: 1),
                    Colors.white.withValues(alpha: 0.65),
                    Colors.black.withValues(alpha: 0.14),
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
    // Inner refraction line: a second, fainter bright edge just
    // inside the rim, strongest at the top-left.
    if (borderColor == null) {
      final inner = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: dark ? 0.20 : 0.55),
            Colors.white.withValues(alpha: dark ? 0.06 : 0.18),
          ],
        ).createShader(rect);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.deflate(2),
          Radius.circular(radius > 2 ? radius - 2 : radius),
        ),
        inner,
      );
    }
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

/// Sequential switcher for changing labels: the outgoing child fades
/// fully out before the incoming one fades/slides in, so old and new
/// text are never readable on top of each other mid-transition (the
/// default [AnimatedSwitcher] stack shows both at full opacity).
/// Layout size follows only the current child, so a surrounding
/// [AnimatedSize] morphs smoothly instead of jumping to the wider of
/// the two labels.
class SpringSequentialSwitcher extends StatelessWidget {
  const SpringSequentialSwitcher({
    super.key,
    required this.switchKey,
    required this.child,
    this.axis = Axis.vertical,
    this.direction = 1,
    this.alignment = Alignment.center,
  });

  /// Identity of [child]; changing it runs the transition.
  final Object switchKey;

  /// The current child.
  final Widget child;

  /// Slide axis for the incoming child.
  final Axis axis;

  /// Slide direction sign along [axis].
  final double direction;

  /// Where outgoing/incoming children sit inside the current size.
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ClipRect(
      child: AnimatedSwitcher(
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 340),
        switchInCurve: Curves.linear,
        switchOutCurve: Curves.linear,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: alignment,
          clipBehavior: Clip.none,
          children: [
            for (final previous in previousChildren)
              Positioned.fill(
                child: Align(alignment: alignment, child: previous),
              ),
            if (currentChild != null) currentChild,
          ],
        ),
        transitionBuilder: (child, animation) {
          // Incoming: invisible until 45%, then fades/slides in.
          // Outgoing runs in reverse: fades to zero by 45% while still
          // in place, then slides away already invisible. The two are
          // therefore never both readable at once.
          final fade = CurvedAnimation(
            parent: animation,
            curve: const Interval(0.45, 1, curve: Curves.easeOut),
          );
          final slide = Tween<Offset>(
            begin: axis == Axis.vertical
                ? Offset(0, 0.9 * direction)
                : Offset(0.9 * direction, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: const Interval(0.35, 1, curve: Curves.easeOutCubic),
          ));
          return FadeTransition(
            opacity: fade,
            child: SlideTransition(position: slide, child: child),
          );
        },
        child: KeyedSubtree(key: ValueKey(switchKey), child: child),
      ),
    );
  }
}

/// A label that rolls per token: only the word/number that changed
/// slides up or down, unchanged text stays perfectly still — e.g.
/// "10:30 AM" -> "10:45 AM" rolls only "45".
class SpringRollingText extends StatefulWidget {
  const SpringRollingText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.center,
    this.axis = Axis.vertical,
    this.direction = 1,
  });

  /// The current label.
  final String text;

  /// Label style.
  final TextStyle? style;

  /// Label alignment.
  final TextAlign textAlign;

  /// Slide axis for changed tokens.
  final Axis axis;

  /// Fallback slide direction when no numeric direction is known.
  final double direction;

  @override
  State<SpringRollingText> createState() => _SpringRollingTextState();
}

class _SpringRollingTextState extends State<SpringRollingText> {
  String _old = '';
  double _rollDir = 1;

  @override
  void initState() {
    super.initState();
    _old = widget.text;
  }

  @override
  void didUpdateWidget(SpringRollingText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _old = old.text;
      // Direction from the first changed number as a whole, so
      // 2024 -> 2025 rolls only the 4 into the 5, and 2029 -> 2030
      // still rolls upward even though 9 -> 0.
      _rollDir = widget.direction;
      final before = RegExp(r'\d+(?:\.\d+)?')
          .allMatches(old.text).map((m) => double.parse(m.group(0)!)).toList();
      final after = RegExp(r'\d+(?:\.\d+)?')
          .allMatches(widget.text).map((m) => double.parse(m.group(0)!)).toList();
      for (var i = 0; i < before.length && i < after.length; i++) {
        if (before[i] != after[i]) {
          _rollDir = after[i] > before[i] ? 1 : -1;
          break;
        }
      }
    }
  }

  // Split keeping separators: words roll whole, but every digit is
  // its own token, so 2024 -> 2025 rolls only the last digit and
  // 10:30 -> 10:45 rolls only the 3 and the 5.
  static List<String> _tokens(String text) => RegExp(r'[A-Za-z]+|\d|\s+|.')
      .allMatches(text)
      .map((m) => m.group(0)!)
      .toList();

  double _dirFor(String? before, String after) {
    // Digits follow the whole-number direction; words use the
    // caller's direction.
    if (RegExp(r'^\d$').hasMatch(after)) return _rollDir;
    return widget.direction;
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final tokens = _tokens(widget.text);
    final oldTokens = _tokens(_old);
    final alignment = switch (widget.textAlign) {
      TextAlign.left || TextAlign.start => Alignment.centerLeft,
      TextAlign.right || TextAlign.end => Alignment.centerRight,
      _ => Alignment.center,
    };
    return AnimatedSize(
      duration: reduce ? Duration.zero : const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      alignment: alignment,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < tokens.length; i++)
            if (tokens[i].trim().isEmpty)
              Text(tokens[i], style: widget.style, maxLines: 1)
            else
              ClipRect(
                child: AnimatedSwitcher(
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 380),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.hardEdge,
                    children: [
                      for (final prev in previous)
                        Positioned.fill(
                          child: Align(
                              alignment: Alignment.center, child: prev),
                        ),
                      if (current != null) current,
                    ],
                  ),
                  transitionBuilder: (child, animation) {
                    final isNew =
                        (child.key as ValueKey<String>).value ==
                            't$i-${tokens[i]}';
                    final dir = _dirFor(
                        i < oldTokens.length ? oldTokens[i] : null,
                        tokens[i]);
                    final begin = widget.axis == Axis.vertical
                        ? Offset(0, (isNew ? 0.95 : -0.95) * dir)
                        : Offset((isNew ? 0.95 : -0.95) * dir, 0);
                    // Sequential within the roll: the outgoing
                    // token is gone before the incoming one is
                    // readable, so digits never overlap as a
                    // double-exposed glyph mid-transition.
                    final opacity = CurvedAnimation(
                      parent: animation,
                      curve: isNew
                          ? const Interval(0.45, 1, curve: Curves.easeOut)
                          : const Interval(0.45, 1, curve: Curves.easeIn),
                    );
                    return SlideTransition(
                      position: Tween<Offset>(begin: begin, end: Offset.zero)
                          .animate(animation),
                      child: FadeTransition(opacity: opacity, child: child),
                    );
                  },
                  child: Text(
                    tokens[i],
                    key: ValueKey('t$i-${tokens[i]}'),
                    style: widget.style,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
        ],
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
  Widget build(BuildContext context) =>
      SpringRollingText('$value', style: style);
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

  /// Card/bar surface: clear glass fill in both themes — translucent
  /// neutral white so the backdrop shows through, never an opaque
  /// white panel in light mode and never palette tinted. Pair with a
  /// bright rim (see [Glass.surface]) for the full glass read; large
  /// cards that need real blur use [GlassBox] instead.
  Color get springCard => springIsDark
      ? Colors.white.withValues(alpha: 0.055)
      : Colors.white.withValues(alpha: 0.42);

  /// Soft card/row surface colour for the current brightness: the
  /// same clear glass family, one step quieter than [springCard].
  Color get springSurface => springIsDark
      ? Colors.white.withValues(alpha: 0.04)
      : Colors.white.withValues(alpha: 0.30);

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
