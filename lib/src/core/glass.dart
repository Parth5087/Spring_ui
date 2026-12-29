import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/spring_colors.dart';
import '../theme/spring_palettes.dart';
import 'spring_haptics.dart';
import 'spring_motion.dart';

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

/// Rendering quality for [GlassBox] surfaces.
///
/// [premium] is the full liquid-glass recipe, [standard] keeps the
/// same look with a cheaper blur, [minimal] drops the glow layers
/// for dense lists, and [solid] skips the backdrop filter entirely
/// (opaque surface, glint and contour only) for the smoothest
/// scrolling on low-end devices.
enum SpringGlassQuality { premium, standard, minimal, solid }

/// Ambient glass settings for a subtree, set by [SpringGlassGroup].
class SpringGlassScope extends InheritedWidget {
  const SpringGlassScope({
    super.key,
    required this.quality,
    required super.child,
  });

  /// Quality every [GlassBox] below uses unless it overrides it.
  final SpringGlassQuality quality;

  /// The nearest scope, or null outside a [SpringGlassGroup].
  static SpringGlassScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SpringGlassScope>();

  @override
  bool updateShouldNotify(SpringGlassScope oldWidget) =>
      oldWidget.quality != quality;
}

/// Groups nearby glass surfaces so they share one backdrop capture
/// per frame instead of one blur pass each.
///
/// Wrap a set of non-overlapping glass surfaces (a card grid, a
/// toolbar row) in this widget; every [GlassBox] inside uses the
/// grouped backdrop filter and inherits [quality]. Overlapping
/// glass should stay outside a group, because a shared capture
/// cannot show one glass surface through another.
class SpringGlassGroup extends StatelessWidget {
  const SpringGlassGroup({
    super.key,
    this.quality = SpringGlassQuality.premium,
    required this.child,
  });

  /// Quality applied to glass surfaces inside the group.
  final SpringGlassQuality quality;

  /// The grouped surfaces.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BackdropGroup(
      child: SpringGlassScope(quality: quality, child: child),
    );
  }
}

/// Shared liquid press physics for [GlassBox] and [PressScale]:
/// a real spring (not a tween) drives the press amount, so the
/// surface squashes under the finger, stretches along a drag,
/// and overshoots past rest — a visible bulge — on release.
/// Touch position and smoothed drag velocity feed the dent.
class _LiquidPress {
  _LiquidPress(TickerProvider vsync)
      : controller = AnimationController.unbounded(vsync: vsync, value: 0) {
    controller.addListener(() {
      if (!holding) velocity *= 0.82;
    });
  }

  final AnimationController controller;

  /// Press amount: 0..1.25 held, briefly negative on overshoot.
  double get value => controller.value.clamp(-0.4, 1.25);

  /// Last touch point in local coordinates.
  Offset touch = Offset.zero;

  /// Smoothed drag velocity, logical px/s.
  Offset velocity = Offset.zero;

  bool holding = false;
  Duration? _stamp;

  /// Ambient motion theme, refreshed by the owning widget on
  /// every build so press physics follow the scope.
  SpringMotionTheme theme = const SpringMotionTheme();

  /// Anisotropic stretch amount 0..1 from drag speed.
  double get stretch => (velocity.distance / 900).clamp(0.0, 1.0);

  void _spring(double target, bool reduceMotion) {
    if (reduceMotion) {
      controller.value = target;
      return;
    }
    // Scaled so the default theme reproduces the designed
    // 420/26 press spring exactly, while softer or snappier
    // themes soften or sharpen the press proportionally.
    controller.animateWith(
      SpringSimulation(
        theme.springDescription(
          stiffnessScale: 420 / 180,
          dampingScale: 26 / 18,
        ),
        controller.value,
        target,
        controller.velocity,
      ),
    );
  }

  void down(Offset at, Duration stamp, bool reduceMotion) {
    holding = true;
    touch = at;
    velocity = Offset.zero;
    _stamp = stamp;
    _spring(1, reduceMotion);
  }

