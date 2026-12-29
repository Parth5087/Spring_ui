import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/spring_palettes.dart';
import 'glass.dart';
import 'spring_motion.dart';

/// Hero liquid glass: real refraction through an original
/// fragment shader (`shaders/spring_liquid_glass.frag`).
///
/// The backdrop bends only across the bevel rim (hemisphere
/// profile, Snell-style offset, chromatic dispersion at the edge)
/// and stays clear in the centre, with a directional glint,
/// counter-glint, dark contour and inner bevel shadow. A second
/// body can melt into this one through [mergeRect] — the two
/// signed distance fields smooth-min together, so a lens necks
/// into its bar instead of sitting on top of it, with the neck
/// concavity shaded for corner/join continuity. Pressing
/// [interactive] glass dents the surface under the finger: an
/// elliptical dimple with a meniscus ring and specular spot,
/// stretched along the drag direction while sliding, squashing
/// anisotropically around the touch point, then bulging back
/// with a spring overshoot on release.
///
/// Where the shader cannot run (Skia, web, still loading, load
/// failure) this falls back to the Phase 1 [GlassBox] recipe, so
/// the surface never breaks — it just loses the bend. Use it on
/// hero surfaces (navigation bar and lens, dock, glass buttons);
/// dense lists should stay on [GlassBox] quality tiers.
class SpringLiquidGlass extends StatefulWidget {
  const SpringLiquidGlass({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding,
    this.interactive = false,
    this.refraction = 1,
    this.frost = 0.35,
    this.tint,
    this.color,
    this.mergeRect,
    this.mergeRadius,
    this.mergeStrength = 0,
    this.shadow = true,
  });

  /// Content above the glass; stays sharp, never refracted.
  final Widget child;

  /// Corner radius of the glass body.
  final double radius;

  /// Padding around [child] inside the glass.
  final EdgeInsetsGeometry? padding;

  /// Liquid press feel: squash, shader dent and spring settle.
  final bool interactive;

  /// Refraction strength multiplier. 1 is the designed bend;
  /// lenses like a little more, large sheets a little less.
  final double refraction;

  /// Frost amount 0..1 mixed into the refracted backdrop.
  final double frost;

  /// Tint colour; null uses [color] or the palette primary at
  /// low alpha. Only the alpha of the colour is used as the
  /// tint amount.
  final Color? tint;

  /// Developer colour override: recolours the tint (and the
  /// Phase 1 fallback) instead of the active palette primary.
  /// Null follows the palette, including `springCustomize`.
  final Color? color;

  /// A second glass body, in this widget's local coordinates
  /// (it may extend outside, e.g. a lens merging into its bar),
  /// that melts into this one. Null disables merging.
  final Rect? mergeRect;

  /// Corner radius of [mergeRect]; null uses [radius].
  final double? mergeRadius;

  /// How strongly the two bodies neck together, 0..1.
  final double mergeStrength;

  /// Soft ambient shadow under the body.
  final bool shadow;

  static Future<ui.FragmentProgram?>? _programFuture;
  static ui.FragmentProgram? _program;
  static bool _loadFailed = false;

  /// Loads the glass shader ahead of first use so hero surfaces
  /// refract from the first frame. Safe to call repeatedly and
  /// safe where shaders are unsupported (it simply no-ops into
  /// the [GlassBox] fallback).
  static Future<void> preload() async {
    await _load();
  }

  static Future<ui.FragmentProgram?> _load() {
    if (_program != null) return Future.value(_program);
    if (_loadFailed) return Future.value(null);
    return _programFuture ??= () async {
      if (!ui.ImageFilter.isShaderFilterSupported) {
        _loadFailed = true;
        return null;
      }
      // Package asset key first; the plain path covers running
      // inside this package's own example during development.
      for (final key in const [
        'packages/spring_ui/shaders/spring_liquid_glass.frag',
        'shaders/spring_liquid_glass.frag',
      ]) {
        try {
          _program = await ui.FragmentProgram.fromAsset(key);
          return _program;
        } catch (_) {
          // Try the next key, then fall back to GlassBox.
        }
      }
      _loadFailed = true;
      return null;
    }();
  }

  @override
  State<SpringLiquidGlass> createState() => _SpringLiquidGlassState();
}