  void move(Offset at, Duration stamp) {
    final last = _stamp;
    _stamp = stamp;
    if (last != null) {
      final dt = (stamp - last).inMicroseconds / 1e6;
      if (dt > 0.001) {
        velocity = velocity * 0.65 + ((at - touch) / dt) * 0.35;
      }
    }
    touch = at;
  }

  void up(bool reduceMotion) {
    holding = false;
    _spring(0, reduceMotion);
  }

  /// Touch-anchored anisotropic squash matrix: compresses toward
  /// the finger, stretches along a fast drag, overshoots past
  /// rest when [value] goes negative on release.
  Matrix4 squash() {
    final press = value;
    final held = press.clamp(0.0, 1.25);
    final speed = velocity.distance;
    final alongX = speed > 1 ? (velocity.dx / speed).abs() : 0.0;
    final alongY = speed > 1 ? (velocity.dy / speed).abs() : 0.0;
    return Matrix4.diagonal3Values(
      1 - 0.016 * press + 0.030 * stretch * held * alongX -
          0.012 * stretch * held * alongY,
      1 - 0.042 * press + 0.030 * stretch * held * alongY -
          0.012 * stretch * held * alongX,
      1,
    );
  }

  /// Squash anchor at the touch point inside [size].
  Alignment anchor(Size size) => Alignment(
        size.width > 0
            ? ((touch.dx / size.width) * 2 - 1).clamp(-1.0, 1.0)
            : 0,
        size.height > 0
            ? ((touch.dy / size.height) * 2 - 1).clamp(-1.0, 1.0)
            : 0,
      );

  void dispose() => controller.dispose();
}

/// Phase 1 finger dent: elliptical glow stretched along the drag,
/// a bright meniscus ring at the dimple lip, and a specular spot
/// toward the key light (top-left). Mirrors the shader dent so
/// the fallback press feel matches the hero glass.
class _DentPainter extends CustomPainter {
  const _DentPainter({
    required this.touch,
    required this.press,
    required this.velocity,
    required this.dark,
    required this.primary,
  });

  final Offset touch;
  final double press;
  final Offset velocity;
  final bool dark;
  final Color primary;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || press.abs() <= 0.01) return;
    final held = press.clamp(0.0, 1.25);
    final bulge = (-press).clamp(0.0, 0.4);
    final radius = math.max(size.width, size.height) * 0.42;
    final speed = velocity.distance;
    final stretch = (speed / 900).clamp(0.0, 1.0);
    canvas.save();
    canvas.translate(touch.dx, touch.dy);
    if (speed > 1) {
      canvas.rotate(math.atan2(velocity.dy, velocity.dx));
      canvas.scale(1 + 0.55 * stretch, 1 - 0.18 * stretch);
    }
    final glowRect = Rect.fromCircle(center: Offset.zero, radius: radius);
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(
              alpha: (dark ? 0.30 : 0.45) * held +
                  (dark ? 0.10 : 0.16) * bulge,
            ),
            primary.withValues(alpha: 0.16 * held),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(glowRect),
    );
    if (held > 0.01) {
      // Meniscus ring at the dimple lip.
      canvas.drawCircle(
        Offset.zero,
        radius * 0.52,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5)
          ..color = Colors.white.withValues(
            alpha: (dark ? 0.34 : 0.50) * held,
          ),
      );
      // Specular spot toward the key light.
      final spec = Offset(-radius * 0.20, -radius * 0.20);
      canvas.drawCircle(
        spec,
        radius * 0.30,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(
                alpha: (dark ? 0.26 : 0.38) * held,
              ),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: spec, radius: radius * 0.30)),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DentPainter oldDelegate) =>
      oldDelegate.touch != touch ||
      oldDelegate.press != press ||
      oldDelegate.velocity != velocity ||
      oldDelegate.dark != dark ||
      oldDelegate.primary != primary;
}