class _SpringLiquidGlassState extends State<SpringLiquidGlass>
    with SingleTickerProviderStateMixin {
  Rect? _globalRect;
  bool _measurePending = false;
  ScrollPosition? _scrollPosition;
  bool _shaderReady = SpringLiquidGlass._program != null;
  Offset _touchLocal = Offset.zero;
  // Smoothed drag velocity (logical px/s): stretches the shader
  // dent and the squash along the finger's travel direction.
  Offset _velocity = Offset.zero;
  Duration? _lastMoveStamp;
  bool _holding = false;

  // Press amount driven by a real spring, so the dent and squash
  // overshoot and settle like a liquid surface, not a tween.
  late final AnimationController _press;

  @override
  void initState() {
    super.initState();
    _press = AnimationController.unbounded(vsync: this, value: 0);
    if (!_shaderReady) {
      SpringLiquidGlass._load().then((program) {
        if (mounted && program != null) {
          setState(() => _shaderReady = true);
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shader body is positioned by this widget's global rect,
    // so scrolling must re-measure it: a cached rect leaves the
    // glass shape behind at its old screen position while the
    // widget (and its icons/content) move with the scroll — the
    // bar then renders as a flattened strip under its own icons.
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _scrollPosition) {
      _scrollPosition?.removeListener(_scheduleMeasure);
      _scrollPosition = position;
      _scrollPosition?.addListener(_scheduleMeasure);
    }
    _scheduleMeasure();
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_scheduleMeasure);
    _press.dispose();
    super.dispose();
  }

  void _scheduleMeasure() {
    if (_measurePending) return;
    _measurePending = true;
    WidgetsBinding.instance.addPostFrameCallback(_measure);
  }

  void _measure(Duration _) {
    _measurePending = false;
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (rect != _globalRect) setState(() => _globalRect = rect);
  }

  void _springPress(double target) {
    final motion = context.springMotion;
    if (motion.shouldReduceMotion(context)) {
      _press.value = target;
      return;
    }
    // Scaled so the default theme reproduces the designed
    // 420/26 press spring exactly, while softer or snappier
    // themes soften or sharpen the press proportionally.
    _press.animateWith(
      SpringSimulation(
        motion.springDescription(
          stiffnessScale: 420 / 180,
          dampingScale: 26 / 18,
        ),
        _press.value,
        target,
        _press.velocity,
      ),
    );
  }

  void _onDown(PointerDownEvent event) {
    _holding = true;
    _velocity = Offset.zero;
    _lastMoveStamp = event.timeStamp;
    setState(() => _touchLocal = event.localPosition);
    _springPress(1);
  }

  void _onMove(PointerMoveEvent event) {
    final stamp = _lastMoveStamp;
    _lastMoveStamp = event.timeStamp;
    if (stamp != null) {
      final dt = (event.timeStamp - stamp).inMicroseconds / 1e6;
      if (dt > 0.001) {
        final instant = (event.localPosition - _touchLocal) / dt;
        // Heavy smoothing: the dent trails the finger like a
        // viscous surface instead of jittering with each event.
        _velocity = _velocity * 0.65 + instant * 0.35;
      }
    }
    setState(() => _touchLocal = event.localPosition);
  }

  void _onUp(PointerEvent event) {
    _holding = false;
    _springPress(0);
    // Velocity decays with the press spring's own ticker: each
    // frame of the settle bleeds the stretch out, so the dent
    // relaxes from elliptical back to round as it bulges.
    void decay() {
      if (!mounted || _holding) return;
      _velocity *= 0.82;
      if (_velocity.distance > 4) {
        WidgetsBinding.instance.addPostFrameCallback((_) => decay());
      } else {
        _velocity = Offset.zero;
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => decay());
  }

  @override
  Widget build(BuildContext context) {
    _scheduleMeasure();
    final dark = context.springIsDark;
    final primary = widget.color ?? context.springPrimary;
    final motion = context.springMotion;
    final reduceMotion = motion.shouldReduceMotion(context);
    final program = SpringLiquidGlass._program;
    final rect = _globalRect;
    // Lite quality skips the shader entirely and renders the
    // Phase 1 fallback at its minimal tier; premium and
    // balanced keep the shader path.
    final canRefract = motion.quality != SpringMotionQuality.lite &&
        _shaderReady &&
        program != null &&
        rect != null &&
        ui.ImageFilter.isShaderFilterSupported;

    if (!canRefract) {
      // Phase 1 fallback: same shape and press feel, no bend.
      return GlassBox(
        radius: widget.radius,
        padding: widget.padding,
        interactive: widget.interactive,
        color: widget.color,
        child: widget.child,
      );
    }

    return AnimatedBuilder(
      animation: _press,
      builder: (context, _) {
        // Raw spring value: negative during the release overshoot,
        // which the shader renders as a bulge and the transform
        // as a stretch past rest. Clamping at 0 would kill both.
        final press =
            reduceMotion ? 0.0 : _press.value.clamp(-0.4, 1.25);
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final radius = widget.radius.clamp(
          0.0,
          rect.shortestSide / 2,
        );
        final bezel = (radius * 0.85).clamp(8.0, 26.0);
        final tint = widget.tint ??
            primary.withValues(alpha: dark ? 0.10 : 0.07);
        final merge = widget.mergeRect;
        final mergeCentre = merge == null
            ? Offset.zero
            : rect.topLeft + merge.center;
        final touchGlobal = rect.topLeft + _touchLocal;

        final shader = program.fragmentShader();
        var i = 2; // Floats 0-1 are uSize, set by the engine.
        for (final value in <double>[
          // uRect
          rect.left * dpr,
          rect.top * dpr,
          rect.width * dpr,
          rect.height * dpr,
          // uParams: radius, bezel, refraction px, dark
          radius * dpr,
          bezel * dpr,
          bezel * 0.55 * widget.refraction * dpr,
          dark ? 1 : 0,
          // uTint
          tint.r,
          tint.g,
          tint.b,
          tint.a,
          // uPress: touch, press amount, glint
          touchGlobal.dx * dpr,
          touchGlobal.dy * dpr,
          widget.interactive ? press : 0,
          dark ? 0.55 : 0.8,
          // uMerge: centre, half size
          mergeCentre.dx * dpr,
          mergeCentre.dy * dpr,
          (merge?.width ?? 0) / 2 * dpr,
          (merge?.height ?? 0) / 2 * dpr,
          // uMergeParams: radius, strength, frost, saturation
          (widget.mergeRadius ?? widget.radius) * dpr,
          merge == null ? 0 : widget.mergeStrength.clamp(0.0, 1.0),
          widget.frost.clamp(0.0, 1.0),
          0.35,
          // uMotion: drag velocity (device px/s), stretch, reserved
          _velocity.dx * dpr,
          _velocity.dy * dpr,
          (_velocity.distance / 900).clamp(0.0, 1.0),
          0,
        ]) {
          shader.setFloat(i++, value);
        }

        // Frost first (engine blur), refraction over it.
        // Balanced quality runs a cheaper frost blur; premium
        // keeps the designed sigma.
        final frostSigma = (2.5 + widget.frost * 3) *
            (motion.quality == SpringMotionQuality.balanced
                ? 0.6
                : 1.0);
        final filter = ui.ImageFilter.compose(
          outer: ui.ImageFilter.shader(shader),
          inner: ui.ImageFilter.blur(
            sigmaX: frostSigma,
            sigmaY: frostSigma,
            tileMode: TileMode.mirror,
          ),
        );

        // A faint glass base under the shader, sized by layout
        // (never by the measured rect): the body keeps its full
        // shape and rim even on the frame where the shader rect
        // is being re-measured after a scroll, instead of
        // collapsing to whatever strip the stale field covers.
        Widget body = ClipRRect(
          borderRadius: BorderRadius.circular(widget.radius),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(
                          alpha: dark ? 0.10 : 0.35,
                        ),
                        primary.withValues(
                          alpha: dark ? 0.08 : 0.05,
                        ),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: dark ? 0.22 : 0.55,
                      ),
                    ),
                    borderRadius:
                        BorderRadius.circular(widget.radius),
                  ),
                ),
              ),
              BackdropFilter(
                filter: filter,
                child: Padding(
                  padding: widget.padding ?? EdgeInsets.zero,
                  child: widget.child,
                ),
              ),
            ],
          ),
        );

        if (widget.shadow) {
          body = DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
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
            child: body,
          );
        }

        // Isolate the shader backdrop into its own layer so
        // neighbouring repaints do not re-run it.
        body = RepaintBoundary(child: body);

        if (!widget.interactive) return body;

        // Liquid squash synced with the shader dent, anchored at
        // the touch point: the surface compresses toward the
        // finger, stretches along a fast drag, and overshoots
        // past rest (press < 0) as the spring settles.
        final anchor = Alignment(
          rect.width > 0
              ? ((_touchLocal.dx / rect.width) * 2 - 1).clamp(-1.0, 1.0)
              : 0,
          rect.height > 0
              ? ((_touchLocal.dy / rect.height) * 2 - 1).clamp(-1.0, 1.0)
              : 0,
        );
        final speed = _velocity.distance;
        final stretch = (speed / 900).clamp(0.0, 1.0);
        final alongX = speed > 1 ? (_velocity.dx / speed).abs() : 0.0;
        final alongY = speed > 1 ? (_velocity.dy / speed).abs() : 0.0;
        final held = press.clamp(0.0, 1.25);
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _onDown,
          onPointerMove: _onMove,
          onPointerUp: _onUp,
          onPointerCancel: _onUp,
          child: Transform(
            alignment: anchor,
            transform: Matrix4.diagonal3Values(
              1 - 0.016 * press + 0.030 * stretch * held * alongX -
                  0.012 * stretch * held * alongY,
              1 - 0.042 * press + 0.030 * stretch * held * alongY -
                  0.012 * stretch * held * alongX,
              1,
            ),
            child: body,
          ),
        );
      },
    );
  }
}