/// The package glass: real glass with a minor transparency, used
/// everywhere glass appears.
///
/// Phase 1 glass engine, written from scratch: the blur adapts to
/// the surface size (small controls stay clear, sheets frost
/// deeply), a directional glint lights the top-left and
/// bottom-right rim while a soft dark contour holds the rest of
/// the edge, an inner bevel shadow gives the sheet thickness, and
/// a diagonal primary-only tint (no accent/yellow) keeps the
/// glass readable on a clean background with no coloured blobs
/// behind it. No moving shine band; every layer sits behind
/// [child] so content stays sharp.
///
/// Set [interactive] on tappable glass (buttons, chips, home
/// cards) for the liquid press feel: the surface dents under the
/// finger with a meniscus ring, squashes anisotropically around
/// the touch point, stretches along a drag, and bulges back with
/// a spring overshoot on release.
class GlassBox extends StatefulWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding,
    this.borderColor,
    this.quality,
    this.blur,
    this.interactive = false,
    this.color,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;

  /// Optional focus/state rim colour. Null keeps the white glint.
  final Color? borderColor;

  /// Rendering quality. Null inherits [SpringGlassScope], then
  /// the ambient [SpringMotionTheme.quality] (premium maps to
  /// [SpringGlassQuality.premium], balanced to
  /// [SpringGlassQuality.standard], lite to
  /// [SpringGlassQuality.minimal]).
  final SpringGlassQuality? quality;

  /// Backdrop blur sigma override. Null picks a size-aware value:
  /// about 10 for chips, 16 for bars, 20 for cards, 24 for sheets.
  final double? blur;

  /// Liquid press feel: dent, squash and spring settle.
  final bool interactive;

  /// Developer colour override for the tint/glow; null follows
  /// the active palette (including `springCustomize`).
  final Color? color;

  @override
  State<GlassBox> createState() => _GlassBoxState();
}

class _GlassBoxState extends State<GlassBox>
    with SingleTickerProviderStateMixin {
  late final _LiquidPress _press = _LiquidPress(this);

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  double _sizeBlur(BoxConstraints constraints) {
    final height = constraints.maxHeight;
    if (!height.isFinite) return 18;
    if (height <= 48) return 10;
    if (height <= 72) return 16;
    if (height <= 120) return 20;
    return 24;
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.springIsDark;
    final primary = widget.color ?? context.springPrimary;
    final scope = SpringGlassScope.maybeOf(context);
    final motion = context.springMotion;
    _press.theme = motion;
    final quality = widget.quality ??
        scope?.quality ??
        switch (motion.quality) {
          SpringMotionQuality.premium => SpringGlassQuality.premium,
          SpringMotionQuality.balanced => SpringGlassQuality.standard,
          SpringMotionQuality.lite => SpringGlassQuality.minimal,
        };
    final reduceMotion = motion.shouldReduceMotion(context);
    final radius = widget.radius;

    return LayoutBuilder(
      builder: (context, constraints) {
        final baseBlur = widget.blur ?? _sizeBlur(constraints);
        final blur = switch (quality) {
          SpringGlassQuality.premium => baseBlur,
          SpringGlassQuality.standard => baseBlur * 0.75,
          SpringGlassQuality.minimal => baseBlur * 0.45,
          SpringGlassQuality.solid => 0.0,
        };
        final glowLayers = quality == SpringGlassQuality.premium ||
            quality == SpringGlassQuality.standard;

        Widget surface = Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: quality == SpringGlassQuality.solid
                        ? [
                            Color.lerp(
                              dark
                                  ? const Color(0xFF18263F)
                                  : Colors.white,
                              primary,
                              dark ? 0.22 : 0.08,
                            )!,
                            Color.lerp(
                              dark
                                  ? const Color(0xFF101B30)
                                  : Colors.white,
                              primary,
                              dark ? 0.12 : 0.04,
                            )!,
                          ]
                        : [
                            primary.withValues(alpha: dark ? 0.20 : 0.16),
                            Colors.white
                                .withValues(alpha: dark ? 0.07 : 0.30),
                            primary.withValues(alpha: dark ? 0.09 : 0.07),
                          ],
                    stops: quality == SpringGlassQuality.solid
                        ? null
                        : const [0, 0.55, 1],
                  ),
                ),
              ),
            ),
            if (glowLayers)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.7, -0.9),
                      radius: 1.1,
                      colors: [
                        Colors.white.withValues(
                          alpha: dark ? 0.20 : 0.42,
                        ),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            if (glowLayers)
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
                          alpha: dark ? 0.55 : 0.85,
                        ),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            Padding(
              padding: widget.padding ?? EdgeInsets.zero,
              child: widget.child,
            ),
            if (widget.interactive)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _press.controller,
                    builder: (context, _) => CustomPaint(
                      painter: _DentPainter(
                        touch: _press.touch,
                        press: reduceMotion ? 0 : _press.value,
                        velocity: _press.velocity,
                        dark: dark,
                        primary: primary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );

        surface = CustomPaint(
          foregroundPainter: _GlassEdgePainter(
            radius: radius,
            dark: dark,
            borderColor: widget.borderColor,
            quality: quality,
          ),
          child: surface,
        );

        if (quality != SpringGlassQuality.solid) {
          final filter = ImageFilter.blur(
            sigmaX: blur,
            sigmaY: blur,
            tileMode: TileMode.mirror,
          );
          surface = scope == null
              ? BackdropFilter(filter: filter, child: surface)
              : BackdropFilter.grouped(filter: filter, child: surface);
        }

        Widget box = DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color: dark
                    ? Colors.black.withValues(alpha: 0.32)
                    : primary.withValues(alpha: 0.16),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: surface,
          ),
        );

        // Isolate the backdrop blur into its own layer so
        // neighbouring repaints do not re-run it. Grouped glass
        // already shares one capture, so it stays unwrapped.
        if (quality != SpringGlassQuality.solid && scope == null) {
          box = RepaintBoundary(child: box);
        }

        if (!widget.interactive) return box;

        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (event) =>
              _press.down(event.localPosition, event.timeStamp, reduceMotion),
          onPointerMove: (event) {
            // Repaint the dent at the new touch point even between
            // spring ticks.
            setState(
              () => _press.move(event.localPosition, event.timeStamp),
            );
          },
          onPointerUp: (_) => _press.up(reduceMotion),
          onPointerCancel: (_) => _press.up(reduceMotion),
          child: AnimatedBuilder(
            animation: _press.controller,
            builder: (context, child) => Transform(
              alignment: _press.anchor(constraints.biggest),
              transform: reduceMotion
                  ? Matrix4.identity()
                  : _press.squash(),
              child: child,
            ),
            child: box,
          ),
        );
      },
    );
  }
}

/// Glass edge: a soft dark contour holds the whole rim, a bright
/// directional glint lights the top-left and bottom-right arcs
/// (where a real bevel catches the light), and a blurred inner
/// stroke fakes the bevel shadow that gives the sheet thickness.
class _GlassEdgePainter extends CustomPainter {
  const _GlassEdgePainter({
    required this.radius,
    required this.dark,
    required this.quality,
    this.borderColor,
  });

  final double radius;
  final bool dark;
  final SpringGlassQuality quality;
  final Color? borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final r = radius.clamp(0.0, size.shortestSide / 2);
    RRect edge(double deflate) => RRect.fromRectAndRadius(
          rect.deflate(deflate),
          Radius.circular(r > deflate ? r - deflate : r),
        );

    // Inner bevel shadow: thickness inside the rim. Kept faint
    // and tight to the edge so tall cards never show a second
    // inner outline wandering across the surface.
    if (quality != SpringGlassQuality.minimal) {
      final bevel = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3)
        ..color = Colors.black.withValues(alpha: dark ? 0.10 : 0.05);
      canvas.drawRRect(edge(2), bevel);
    }

    // Dark contour: the unlit part of the edge.
    final contour = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = borderColor == null
          ? Colors.black.withValues(alpha: dark ? 0.18 : 0.08)
          : borderColor!.withValues(alpha: 0.45);
    canvas.drawRRect(edge(0.5), contour);

    // Directional glint: bright where the bevel faces the light.
    // Stroked along the rounded-rect rim itself — never as an
    // ellipse inscribed in the rect, which on a tall card cuts a
    // large white arc across the interior. The diagonal gradient
    // lights the top-left corner most, fades through the flanks,
    // and answers softly at the bottom-right, all within ~1px of
    // the edge.
    final glintColor = borderColor ?? Colors.white;
    final glint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          glintColor.withValues(alpha: dark ? 0.42 : 0.65),
          glintColor.withValues(alpha: 0.04),
          glintColor.withValues(alpha: dark ? 0.20 : 0.32),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(rect);
    canvas.drawRRect(edge(0.8), glint);
  }

  @override
  bool shouldRepaint(covariant _GlassEdgePainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.dark != dark ||
      oldDelegate.quality != quality ||
      oldDelegate.borderColor != borderColor;
}

/// The press feel for every button and card: a finger dent with
/// meniscus ring blooming under the touch, anisotropic squash
/// anchored at the touch point, stretch along a drag, spring
/// overshoot bulge on release, and a haptic tick.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.haptic = true,
    this.radius = 24,
    this.glow = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool haptic;

  /// Corner radius of the press glow, matching the child surface.
  final double radius;

  /// Whether the touch glow blooms while pressed.
  final bool glow;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final _LiquidPress _press = _LiquidPress(this);

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = context.springMotion;
    _press.theme = motion;
    final reduceMotion = motion.shouldReduceMotion(context);
    final dark = context.springIsDark;
    final primary = context.springPrimary;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerMove: (event) {
        if (!_press.holding) return;
        setState(() => _press.move(event.localPosition, event.timeStamp));
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) => _press.down(
          details.localPosition,
          Duration.zero,
          reduceMotion,
        ),
        onTapUp: (_) => _press.up(reduceMotion),
        onTapCancel: () => _press.up(reduceMotion),
        onTap: widget.onTap == null
            ? null
            : () {
                if (widget.haptic) SpringHaptics.selection();
                widget.onTap!();
              },
        child: LayoutBuilder(
          builder: (context, constraints) => AnimatedBuilder(
            animation: _press.controller,
            builder: (context, child) => Transform(
              alignment: _press.anchor(constraints.biggest),
              transform:
                  reduceMotion ? Matrix4.identity() : _press.squash(),
              child: Stack(
                children: [
                  child!,
                  if (widget.glow)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ClipRRect(
                          borderRadius:
                              BorderRadius.circular(widget.radius),
                          child: CustomPaint(
                            painter: _DentPainter(
                              touch: _press.touch,
                              press: reduceMotion ? 0 : _press.value,
                              velocity: _press.velocity,
                              dark: dark,
                              primary: primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            child: widget.child,
          ),
        ),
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
    final motion = context.springMotion;
    final reduceMotion = motion.shouldReduceMotion(context);
    return ClipRect(
      child: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : motion.durationFor(const Duration(milliseconds: 340)),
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
    final motion = context.springMotion;
    final reduce = motion.shouldReduceMotion(context);
    final tokens = _tokens(widget.text);
    final oldTokens = _tokens(_old);
    final alignment = switch (widget.textAlign) {
      TextAlign.left || TextAlign.start => Alignment.centerLeft,
      TextAlign.right || TextAlign.end => Alignment.centerRight,
      _ => Alignment.center,
    };
    return AnimatedSize(
      duration: reduce
          ? Duration.zero
          : motion.durationFor(const Duration(milliseconds: 380)),
      curve: motion.curve,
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
                      : motion.durationFor(
                          const Duration(milliseconds: 380),
                        ),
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
