import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/glass.dart';
import '../core/spring_accessibility.dart';
import '../core/spring_haptics.dart';
import '../core/spring_motion.dart';
import '../theme/spring_colors.dart';
import '../theme/spring_palettes.dart';

// ---------------------------------------------------------------------------
// Shared private polish helpers. Stage surfaces stay deep and palette-tinted
// in BOTH themes (white glyphs/text on them never wash out in dark mode,
// unlike a brightness-flipping ink colour used as a background), and every
// brand colour below is read from the active palette where sensible.
// ---------------------------------------------------------------------------

/// Lightens [c] toward white by [amount] (0..1).
Color _fxLighten(Color c, double amount) =>
    Color.lerp(c, Colors.white, amount.clamp(0.0, 1.0))!;

/// Darkens [c] toward black by [amount] (0..1).
Color _fxDarken(Color c, double amount) =>
    Color.lerp(c, Colors.black, amount.clamp(0.0, 1.0))!;

/// Deep palette stage gradient: readable with white content in light and
/// dark themes alike, and it recolours with the active palette.
LinearGradient _fxStage(BuildContext context) {
  final palette = context.springPalette;
  final dark = context.springIsDark;
  final top = palette.shades.length > 1 ? palette.shades[1] : palette.deep;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      dark ? top : Color.lerp(top, palette.deep, 0.30)!,
      palette.shades.isNotEmpty ? palette.shades.first : palette.deep,
      _fxDarken(palette.deep, dark ? 0.55 : 0.42),
    ],
    stops: const [0, 0.55, 1],
  );
}

/// Hairline rim that separates a deep stage from the page in both themes.
Border _fxStageRim(BuildContext context) => Border.all(
      color: Colors.white.withValues(alpha: context.springIsDark ? 0.20 : 0.10),
    );

// ---------------------------------------------------------------------------
// Accessibility + motion helpers shared by the demos in this file.
// ---------------------------------------------------------------------------

/// True when the active motion quality asks for cheaper rendering
/// (fewer particles, softer blur) without changing the visual identity.
bool _isLite(BuildContext context) =>
    context.springQuality == SpringMotionQuality.lite;

/// Scales a shared animation duration through the active motion theme
/// (reduced-motion / quality preferences) without flattening the
/// mechanism that uses it.
Duration _motionDuration(BuildContext context, Duration base) =>
    context.springMotion.durationFor(base);

/// Wraps an interactive surface as a real button for assistive tech and
/// keyboard users: a labelled [Semantics] button node (selected /
/// checked / disabled / value where the control has such a state), a
/// focusable activation target, and a minimum 48px touch target that
/// does not change the painted size. The painted child is excluded
/// from semantics so its text and icons are not announced twice.
class _A11yButton extends StatelessWidget {
  const _A11yButton({
    required this.label,
    required this.child,
    this.onTap,
    this.selected = false,
    this.checked,
    this.enabled = true,
    this.value,
    this.hint,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final bool selected;
  final bool? checked;
  final bool enabled;
  final String? value;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final action = enabled ? onTap : null;
    // SpringFocusable supplies the button node, focus ring and
    // keyboard activation; this Semantics layer only merges the
    // state (selected / checked / value / hint) into that node.
    return Semantics(
      selected: selected,
      checked: checked,
      value: value,
      hint: hint,
      child: SpringFocusable(
        label: label,
        enabled: enabled,
        onActivate: action,
        child: SpringTouchTarget(child: child),
      ),
    );
  }
}

/// Adjustable (slider-style) semantics for drag controls, so screen
/// reader and keyboard users can change the value without dragging.
class _A11yAdjustable extends StatelessWidget {
  const _A11yAdjustable({
    required this.label,
    required this.value,
    required this.child,
    this.onIncrease,
    this.onDecrease,
    this.hint,
  });

  final String label;
  final String value;
  final Widget child;
  final VoidCallback? onIncrease;
  final VoidCallback? onDecrease;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      slider: true,
      value: value,
      hint: hint,
      child: SpringFocusable(
        label: label,
        onActivate: onIncrease,
        onIncrease: onIncrease,
        onDecrease: onDecrease,
        child: SpringTouchTarget(child: child),
      ),
    );
  }
}

/// One summary semantics node for a non-interactive animated
/// surface: assistive tech hears what it shows once, instead of
/// every painted glyph and looping label inside it. The subtree
/// also gets its own repaint boundary so its loop does not
/// repaint neighbouring content.
class _A11ySummary extends StatelessWidget {
  const _A11ySummary({
    required this.label,
    required this.child,
    this.value,
  });

  final String label;
  final Widget child;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      value: value,
      child: ExcludeSemantics(
        child: RepaintBoundary(child: child),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Six looping micro-loaders in one glass row.
class LoaderPack extends StatelessWidget {
  const LoaderPack({super.key});

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: 'Loading indicators',
      value: 'Six looping micro loaders',
      child: GlassBox(
      radius: 28,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _Spin(
              duration: const Duration(milliseconds: 950),
              child: _arcLoader(context)),
          _Spin(
              reverse: true,
              duration: const Duration(milliseconds: 1500),
              child: _dashedLoader(context)),
          const _OrbitDot(),
          const _SpokesLoader(),
          _Spin(
              duration: const Duration(milliseconds: 720),
              child: _segmentLoader(context)),
          const _DotsCircle(),
        ],
      ),
    ),
);
  }

  // On dark glass the deep end of the palette is lifted so no loader
  // sinks into the surface.
  Color _lift(BuildContext context, Color c) =>
      context.springIsDark ? _fxLighten(c, 0.28) : c;

  Widget _arcLoader(BuildContext context) => SizedBox(
        width: 40,
        height: 40,
        child: CustomPaint(
            painter: _ArcPainter(0.72,
                primary: _lift(context, context.springPrimary),
                deep: _lift(context, context.springDeep))),
      );

  Widget _dashedLoader(BuildContext context) => SizedBox(
        width: 40,
        height: 40,
        child: CustomPaint(
            painter: _ArcPainter(0.45,
                dashed: true,
                primary: _lift(context, context.springPrimary),
                deep: _lift(context, context.springAccent))),
      );

  Widget _segmentLoader(BuildContext context) => SizedBox(
        width: 40,
        height: 40,
        child: CustomPaint(
            painter: _ArcPainter(0.25,
                width: 7,
                primary: _lift(context, context.springAccent),
                deep: _lift(context, context.springPrimary))),
      );
}

class _Spin extends StatefulWidget {
  const _Spin(
      {required this.child,
      this.reverse = false,
      this.duration = const Duration(milliseconds: 1100)});

  final Widget child;
  final bool reverse;
  final Duration duration;

  @override
  State<_Spin> createState() => _SpinState();
}

class _SpinState extends State<_Spin> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: widget.reverse
          ? Tween<double>(begin: 1, end: 0).animate(_c)
          : _c,
      child: widget.child,
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.sweep,
      {this.dashed = false,
      this.width = 4.5,
      this.primary = SpringColors.primary,
      this.deep = SpringColors.deep});

  final double sweep;
  final bool dashed;
  final double width;
  final Color primary;
  final Color deep;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final track = Paint()
      ..color = primary.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas.drawCircle(size.center(Offset.zero), size.width / 2 - width / 2, track);
    if (dashed) {
      // Each dash steps along the palette ramp, so the ring reads as a
      // colour wheel rather than eight identical ticks.
      for (var i = 0; i < 8; i++) {
        canvas.drawArc(
          rect.deflate(width / 2),
          i * math.pi / 4,
          0.42,
          false,
          Paint()
            ..color = Color.lerp(primary, deep, i / 7)!
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round,
        );
      }
    } else {
      // Soft halo pass under a gradient arc: glow without blur cost.
      canvas.drawArc(
        rect.deflate(width / 2),
        -math.pi / 2,
        math.pi * 2 * sweep,
        false,
        Paint()
          ..color = primary.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 3.5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawArc(
        rect.deflate(width / 2),
        -math.pi / 2,
        math.pi * 2 * sweep,
        false,
        Paint()
          ..shader = SweepGradient(
            colors: [primary, deep, primary],
            stops: const [0, 0.55, 1],
          ).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
      // Bright head dot so the leading edge always reads at a glance.
      final headAngle = -math.pi / 2 + math.pi * 2 * sweep;
      final r = size.width / 2 - width / 2;
      canvas.drawCircle(
        size.center(Offset.zero) +
            Offset(math.cos(headAngle) * r, math.sin(headAngle) * r),
        width * 0.34,
        Paint()..color = Colors.white.withValues(alpha: 0.92),
      );
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.sweep != sweep ||
      old.dashed != dashed ||
      old.width != width ||
      old.primary != primary ||
      old.deep != deep;
}

class _OrbitDot extends StatefulWidget {
  const _OrbitDot();

  @override
  State<_OrbitDot> createState() => _OrbitDotState();
}

class _OrbitDotState extends State<_OrbitDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final angle = _c.value * math.pi * 2;
        return SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: context.springPrimary.withValues(alpha: 0.30),
                      width: 3),
                ),
              ),
              // Comet trail: smaller, fainter echoes behind the head.
              for (var i = 4; i >= 1; i--)
                Transform.translate(
                  offset: Offset(math.cos(angle - i * 0.42) * 17,
                      math.sin(angle - i * 0.42) * 17),
                  child: Container(
                    width: 10 - i * 1.6,
                    height: 10 - i * 1.6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.springPrimary
                          .withValues(alpha: 0.42 - i * 0.085),
                    ),
                  ),
                ),
              Transform.translate(
                offset: Offset(math.cos(angle) * 17, math.sin(angle) * 17),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: context.springFlood,
                    boxShadow: [
                      BoxShadow(
                        color: context.springPrimary.withValues(alpha: 0.55),
                        blurRadius: 7,
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.springAccent,
                  boxShadow: [
                    BoxShadow(
                      color: context.springAccent.withValues(alpha: 0.65),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SpokesLoader extends StatefulWidget {
  const _SpokesLoader();

  @override
  State<_SpokesLoader> createState() => _SpokesLoaderState();
}

class _SpokesLoaderState extends State<_SpokesLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => SizedBox(
        width: 40,
        height: 40,
        child: RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
            painter: _SpokesPainter(_c.value,
                primary: context.springPrimary, deep: context.springDeep))
),
),
      ),
    );
  }
}

class _SpokesPainter extends CustomPainter {
  _SpokesPainter(this.t,
      {this.primary = SpringColors.primary, this.deep = SpringColors.deep});

  final double t;
  final Color primary;
  final Color deep;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final fade = ((i / 8) - t).abs();
      final wave = (1 - (fade > 0.5 ? 1 - fade : fade) * 1.6).clamp(0.0, 1.0);
      // The lit spoke also grows and thickens, so the chase is readable
      // by shape alone, not only by opacity.
      final inner = 10.5 - wave * 2.5;
      final outer = 15.5 + wave * 3.0;
      canvas.drawLine(
        centre + Offset(math.cos(angle) * inner, math.sin(angle) * inner),
        centre + Offset(math.cos(angle) * outer, math.sin(angle) * outer),
        Paint()
          ..color = Color.lerp(deep, primary, wave)!
              .withValues(alpha: 0.22 + wave * 0.78)
          ..strokeWidth = 3.0 + wave * 1.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_SpokesPainter old) =>
      old.t != t || old.primary != primary || old.deep != deep;
}

class _DotsCircle extends StatefulWidget {
  const _DotsCircle();

  @override
  State<_DotsCircle> createState() => _DotsCircleState();
}

class _DotsCircleState extends State<_DotsCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => SizedBox(
        width: 40,
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (var i = 0; i < 8; i++)
              Transform.translate(
                offset: Offset(
                  math.cos(i * math.pi / 4) * 15,
                  math.sin(i * math.pi / 4) * 15,
                ),
                child: Builder(builder: (context) {
                  final wave =
                      math.sin((_c.value + i / 8) * math.pi * 2).abs();
                  final colour =
                      i.isEven ? context.springPrimary : context.springAccent;
                  return Container(
                    width: 4.5 + 4 * wave,
                    height: 4.5 + 4 * wave,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colour.withValues(alpha: 0.45 + 0.55 * wave),
                      boxShadow: [
                        BoxShadow(
                          color: colour.withValues(alpha: 0.45 * wave),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  );
                }),
              ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A chat typing indicator with bouncing dots.
class TypingDots extends StatefulWidget {
  const TypingDots({super.key});

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: 'Alex is typing',
      child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: context.springFlood,
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.65), width: 1.6),
            boxShadow: [
              BoxShadow(
                color: context.springDeep.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: const Center(
            child: Text('R',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18)),
          ),
        ),
        const SizedBox(width: 12),
        GlassBox(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Builder(builder: (context) {
                    // Squash on landing, stretch at the top of the hop.
                    final hop = math
                        .sin((_c.value - i * 0.16) * math.pi * 2)
                        .clamp(0.0, 1.0);
                    return Transform.translate(
                      offset: Offset(0, -6 * hop),
                      child: Transform.scale(
                        scaleX: 1 + 0.16 * (1 - hop),
                        scaleY: 1 - 0.16 * (1 - hop) + 0.10 * hop,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                _fxLighten(context.springPrimary, 0.18),
                                context.springDeep,
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
        SizedBox(width: 12),
        Text('Alex is typing...',
            style: TextStyle(color: context.springSubInk, fontSize: 12)),
      ],
    ),
);
  }
}

// ===========================================================================
// 27) PULSE RINGS
// ===========================================================================
/// Expanding pulse rings around a live-location icon.
class PulseRings extends StatefulWidget {
  const PulseRings({super.key});

  @override
  State<PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<PulseRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: 'Your ride is almost here',
      value: 'Please wait at the gate, arriving in 2 minutes',
      child: Row(
      children: [
        SizedBox(
          width: 110,
          height: 110,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Stack(
              alignment: Alignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  Builder(
                    builder: (context) {
                      final t = (_c.value + i / 3) % 1.0;
                      return Container(
                        width: 46 + t * 62,
                        height: 46 + t * 62,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          // A whisper of fill travels with the ring; the
                          // stroke thins as it expands, like a real ripple.
                          color: context.springPrimary
                              .withValues(alpha: (1 - t) * 0.10),
                          border: Border.all(
                            color: context.springPrimary
                                .withValues(alpha: 0.08 + (1 - t) * 0.50),
                            width: 1.1 + (1 - t) * 2.0,
                          ),
                        ),
                      );
                    },
                  ),
                Transform.scale(
                  scale: 1 + 0.045 * math.sin(_c.value * math.pi * 2),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: context.springFlood,
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.55),
                          width: 1.6),
                      boxShadow: [
                        BoxShadow(
                          color: context.springDeep.withValues(alpha: 0.40),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.directions_bus_rounded,
                        color: Colors.white, size: 27),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Your ride is almost here',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: context.springInk)),
              Text('Please wait at the gate — arriving in 2 minutes',
                  style: TextStyle(color: context.springSubInk, fontSize: 12)),
            ],
          ),
        ),
      ],
    ),
);
  }
}

// ===========================================================================
// ===========================================================================
/// A heart filled with sloshing liquid as likes grow.
class LiquidHeart extends StatefulWidget {
  const LiquidHeart({super.key});

  @override
  State<LiquidHeart> createState() => _LiquidHeartState();
}

class _LiquidHeartState extends State<LiquidHeart>
    with SingleTickerProviderStateMixin {
  bool _liked = false;
  int _likes = 248;
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _liked = !_liked;
      _likes += _liked ? 1 : -1;
    });
    if (_liked) {
      SpringHaptics.success();
      _fill.forward(from: 0);
    } else {
      SpringHaptics.selection();
      _fill.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _A11yButton(
        label: _liked ? 'Liked' : 'Like',
        checked: _liked,
        value: '$_likes likes',
        onTap: _toggle,
        child: PressScale(
        onTap: _toggle,
        child: GlassBox(
          radius: 30,
          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _fill,
                builder: (context, _) => Transform.scale(
                  // One heartbeat overshoot while the liquid rises.
                  scale: 1 + 0.10 * math.sin(_fill.value * math.pi),
                  child: SizedBox(
                    width: 104,
                    height: 96,
                    child: RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
                      painter: _HeartPainter(_fill.value),
                    )
),
),
                  ),
                ),
              ),
              SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: context.springSurface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color: context.springPrimary.withValues(alpha: 0.28)),
                ),
                child: Text('LIKES  $_likes',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                        fontSize: 12,
                        color: context.springInk)),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class _HeartPainter extends CustomPainter {
  _HeartPainter(this.t);

  final double t;

  Path _heart(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.5, h * 0.92)
      ..cubicTo(w * 0.05, h * 0.62, w * 0.02, h * 0.28, w * 0.24, h * 0.12)
      ..cubicTo(w * 0.40, h * 0.0, w * 0.5, h * 0.10, w * 0.5, h * 0.22)
      ..cubicTo(w * 0.5, h * 0.10, w * 0.60, h * 0.0, w * 0.76, h * 0.12)
      ..cubicTo(w * 0.98, h * 0.28, w * 0.95, h * 0.62, w * 0.5, h * 0.92)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final heart = _heart(size);
    canvas.drawPath(
      heart,
      Paint()..color = SpringColors.dangerRed.withValues(alpha: 0.14),
    );
    canvas.save();
    canvas.clipPath(heart);
    final level = size.height * (1 - t);
    // Back wave first (lighter, offset phase) for liquid depth.
    for (final (shift, alpha) in [(2.4, 0.45), (0.0, 1.0)]) {
      final wave = Path()..moveTo(0, level);
      for (var x = 0.0; x <= size.width; x += 4) {
        wave.lineTo(
            x,
            level +
                math.sin(x / 14 + t * 12 + shift) *
                    6 *
                    (1 - t).clamp(0.15, 1.0));
      }
      wave
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        wave,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFF6B9D).withValues(alpha: alpha),
              SpringColors.dangerRed.withValues(alpha: alpha),
            ],
          ).createShader(Offset.zero & size),
      );
    }
    // Rising bubbles inside the fill.
    if (t > 0.05) {
      for (var i = 0; i < 7; i++) {
        final bx = size.width * (0.22 + (i * 0.11) % 0.56);
        final rise = ((t * 1.6 + i * 0.23) % 1.0);
        final by = size.height - rise * size.height * t;
        if (by > level + 4) {
          canvas.drawCircle(Offset(bx, by), 1.6 + (i % 3),
              Paint()..color = Colors.white.withValues(alpha: 0.35));
        }
      }
    }
    // Gloss highlight on the upper-left lobe.
    canvas.drawOval(
      Rect.fromLTWH(size.width * 0.16, size.height * 0.10, size.width * 0.30,
          size.height * 0.20),
      Paint()..color = Colors.white.withValues(alpha: 0.28 * t),
    );
    canvas.restore();
    canvas.drawPath(
      heart,
      Paint()
        ..color = SpringColors.dangerRed
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_HeartPainter old) => old.t != t;
}

// ===========================================================================
// ===========================================================================
/// A card that morphs in place into its detail view.
class SharedMorphCard extends StatefulWidget {
  const SharedMorphCard({super.key});

  @override
  State<SharedMorphCard> createState() => _SharedMorphCardState();
}

class _SharedMorphCardState extends State<SharedMorphCard> {
  bool _open = false;

  void _toggle() {
    SpringHaptics.selection();
    setState(() => _open = !_open);
  }

  @override
  Widget build(BuildContext context) {
    return _A11yButton(
      label: 'Morning Trip, Route 4, Alex, 7:40 AM',
      selected: _open,
      value: _open ? 'Expanded' : 'Collapsed',
      hint: _open ? 'Tap to collapse' : 'Tap to expand',
      onTap: _toggle,
      child: PressScale(
      onTap: _toggle,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 560),
        curve: Curves.easeInOutCubicEmphasized,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: _open ? context.springFlood : null,
          color: _open ? null : context.springOpaqueCard,
          border: Border.all(
              color: context.springPrimary.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: context.springDeep.withValues(alpha: 0.24),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 560),
                  curve: Curves.easeOutCubic,
                  width: _open ? 74 : 54,
                  height: _open ? 74 : 54,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: _open
                        ? LinearGradient(colors: [
                            context.springAccent,
                            _fxLighten(context.springPrimary, 0.25),
                          ])
                        : context.springFlood,
                  ),
                  child: const Icon(Icons.directions_bus_rounded,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ROUTE 4',
                          style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.3,
                              fontWeight: FontWeight.w900,
                              color: _open
                                  ? Colors.white70
                                  : context.springDeep)),
                      AnimatedDefaultTextStyle(
                        duration: Duration(milliseconds: 400),
                        style: TextStyle(
                          fontSize: _open ? 25 : 18,
                          fontWeight: FontWeight.w900,
                          color: _open ? Colors.white : context.springInk,
                        ),
                        child: Text('Morning Trip'),
                      ),
                      Text('Alex · 7:40 AM',
                          style: TextStyle(
                              color: _open
                                  ? Colors.white70
                                  : context.springSubInk,
                              fontSize: 12)),
                    ],
                  ),
                ),
                Icon(_open ? Icons.close_rounded : Icons.chevron_right_rounded,
                    color: _open ? Colors.white : context.springSubInk),
              ],
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 500),
              sizeCurve: Curves.easeOutCubic,
              crossFadeState:
                  _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity, height: 0),
              secondChild: const Padding(
                padding: EdgeInsets.only(top: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your ride has left the school gate. Emma is in Seat 3 and home is two stops away. Live tracking is on.',
                      style: TextStyle(color: Colors.white, height: 1.5),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.play_circle_fill_rounded, color: Colors.white),
                        SizedBox(width: 8),
                        Text('View live',
                            style: TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Rubber-band overscroll with a staggered list cascade.
class OverscrollCascade extends StatefulWidget {
  const OverscrollCascade({super.key});

  @override
  State<OverscrollCascade> createState() => _OverscrollCascadeState();
}

class _OverscrollCascadeState extends State<OverscrollCascade> {
  double _pull = 0;
  int _shown = 0;
  static const _rows = [
    ('Design Tokens Updated', 'Typography & color scales', '+0ms'),
    ('Spring Physics Engine', 'Analytical harmonic solver', '+50ms'),
    ('Gesture Recognizers', 'Velocity & rubber-band math', '+100ms'),
    ('Shared Element Bounds', 'Zero-cut FLIP morphing', '+150ms'),
    ('Haptic Detent Ticks', 'Chapter snap feedback', '+200ms'),
    ('Reduced Motion Ready', 'Accessible fallback timing', '+250ms'),
  ];

  int _replayToken = 0;

  void _replay({bool feedback = false}) {
    if (feedback) SpringHaptics.selection();
    // Generation token: a second replay supersedes the first
    // instead of interleaving row reveals from both runs.
    final token = ++_replayToken;
    setState(() => _shown = 0);
    for (var i = 1; i <= _rows.length; i++) {
      Future.delayed(Duration(milliseconds: 50 * i), () {
        if (mounted && token == _replayToken) {
          setState(() => _shown = i);
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _replay());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onVerticalDragUpdate: (d) => setState(() {
            // Resistance grows as you pull: a real rubber band, not a
            // linear slide that slams into its limit.
            final resistance = 0.45 * (1 - _pull / 96).clamp(0.12, 1.0);
            _pull = (_pull + d.delta.dy * resistance).clamp(0.0, 64.0);
          }),
          onVerticalDragEnd: (_) => setState(() => _pull = 0),
          onVerticalDragCancel: () => setState(() => _pull = 0),
          child: AnimatedContainer(
            duration: _pull == 0
                ? _motionDuration(
                    context,
                    const Duration(milliseconds: 520),
                  )
                : Duration.zero,
            curve: Curves.easeOutBack,
            transform: Matrix4.translationValues(0, _pull, 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.springCard,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                  color: context.springPrimary.withValues(alpha: 0.20)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Activity Feed',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: context.springInk)),
                    ),
                    _A11yButton(
                      label: 'View again',
                      hint: 'Replays the activity cascade',
                      onTap: () => _replay(feedback: true),
                      child:                     PressScale(
                      onTap: _replay,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh_rounded,
                              size: 17, color: context.springDeep),
                          const SizedBox(width: 5),
                          Text('View again',
                              style: TextStyle(
                                  color: context.springDeep,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12)),
                        ],
                      ),
                    ),
),
                  ],
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _rows.length; i++)
                  AnimatedOpacity(
                    // Floor of 0.16: rows dim and slide on replay, they
                    // never blink out of existence.
                    opacity: i < _shown ? 1 : 0.16,
                    duration: const Duration(milliseconds: 380),
                    child: AnimatedSlide(
                      offset: i < _shown ? Offset.zero : const Offset(0.08, 0),
                      duration: Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 9),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: context.springSurface,
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                              color: context.springPrimary
                                  .withValues(alpha: 0.12)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: context.springFlood,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_rows[i].$1,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: context.springInk)),
                                  Text(_rows[i].$2,
                                      style: TextStyle(
                                          color: context.springSubInk,
                                          fontSize: 11)),
                                ],
                              ),
                            ),
                            Text(_rows[i].$3,
                                style: TextStyle(
                                    color: context.springDeep,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(height: 10),
        Text('Pull the card down and release — it springs back like a rubber band',
            style: TextStyle(color: context.springSubInk, fontSize: 12)),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A collapsing parallax hero header over a list.
class ParallaxHeader extends StatefulWidget {
  const ParallaxHeader({super.key});

  @override
  State<ParallaxHeader> createState() => _ParallaxHeaderState();
}

class _ParallaxHeaderState extends State<ParallaxHeader> {
  final ScrollController _scroll = ScrollController();
  double _offset = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (mounted) setState(() => _offset = _scroll.offset);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = (_offset / 150).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 300,
        color: context.springOpaqueCard,
        child: Stack(
          children: [
            Transform.translate(
              offset: Offset(0, -_offset * 0.38),
              child: Transform.scale(
                scale: 1 + t * 0.12,
                child: Container(
                  height: 190,
                  width: double.infinity,
                  decoration: BoxDecoration(gradient: context.springFlood),
                  child: Stack(
                    children: [
                      Positioned(
                        right: 26,
                        top: 22,
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [
                              _fxLighten(context.springAccent, 0.35),
                              context.springAccent,
                            ]),
                            boxShadow: [
                              BoxShadow(
                                color: context.springAccent
                                    .withValues(alpha: 0.55),
                                blurRadius: 26,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Bottom scrim keeps the hero title readable over
                      // any palette, light or dark.
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.34),
                              ],
                              stops: const [0.45, 1],
                            ),
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 20,
                        bottom: 42,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('EXPEDITION',
                                style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10,
                                    letterSpacing: 1.6,
                                    fontWeight: FontWeight.w900)),
                            Text('Midnight Alps',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (t > 0.05)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 190 - _offset * 0.38,
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: t * (_isLite(context) ? 3 : 7),
                    sigmaY: t * (_isLite(context) ? 3 : 7),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ListView(
              controller: _scroll,
              padding: const EdgeInsets.only(top: 168),
              children: [
                Container(
                  decoration: BoxDecoration(
color: context.springCard,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('High-Altitude Ridge Trail',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: context.springInk)),
                      SizedBox(height: 6),
                      Text(
                        'Scrolling the body at 1.0× while translating the hero at 0.38× creates natural optical depth.',
                        style: TextStyle(
                            color: context.springSubInk, height: 1.45),
                      ),
                      SizedBox(height: 16),
                      _StatLine('Elevation Gain', '1,420 m'),
                      _StatLine('Camp Summit', '2,410 m'),
                      _StatLine('Trail Distance', '18.4 km'),
                      SizedBox(height: 30),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
              child: Text(label,
                  style: TextStyle(color: context.springSubInk))),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w900, color: context.springDeep)),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A board of 56 looping micro-animations in seven rows.
class MicroBoard56 extends StatefulWidget {
  const MicroBoard56({super.key});

  @override
  State<MicroBoard56> createState() => _MicroBoard56State();
}

class _MicroBoard56State extends State<MicroBoard56>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  static const _rows = [
    'LOADERS', 'DOTS', 'PULSE', 'CONTROLS', 'PROGRESS', 'TIME', 'ICONS',
  ];
  static const _icons = [
    Icons.favorite_rounded, Icons.star_rounded, Icons.bookmark_rounded,
    Icons.notifications_rounded, Icons.search_rounded, Icons.home_rounded,
    Icons.settings_rounded, Icons.share_rounded,
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: '56 micro animations',
      value: 'Loops for your next UI',
      child: Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: BoxDecoration(
        // Deep palette stage in both themes. (This used to be the ink
        // colour, which flips to white in dark mode and hid the board.)
        gradient: _fxStage(context),
        borderRadius: BorderRadius.circular(30),
        border: _fxStageRim(context),
        boxShadow: [
          BoxShadow(
            color: context.springDeep.withValues(alpha: 0.30),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('56 micro animations',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900)),
            const Text('LOOPS FOR YOUR NEXT UI',
                style: TextStyle(
                    color: Colors.white54,
                    fontSize: 9,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            for (var r = 0; r < _rows.length; r++) ...[
              Text(_rows[r],
                  style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 8,
                      letterSpacing: 1.8,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Row(
                children: [
                  for (var i = 0; i < 8; i++)
                    Expanded(child: _cell(r, i)),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    ),
);
  }

  Widget _cell(int row, int i) {
    final t = (_c.value + i * 0.11 + row * 0.05) % 1.0;
    final pulse = 0.72 + 0.28 * math.sin(t * math.pi * 2).abs();
    Widget glyph;
    switch (row) {
      case 0: // LOADERS
        glyph = Transform.rotate(
          angle: t * math.pi * 2,
          child: SizedBox(
            width: 21,
            height: 21,
            child: CustomPaint(
                painter: _ArcPainter(0.3 + (i % 4) * 0.16,
                    width: 2.6,
                    primary: _fxLighten(context.springPrimary, 0.30),
                    deep: context.springAccent)),
          ),
        );
      case 1: // DOTS
        glyph = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var d = 0; d < 3; d++)
              Container(
                width: 4.5,
                height: 4.5,
                margin: const EdgeInsets.symmetric(horizontal: 1.4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(
                      alpha: 0.35 +
                          0.65 *
                              math
                                  .sin((t - d * 0.16) * math.pi * 2)
                                  .abs()),
                ),
              ),
          ],
        );
      case 2: // PULSE
        glyph = Container(
          width: 9 + t * 15,
          height: 9 + t * 15,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
                color: Colors.white.withValues(alpha: (1 - t) * 0.9),
                width: 1.8),
          ),
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: Colors.white),
            ),
          ),
        );
      case 3: // CONTROLS
        glyph = i.isEven
            ? Container(
                width: 27,
                height: 16,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: Colors.white.withValues(alpha: 0.22),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutBack,
                  alignment:
                      t < 0.5 ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
color: Colors.white, shape: BoxShape.circle),
                  ),
                ),
              )
            : Icon(
                i % 4 == 1
                    ? Icons.check_box_rounded
                    : Icons.radio_button_checked_rounded,
                color: Colors.white.withValues(alpha: pulse),
                size: 19,
              );
      case 4: // PROGRESS
        glyph = i.isEven
            ? Container(
                width: 27,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: t,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        _fxLighten(context.springPrimary, 0.25),
                        context.springAccent,
                      ]),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              )
            : SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  value: t,
                  strokeWidth: 2.6,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              );
      case 5: // TIME
        glyph = Transform.rotate(
          angle: t * math.pi * 2,
          child: Icon(
            i.isEven ? Icons.schedule_rounded : Icons.hourglass_top_rounded,
            color: Colors.white.withValues(alpha: pulse),
            size: 19,
          ),
        );
      default: // ICONS
        glyph = Transform.scale(
          scale: pulse,
          child: Icon(_icons[i],
              color: Colors.white.withValues(alpha: 0.55 + pulse * 0.45),
              size: 19),
        );
    }
    return Container(
      height: 37,
      margin: const EdgeInsets.symmetric(horizontal: 2.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Center(child: glyph),
    );
  }
}

/// A card with drifting aurora colour blobs under frost.
class AuroraMeshCard extends StatefulWidget {
  const AuroraMeshCard({super.key});

  @override
  State<AuroraMeshCard> createState() => _AuroraMeshCardState();
}

class _AuroraMeshCardState extends State<AuroraMeshCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: 'Aurora Premium Pass',
      value: 'A living, colour-shifting card surface',
      child: ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: SizedBox(
        height: 210,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value * math.pi * 2;
            return Stack(
              children: [
                Container(
                    decoration: BoxDecoration(gradient: _fxStage(context))),
                _blob(Alignment(math.sin(t) * 0.85, math.cos(t * 0.8) * 0.7),
                    context.springPrimary, 230),
                _blob(
                    Alignment(math.cos(t * 0.7) * 0.9, math.sin(t * 0.9) * 0.75),
                    _fxLighten(context.springDeep, 0.38),
                    200),
                _blob(
                    Alignment(math.sin(t * 0.6 + 2) * 0.8,
                        math.cos(t * 0.75 + 1) * 0.8),
                    context.springAccent.withValues(alpha: 0.85),
                    150),
                BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: _isLite(context) ? 18 : 46,
                    sigmaY: _isLite(context) ? 18 : 46,
                  ),
                  child: Container(color: Colors.white.withValues(alpha: 0.06)),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text('AURORA',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              letterSpacing: 2.4,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              shadows: const [
                                Shadow(color: Colors.black38, blurRadius: 8)
                              ])),
                      const SizedBox(height: 7),
                      const Text('Premium Pass',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 29,
                              fontWeight: FontWeight.w900,
                              shadows: [
                                Shadow(color: Colors.black38, blurRadius: 10)
                              ])),
                      Text('A living, colour-shifting card surface',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              shadows: const [
                                Shadow(color: Colors.black38, blurRadius: 8)
                              ])),
                    ],
                  ),
                ),
                // Inner rim light.
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28)),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
);
  }

  Widget _blob(Alignment alignment, Color color, double size) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}

/// A holographic card that tilts in 3D with a moving shine.
class HoloTiltCard extends StatefulWidget {
  const HoloTiltCard({super.key});

  @override
  State<HoloTiltCard> createState() => _HoloTiltCardState();
}

class _HoloTiltCardState extends State<HoloTiltCard> {
  Offset _tilt = Offset.zero;

  void _nudge(double delta) {
    SpringHaptics.selection();
    setState(() {
      _tilt = Offset(
        (_tilt.dx + delta).clamp(-0.42, 0.42),
        _tilt.dy,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return _A11yAdjustable(
      label: 'Spring UI card, Emma, Route 4, Seat 3',
      value: 'Tilt ${(_tilt.dx * 100).round()} percent',
      hint: 'Drag to tilt the card',
      onIncrease: () => _nudge(0.12),
      onDecrease: () => _nudge(-0.12),
      child: GestureDetector(
      onPanUpdate: (d) => setState(() {
        _tilt = Offset(
          (_tilt.dx + d.delta.dx / 160).clamp(-0.42, 0.42),
          (_tilt.dy + d.delta.dy / 160).clamp(-0.42, 0.42),
        );
      }),
      onPanEnd: (_) => setState(() => _tilt = Offset.zero),
      onPanCancel: () => setState(() => _tilt = Offset.zero),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutBack,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0016)
          ..rotateX(-_tilt.dy)
          ..rotateY(_tilt.dx),
        transformAlignment: Alignment.center,
        height: 205,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            begin: Alignment(-1 + _tilt.dx * 2.2, -1),
            end: Alignment(1 + _tilt.dx * 2.2, 1),
            colors: [
              _fxDarken(context.springDeep, 0.38),
              context.springDeep,
              context.springPrimary,
              _fxLighten(context.springPrimary, 0.32),
              context.springAccent,
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
          boxShadow: [
            BoxShadow(
              color: context.springDeep.withValues(alpha: 0.45),
              blurRadius: 34,
              offset: Offset(_tilt.dx * 44, 18),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: LinearGradient(
                    begin: Alignment(-1 + _tilt.dx * 3, -1),
                    end: Alignment(0.2 + _tilt.dx * 3, 1),
                    colors: [
                      Colors.white.withValues(alpha: 0.38),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shield_rounded, color: Colors.white, size: 30),
                      SizedBox(width: 10),
                      Text('Spring UI',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900)),
                      Spacer(),
                      Icon(Icons.wifi_rounded, color: Colors.white70),
                    ],
                  ),
                  Spacer(),
                  Text('• • • •  2451',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w800)),
                  SizedBox(height: 7),
                  Text('EMMA · ROUTE 4 · SEAT 3',
                      style: TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
);
  }
}

/// A circular liquid wave fill with a percentage label.
class LiquidWaveRing extends StatefulWidget {
  const LiquidWaveRing({super.key});

  @override
  State<LiquidWaveRing> createState() => _LiquidWaveRingState();
}

class _LiquidWaveRingState extends State<LiquidWaveRing>
    with TickerProviderStateMixin {
  double _value = 0.68;
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _A11ySummary(
          label: 'Trips left',
          value: '${(_value * 100).round()} percent',
          child:         AnimatedBuilder(
          animation: _wave,
          builder: (context, _) => SizedBox(
            width: 190,
            height: 190,
            child: RepaintBoundary(
child: CustomPaint(
              painter: _WaveRingPainter(_value, _wave.value,
                  primary: context.springPrimary,
                  deep: context.springDeep,
                  surface: context.springIsDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : _fxLighten(context.springPrimary, 0.88)),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${(_value * 100).round()}%',
                        style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                            color: _value > 0.62
                                ? Colors.white
                                : context.springInk,
                            shadows: _value > 0.62
                                ? const [
                                    Shadow(
                                        color: Colors.black26, blurRadius: 6)
                                  ]
                                : null)),
                    Text('TRIPS LEFT',
                        style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w900,
                            color: context.springSubInk)),
                  ],
                ),
              ),
            )
),
          ),
        ),
),
        const SizedBox(height: 16),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: context.springPrimary,
            inactiveTrackColor:
                context.springPrimary.withValues(alpha: 0.20),
            thumbColor: context.springDeep,
            overlayColor: context.springPrimary.withValues(alpha: 0.16),
          ),
          child: Slider(
            value: _value,
            semanticFormatterCallback: (v) =>
                '${(v * 100).round()} percent trips left',
            onChanged: (v) => setState(() => _value = v),
          ),
        ),
      ],
    );
  }
}

class _WaveRingPainter extends CustomPainter {
  _WaveRingPainter(this.value, this.phase,
      {this.primary = SpringColors.primary,
      this.deep = SpringColors.deep,
      this.surface = SpringColors.surface});

  final double value;
  final double phase;
  final Color primary;
  final Color deep;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    final circle = Path()
      ..addOval(Rect.fromCircle(center: centre, radius: radius));
    canvas.drawPath(circle, Paint()..color = surface);
    canvas.save();
    canvas.clipPath(circle);
    for (final (alpha, shift, amp) in [(0.35, 0.0, 7.0), (0.9, 2.2, 5.0)]) {
      final level = size.height * (1 - value);
      final path = Path()..moveTo(0, level);
      for (var x = 0.0; x <= size.width; x += 4) {
        path.lineTo(
            x,
            level +
                math.sin(x / 22 + phase * math.pi * 2 + shift) * amp);
      }
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _fxLighten(primary, 0.14).withValues(alpha: alpha),
              deep.withValues(alpha: alpha),
            ],
          ).createShader(Offset.zero & size),
      );
    }
    // Bubbles drifting up through the liquid.
    for (var i = 0; i < 9; i++) {
      final bx = size.width * (0.24 + (i * 0.083) % 0.52);
      final rise = (phase * (0.55 + (i % 3) * 0.18) + i * 0.17) % 1.0;
      final by = size.height - rise * size.height * value;
      if (by > size.height * (1 - value) + 6) {
        canvas.drawCircle(Offset(bx, by), 1.8 + (i % 3) * 1.1,
            Paint()..color = Colors.white.withValues(alpha: 0.30));
      }
    }
    canvas.restore();
    // Progress arc around the rim, accent-tipped.
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..color = primary.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: radius),
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_WaveRingPainter old) =>
      old.value != value ||
      old.phase != phase ||
      old.primary != primary ||
      old.deep != deep ||
      old.surface != surface;
}

/// A particle field that flees from your finger.
class ParticleField extends StatefulWidget {
  const ParticleField({super.key});

  @override
  State<ParticleField> createState() => _ParticleFieldState();
}

class _ParticleFieldState extends State<ParticleField>
    with SingleTickerProviderStateMixin {
  Offset? _touch;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _pulse() {
    SpringHaptics.light();
    setState(() => _touch = const Offset(160, 110));
    Future<void>.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _touch = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return _A11yButton(
      label: 'Particle field',
      hint: 'Drag to push the particles away',
      onTap: _pulse,
      child: GestureDetector(
      onPanDown: (d) => setState(() => _touch = d.localPosition),
      onPanUpdate: (d) => setState(() => _touch = d.localPosition),
      onPanEnd: (_) => setState(() => _touch = null),
      onPanCancel: () => setState(() => _touch = null),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: 220,
          decoration: BoxDecoration(
            gradient: _fxStage(context),
            border: _fxStageRim(context),
          ),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => RepaintBoundary(
child: CustomPaint(
              painter: _ParticlePainter(
                _c.value,
                _touch,
                primary: _fxLighten(context.springPrimary, 0.22),
                accent: context.springAccent,
                count: _isLite(context) ? 36 : 90,
              ),
              child: const Center(
                child: Text('Drag to tilt',
                    style: TextStyle(
                        color: Colors.white54, fontWeight: FontWeight.w800)),
              ),
            )
),
          ),
        ),
      ),
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter(this.t, this.touch,
      {this.primary = SpringColors.primary,
      this.accent = SpringColors.accent,
      this.count = 90});

  final double t;
  final Offset? touch;
  final Color primary;
  final Color accent;

  /// Particle count; lite quality passes fewer.
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final points = <Offset>[];
    for (var i = 0; i < count; i++) {
      final seed = i * 37.7;
      var x = (seed * 13 % size.width) +
          math.sin(t * math.pi * 2 + seed) * 9;
      var y = (seed * 7 % size.height) +
          math.cos(t * math.pi * 2 + seed * 1.3) * 9;
      if (touch != null) {
        final d = Offset(x, y) - touch!;
        final dist = d.distance;
        if (dist < 92 && dist > 0.1) {
          final push = (92 - dist) / 92 * 52;
          x += d.dx / dist * push;
          y += d.dy / dist * push;
        }
      }
      points.add(Offset(x, y));
    }
    if (touch != null) {
      // Glow pool under the finger so the repulsion has a visible source.
      canvas.drawCircle(
        touch!,
        92,
        Paint()
          ..shader = RadialGradient(colors: [
            accent.withValues(alpha: 0.20),
            accent.withValues(alpha: 0),
          ]).createShader(Rect.fromCircle(center: touch!, radius: 92)),
      );
    }
    final line = Paint()
      ..color = primary.withValues(alpha: 0.26)
      ..strokeWidth = 1;
    for (var i = 0; i < points.length; i++) {
      for (var j = i + 1; j < points.length; j++) {
        if ((points[i] - points[j]).distance < 54) {
          canvas.drawLine(points[i], points[j], line);
        }
      }
    }
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(
        points[i],
        i % 9 == 0 ? 3.4 : 2,
        Paint()
          ..color = i % 9 == 0
              ? accent
              : Colors.white.withValues(alpha: 0.88),
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) =>
      old.t != t ||
      old.touch != touch ||
      old.primary != primary ||
      old.accent != accent ||
      old.count != count;
}

/// A draggable stacked card deck with fly-off dismissal.
class StackedCardDeck extends StatefulWidget {
  const StackedCardDeck({super.key});

  @override
  State<StackedCardDeck> createState() => _StackedCardDeckState();
}

class _StackedCardDeckState extends State<StackedCardDeck> {
  int _top = 0;
  Offset _drag = Offset.zero;
  static const _cards = [
    ('Route 4', 'Emma · Seat 3', Icons.directions_bus_rounded),
    ('Route 7', 'Noah · Seat 2', Icons.route_rounded),
    ('Route 2', 'Liam · Seat 5', Icons.location_on_rounded),
  ];

  void _next() {
    SpringHaptics.selection();
    setState(() {
      _top = (_top + 1) % _cards.length;
      _drag = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _A11yButton(
      label: _cards[_top].$1,
      value: _cards[_top].$2,
      hint: 'Drag sideways or tap for the next card',
      onTap: _next,
      child: SizedBox(
      height: 235,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var depth = 2; depth >= 0; depth--)
            Builder(
              builder: (context) {
                final card = _cards[(_top + depth) % _cards.length];
                final isTop = depth == 0;
                return AnimatedContainer(
                  duration: isTop && _drag != Offset.zero
                      ? Duration.zero
                      : const Duration(milliseconds: 520),
                  curve: Curves.easeOutBack,
                  transform: Matrix4.identity()
                    ..translate(
                        isTop ? _drag.dx : 0.0, depth * 13.0 + (isTop ? _drag.dy : 0))
                    ..rotateZ(isTop ? _drag.dx / 900 : (depth - 1) * 0.035),
                  transformAlignment: Alignment.center,
                  width: 300 - depth * 18,
                  height: 190,
                  child: GestureDetector(
                    onPanUpdate: isTop
                        ? (d) => setState(() => _drag += d.delta)
                        : null,
                    onPanCancel: isTop
                        ? () => setState(() => _drag = Offset.zero)
                        : null,
                    onPanEnd: isTop
                        ? (_) {
                            if (_drag.dx.abs() > 105) {
                              SpringHaptics.selection();
                              setState(() => _top =
                                  (_top + 1) % _cards.length);
                            }
                            setState(() => _drag = Offset.zero);
                          }
                        : null,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        // Depth cards darken toward the stage colour
                        // instead of fading translucent.
                        gradient: depth == 0
                            ? context.springFlood
                            : LinearGradient(colors: [
                                _fxDarken(context.springPrimary, depth * 0.20),
                                _fxDarken(context.springDeep, depth * 0.20),
                              ]),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28)),
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep.withValues(alpha: 0.32),
                            blurRadius: 28,
                            offset: const Offset(0, 15),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(card.$3, color: Colors.white, size: 38),
                          const Spacer(),
                          Text(card.$1,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w900)),
                          Text(card.$2,
                              style: const TextStyle(color: Colors.white70)),
                          const SizedBox(height: 8),
                          const Text('← drag →',
                              style: TextStyle(
                                  color: Colors.white54, fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      ),
    );
  }
}

/// Text that scrambles through glyphs into the next word.
class TextScramble extends StatefulWidget {
  const TextScramble({super.key});

  @override
  State<TextScramble> createState() => _TextScrambleState();
}

class _TextScrambleState extends State<TextScramble> {
  static const _words = ['SPRING UI', 'SAFE RIDE', 'LIVE TRACK', 'ON TIME'];
  static const _chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ#%&@';
  int _word = 0;
  String _shown = _words[0];
  int _locked = _words[0].length;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scramble();
  }

  void _scramble() {
    final target = _words[_word];
    var frame = 0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 42), (timer) {
      frame++;
      final locked = (frame / 3).floor();
      final buffer = StringBuffer();
      for (var i = 0; i < target.length; i++) {
        if (target[i] == ' ' || i < locked) {
          buffer.write(target[i]);
        } else {
          buffer.write(_chars[(frame * 7 + i * 13) % _chars.length]);
        }
      }
      if (mounted) {
        setState(() {
          _shown = buffer.toString();
          _locked = locked.clamp(0, target.length);
        });
      }
      if (locked >= target.length) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _next() {
    SpringHaptics.selection();
    setState(() => _word = (_word + 1) % _words.length);
    _scramble();
  }

  @override
  Widget build(BuildContext context) {
    return _A11yButton(
      label: _words[_word],
      hint: 'Tap to scramble to the next word',
      onTap: _next,
      child: PressScale(
      onTap: _next,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 34),
        decoration: BoxDecoration(
          gradient: _fxStage(context),
          borderRadius: BorderRadius.circular(30),
          border: _fxStageRim(context),
          boxShadow: [
            BoxShadow(
              color: context.springDeep.withValues(alpha: 0.28),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            // Locked letters settle white; still-scrambling glyphs glow
            // in the palette accent, so progress is visible at a glance.
            RichText(
              text: TextSpan(
                style: const TextStyle(
                    fontSize: 34,
                    letterSpacing: 4,
                    fontWeight: FontWeight.w900),
                children: [
                  TextSpan(
                      text: _shown.substring(0, _locked.clamp(0, _shown.length)),
                      style: const TextStyle(color: Colors.white)),
                  TextSpan(
                      text: _shown.substring(_locked.clamp(0, _shown.length)),
                      style: TextStyle(color: context.springAccent)),
                ],
              ),
            ),
            const SizedBox(height: 9),
            const Text('Tap to scramble the word',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
      ),
    );
  }
}

/// A card with a rotating gradient beam around its border.
class GradientBeamCard extends StatefulWidget {
  const GradientBeamCard({super.key});

  @override
  State<GradientBeamCard> createState() => _GradientBeamCardState();
}

class _GradientBeamCardState extends State<GradientBeamCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: 'Smart route suggestion',
      value: 'Traffic is light today, you will arrive 6 minutes early',
      child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        padding: const EdgeInsets.all(2.4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: SweepGradient(
            startAngle: _c.value * math.pi * 2,
            endAngle: _c.value * math.pi * 2 + math.pi * 2,
            colors: [
              context.springPrimary,
              context.springAccent,
              _fxLighten(context.springDeep, 0.30),
              context.springPrimary,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: context.springPrimary.withValues(alpha: 0.30),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            // Opaque core: the beam must not bleed through the card face.
            color: context.springOpaqueCard,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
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
                child: Icon(Icons.auto_awesome_rounded,
                    color: context.springAccent, size: 27),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Smart route suggestion',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: context.springInk)),
                    Text('Traffic is light today — you will arrive 6 minutes early',
                        style: TextStyle(color: context.springSubInk)),
                  ],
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

/// An infinite scrolling marquee ticker.
class MarqueeTicker extends StatefulWidget {
  const MarqueeTicker({super.key});

  @override
  State<MarqueeTicker> createState() => _MarqueeTickerState();
}

class _MarqueeTickerState extends State<MarqueeTicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  static const _items = [
    '✦ PREMIUM UI',
    '✦ SMOOTH ANIMATION',
    '✦ LIQUID GLASS',
    '✦ SPRING PHYSICS',
    '✦ HAPTIC FEEDBACK',
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: 'Liquid glass, spring physics, haptic feedback',
      child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          gradient: _fxStage(context),
          border: _fxStageRim(context),
        ),
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) => OverflowBox(
                maxWidth: double.infinity,
                alignment: Alignment.centerLeft,
                child: Transform.translate(
                  offset: Offset(-_c.value * 620, 0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var repeat = 0; repeat < 3; repeat++)
                        for (final item in _items)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 17),
                            child: RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w900),
                                children: [
                                  TextSpan(
                                      text: '✦ ',
                                      style:
                                          TextStyle(color: context.springAccent)),
                                  TextSpan(text: item.substring(2)),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
            // Edge fades: items melt into the stage instead of being
            // guillotined at the card edge.
            for (final left in [true, false])
              Positioned(
                left: left ? 0 : null,
                right: left ? null : 0,
                top: 0,
                bottom: 0,
                width: 44,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: left
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        end: left
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        colors: [
                          context.springPalette.shades.first,
                          context.springPalette.shades.first
                              .withValues(alpha: 0),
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
);
  }
}

/// Avatars orbiting a centre on two rings.
class OrbitAvatars extends StatefulWidget {
  const OrbitAvatars({super.key});

  @override
  State<OrbitAvatars> createState() => _OrbitAvatarsState();
}

class _OrbitAvatarsState extends State<OrbitAvatars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat();

  static const _people = ['🧒', '👧', '👦', '👩', '👨', '🧕'];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: 'Avatars orbiting a centre on two rings',
      child: SizedBox(
      height: 255,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final angle = _c.value * math.pi * 2;
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 205,
                height: 205,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.springPrimary.withValues(alpha: 0.38),
                    width: 1.6,
                  ),
                ),
              ),
              Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.springAccent.withValues(alpha: 0.60),
                    width: 1.6,
                  ),
                ),
              ),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: context.springFlood,
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.55), width: 1.6),
                  boxShadow: [
                    BoxShadow(
                      color: context.springDeep.withValues(alpha: 0.38),
                      blurRadius: 20,
                      offset: const Offset(0, 9),
                    ),
                  ],
                ),
                child: const Icon(Icons.groups_rounded,
                    color: Colors.white, size: 36),
              ),
              for (var i = 0; i < _people.length; i++)
                Builder(builder: (context) {
                  final a = angle + i * math.pi / 3;
                  // Depth cue: avatars at the front of their orbit are
                  // larger and solid, at the back smaller and softer
                  // (never below 0.62 opacity — nobody vanishes).
                  final depth = 0.5 + 0.5 * math.sin(a);
                  return Transform.translate(
                    offset: Offset(
                      math.cos(a) * (i.isEven ? 102 : 64),
                      math.sin(a) * (i.isEven ? 102 : 64),
                    ),
                    child: Opacity(
                      opacity: 0.62 + 0.38 * depth,
                      child: Transform.scale(
                        scale: 0.86 + 0.20 * depth,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.springOpaqueCard,
                            border: Border.all(
                                color: (i.isEven
                                        ? context.springPrimary
                                        : context.springAccent)
                                    .withValues(alpha: 0.55),
                                width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: context.springDeep
                                    .withValues(alpha: 0.20),
                                blurRadius: 14,
                                offset: const Offset(0, 7),
                              ),
                            ],
                          ),
                          child: Center(
                              child: Text(_people[i],
                                  style: const TextStyle(fontSize: 24))),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    ),
);
  }
}

/// A surface that ripples from every tap point.
class RippleTapSurface extends StatefulWidget {
  const RippleTapSurface({super.key});

  @override
  State<RippleTapSurface> createState() => _RippleTapSurfaceState();
}

class _RippleTapSurfaceState extends State<RippleTapSurface>
    with TickerProviderStateMixin {
  final List<(Offset, AnimationController)> _ripples = [];

  void _tap(TapDownDetails details) => _spawn(details.localPosition);

  void _spawn(Offset position) {
    SpringHaptics.light();
    // Cap concurrent ripples: rapid taps must not pile up
    // controllers faster than they can finish.
    while (_ripples.length >= 6) {
      final oldest = _ripples.removeAt(0);
      oldest.$2.dispose();
    }
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    setState(() => _ripples.add((position, controller)));
    controller.forward().whenComplete(() {
      controller.dispose();
      if (mounted) {
        setState(() => _ripples.removeWhere((r) => r.$2 == controller));
      }
    });
  }

  @override
  void dispose() {
    for (final ripple in _ripples) {
      ripple.$2.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11yButton(
      label: 'Tap anywhere',
      hint: 'Tap to send a ripple from that point',
      onTap: () => _spawn(const Offset(160, 107)),
      child: GestureDetector(
      onTapDown: _tap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: 215,
          decoration: BoxDecoration(
            gradient: context.springFlood,
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: Stack(
            children: [
              for (final ripple in _ripples)
                AnimatedBuilder(
                  animation: ripple.$2,
                  builder: (context, _) {
                    // Ease-out expansion: fast birth, gentle arrival.
                    final t = Curves.easeOutCubic.transform(ripple.$2.value);
                    return Stack(
                      children: [
                        for (final (scale, alpha, width) in [
                          (1.0, 0.75, 2.4),
                          (0.62, 0.45, 1.6),
                        ])
                          Positioned(
                            left: ripple.$1.dx - 150 * t * scale,
                            top: ripple.$1.dy - 150 * t * scale,
                            child: Container(
                              width: 300 * t * scale,
                              height: 300 * t * scale,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white
                                      .withValues(alpha: (1 - t) * alpha),
                                  width: width,
                                ),
                                color: scale == 1.0
                                    ? Colors.white
                                        .withValues(alpha: (1 - t) * 0.13)
                                    : context.springAccent
                                        .withValues(alpha: (1 - t) * 0.16),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.waves_rounded, color: Colors.white, size: 42),
                    SizedBox(height: 10),
                    Text('Tap anywhere',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900)),
                  ],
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

/// A warp-speed starfield painted with streaking stars.
class StarfieldWarp extends StatefulWidget {
  const StarfieldWarp({super.key});

  @override
  State<StarfieldWarp> createState() => _StarfieldWarpState();
}

class _StarfieldWarpState extends State<StarfieldWarp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: 'Warp-speed starfield',
      child: ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 225,
        decoration: BoxDecoration(gradient: _fxStage(context)),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => RepaintBoundary(
child: CustomPaint(
            painter: _StarfieldPainter(
              _c.value,
              primary: _fxLighten(context.springPrimary, 0.35),
              accent: context.springAccent,
              count: _isLite(context) ? 55 : 130,
            ),
            child: const Center(
              child: Text('WARP',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      letterSpacing: 9,
                      fontWeight: FontWeight.w900,
                      shadows: [
                        Shadow(color: Colors.black54, blurRadius: 14)
                      ])),
            ),
          )
),
        ),
      ),
    ),
);
  }
}

class _StarfieldPainter extends CustomPainter {
  _StarfieldPainter(this.t,
      {this.primary = SpringColors.primary,
      this.accent = SpringColors.accent,
      this.count = 130});

  final double t;
  final Color primary;
  final Color accent;

  /// Star count; lite quality passes fewer.
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < count; i++) {
      final seed = i * 47.3;
      final angle = seed % (math.pi * 2);
      final depth = (seed % 1 + t) % 1;
      final radius = depth * depth * size.width * 0.62;
      final point =
          centre + Offset(math.cos(angle) * radius, math.sin(angle) * radius * 0.62);
      final tail = centre +
          Offset(math.cos(angle) * radius * 0.82,
              math.sin(angle) * radius * 0.62 * 0.82);
      // Most stars white, every seventh palette-tinted, every
      // thirteenth accent — depth colour without a rainbow.
      final tint = i % 13 == 0
          ? accent
          : (i % 7 == 0 ? primary : Colors.white);
      canvas.drawLine(
        tail,
        point,
        Paint()
          ..color = tint.withValues(alpha: 0.15 + depth * 0.85)
          ..strokeWidth = 0.8 + depth * 2.2
          ..strokeCap = StrokeCap.round,
      );
      if (depth > 0.82) {
        canvas.drawCircle(point, 1.6 + depth,
            Paint()..color = tint.withValues(alpha: 0.35));
      }
    }
    // Vignette so the warp tunnel has edges.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          radius: 1.05,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.38)],
          stops: const [0.62, 1],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_StarfieldPainter old) =>
      old.t != t ||
      old.primary != primary ||
      old.accent != accent ||
      old.count != count;
}

/// A card lit by a spotlight that follows your finger.
class SpotlightCard extends StatefulWidget {
  const SpotlightCard({super.key});

  @override
  State<SpotlightCard> createState() => _SpotlightCardState();
}

class _SpotlightCardState extends State<SpotlightCard> {
  Offset _spot = const Offset(0.5, 0.5);
  Offset _target = const Offset(0.5, 0.5);

  void _nudge(double delta) {
    SpringHaptics.selection();
    setState(() {
      _target = Offset(
        (_target.dx + delta).clamp(0.0, 1.0),
        _target.dy,
      );
      _spot = Offset.lerp(_spot, _target, 0.6)!;
    });
  }

  void _settle() {
    setState(() {
      _target = const Offset(0.5, 0.5);
      _spot = Offset.lerp(_spot, _target, 0.6)!;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _A11yAdjustable(
      label: 'Spotlight',
      value: 'Light at ${(_spot.dx * 100).round()} percent across',
      hint: 'Drag and the light follows your finger',
      onIncrease: () => _nudge(0.15),
      onDecrease: () => _nudge(-0.15),
      child: LayoutBuilder(
      builder: (context, constraints) => GestureDetector(
        onPanUpdate: (d) => setState(() {
          _target = Offset(
            constraints.maxWidth <= 0
                ? 0.5
                : (d.localPosition.dx / constraints.maxWidth)
                    .clamp(0.0, 1.0),
            (d.localPosition.dy / 215).clamp(0.0, 1.0),
          );
          // The light chases the finger with a little lag, like a real
          // torch, instead of teleporting with it.
          _spot = Offset.lerp(_spot, _target, 0.45)!;
        }),
        onPanEnd: (_) => _settle(),
        onPanCancel: _settle,
        child: Container(
          height: 215,
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            // NOTE: no `color:` beside `gradient:` — BoxDecoration
            // asserts against providing both.
            gradient: RadialGradient(
              center: Alignment(_spot.dx * 2 - 1, _spot.dy * 2 - 1),
              radius: 0.95,
              colors: [
                _fxLighten(context.springPrimary, 0.12),
                context.springPalette.shades.first,
              ],
              stops: const [0, 0.85],
            ),
            border: _fxStageRim(context),
            boxShadow: [
              BoxShadow(
                color: context.springDeep.withValues(alpha: 0.30),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(Icons.flashlight_on_rounded,
                  color: context.springAccent, size: 36),
              const SizedBox(height: 13),
              const Text('Spotlight',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.w900)),
              Text('The light follows your finger',
                  style:
                      TextStyle(color: Colors.white.withValues(alpha: 0.85))),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// A rotating multi-arm fractal spiral.
class FractalSpiral extends StatefulWidget {
  const FractalSpiral({super.key});

  @override
  State<FractalSpiral> createState() => _FractalSpiralState();
}

class _FractalSpiralState extends State<FractalSpiral>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: 'Rotating fractal spiral',
      child: Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => SizedBox(
          width: 235,
          height: 235,
          child: RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
              painter: _SpiralPainter(
                _c.value,
                primary: context.springPrimary,
                deep: context.springDeep,
                accent: context.springAccent,
                steps: _isLite(context) ? 45 : 90,
              ))
),
),
        ),
      ),
        ),
    ),
);
  }
}

class _SpiralPainter extends CustomPainter {
  _SpiralPainter(this.t,
      {this.primary = SpringColors.primary,
      this.deep = SpringColors.deep,
      this.accent = SpringColors.accent,
      this.steps = 90});

  /// Points per arm; lite quality passes fewer.
  final int steps;

  final double t;
  final Color primary;
  final Color deep;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    for (var arm = 0; arm < 6; arm++) {
      final path = Path();
      for (var i = 0; i <= steps; i++) {
        final p = i / steps;
        final angle = arm * math.pi / 3 + p * math.pi * 3.4 + t * math.pi * 2;
        final radius = p * size.width * 0.46;
        final point = centre +
            Offset(math.cos(angle) * radius, math.sin(angle) * radius);
        i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
      }
      final colour = [primary, accent, _fxLighten(deep, 0.30)][arm % 3];
      // Glow pass, then the crisp arm on top.
      canvas.drawPath(
        path,
        Paint()
          ..color = colour.withValues(alpha: 0.20)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = colour.withValues(alpha: 0.92)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
      // Bright tip bead at each arm's end.
      final tipAngle = arm * math.pi / 3 + math.pi * 3.4 + t * math.pi * 2;
      canvas.drawCircle(
        centre +
            Offset(math.cos(tipAngle) * size.width * 0.46,
                math.sin(tipAngle) * size.width * 0.46),
        3.2,
        Paint()..color = colour,
      );
    }
    canvas.drawCircle(centre, 12, Paint()..color = primary.withValues(alpha: 0.25));
    canvas.drawCircle(centre, 8, Paint()..color = deep);
    canvas.drawCircle(centre, 3.2, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_SpiralPainter old) =>
      old.t != t ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent ||
      old.steps != steps;
}

/// A scrubbable voice waveform with play and pause.
class VoiceWaveform extends StatefulWidget {
  const VoiceWaveform({super.key});

  @override
  State<VoiceWaveform> createState() => _VoiceWaveformState();
}

class _VoiceWaveformState extends State<VoiceWaveform> {
  double _progress = 0.38;
  bool _playing = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      if (_playing && mounted) {
        setState(() => _progress = (_progress + 0.008) % 1);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    SpringHaptics.selection();
    setState(() => _playing = !_playing);
  }

  void _seek(double delta) {
    SpringHaptics.selection();
    setState(() {
      _progress = (_progress + delta).clamp(0.0, 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          _A11yButton(
            label: _playing ? 'Pause voice message' : 'Play voice message',
            checked: _playing,
            value: _playing ? 'Playing' : 'Paused',
            onTap: _toggle,
            child:           PressScale(
            onTap: _toggle,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: context.springFlood,
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.55), width: 1.6),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.38),
                    blurRadius: 16,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutBack,
                child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  key: ValueKey<bool>(_playing),
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ),
),
          const SizedBox(width: 16),
          Expanded(
            child: _A11yAdjustable(
              label: 'Voice message position',
              value:
                  '0:${(42 * _progress).round().toString().padLeft(2, '0')} of 0:42',
              hint: 'Drag to scrub',
              onIncrease: () => _seek(0.05),
              onDecrease: () => _seek(-0.05),
              child: LayoutBuilder(
              builder: (context, constraints) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => setState(() =>
                    _progress = (constraints.maxWidth <= 0 ? 0 : d.localPosition.dx / constraints.maxWidth)
                        .clamp(0.0, 1.0)),
                onHorizontalDragUpdate: (d) => setState(() =>
                    _progress = (constraints.maxWidth <= 0 ? 0 : d.localPosition.dx / constraints.maxWidth)
                        .clamp(0.0, 1.0)),
                child: SizedBox(
                  height: 62,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 34; i++)
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            height: 10 +
                                42 *
                                    (0.3 +
                                        0.7 *
                                            math
                                                .sin(i * 1.7)
                                                .abs()) *
                                    // Bars near the playhead swell a
                                    // little while playing.
                                    (_playing &&
                                            (i / 34 - _progress).abs() < 0.06
                                        ? 1.14
                                        : 1.0),
                            margin: const EdgeInsets.symmetric(horizontal: 1.6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: i / 34 <= _progress
                                  ? LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        _fxLighten(context.springPrimary, 0.16),
                                        context.springDeep,
                                      ],
                                    )
                                  : null,
                              color: i / 34 <= _progress
                                  ? null
                                  : context.springPrimary
                                      .withValues(alpha: 0.28),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
),
          const SizedBox(width: 13),
          Text('0:${(42 * _progress).round().toString().padLeft(2, '0')}',
              style: TextStyle(
                  fontWeight: FontWeight.w900, color: context.springInk)),
        ],
      ),
    );
  }
}

/// Rotating circular text around a centre badge.
class CircularTextBadge extends StatefulWidget {
  const CircularTextBadge({super.key});

  @override
  State<CircularTextBadge> createState() => _CircularTextBadgeState();
}

class _CircularTextBadgeState extends State<CircularTextBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: 'Premium animation widgets badge',
      child: Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
        width: 205,
        height: 205,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Transform.rotate(
                angle: _c.value * math.pi * 2,
                child: RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
                  size: const Size(205, 205),
                  painter: _CircularTextPainter('PREMIUM • ANIMATION • WIDGETS • ',
                      colour: context.springDeep,
                      accent: context.springAccent),
                )
),
),
              ),
            ),
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: context.springFlood,
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.60), width: 1.8),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.38),
                    blurRadius: 20,
                    offset: const Offset(0, 9),
                  ),
                ],
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: Colors.white, size: 38),
            ),
          ],
        ),
      ),
        ),
    ),
);
  }
}

class _CircularTextPainter extends CustomPainter {
  _CircularTextPainter(this.text,
      {this.colour = SpringColors.deep, this.accent = SpringColors.accent});

  final String text;
  final Color colour;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 17;
    // Faint guide ring the letters ride on.
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..color = colour.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    for (var i = 0; i < text.length; i++) {
      final angle = i / text.length * math.pi * 2 - math.pi / 2;
      canvas.save();
      canvas.translate(
        centre.dx + math.cos(angle) * radius,
        centre.dy + math.sin(angle) * radius,
      );
      canvas.rotate(angle + math.pi / 2);
      final painter = TextPainter(
        text: TextSpan(
          text: text[i],
          style: TextStyle(
            // Bullet separators take the accent; letters stay deep.
            color: text[i] == '•' ? accent : colour,
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CircularTextPainter old) =>
      old.text != text || old.colour != colour || old.accent != accent;
}

/// A dot grid that pulls and grows near your finger.
class MagneticDotGrid extends StatefulWidget {
  const MagneticDotGrid({super.key});

  @override
  State<MagneticDotGrid> createState() => _MagneticDotGridState();
}

class _MagneticDotGridState extends State<MagneticDotGrid> {
  Offset? _touch;

  @override
  Widget build(BuildContext context) {
    return _A11yButton(
      label: 'Magnetic dot grid',
      hint: 'Drag and the dots pull toward your finger',
      onTap: () {
        SpringHaptics.light();
        setState(() => _touch = const Offset(160, 110));
        Future<void>.delayed(const Duration(milliseconds: 650), () {
          if (mounted) setState(() => _touch = null);
        });
      },
      child: GestureDetector(
      onPanDown: (d) => setState(() => _touch = d.localPosition),
      onPanUpdate: (d) => setState(() => _touch = d.localPosition),
      onPanEnd: (_) => setState(() => _touch = null),
      onPanCancel: () => setState(() => _touch = null),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: 220,
          decoration: BoxDecoration(
            // Opaque theme surface with a palette wash — pure white here
            // glared against the dark theme.
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: context.springIsDark
                  ? [
                      _fxDarken(context.springDeep, 0.55),
                      context.springPalette.shades.first,
                    ]
                  : [
                      Colors.white,
                      _fxLighten(context.springPrimary, 0.90),
                    ],
            ),
            border: Border.all(
                color: context.springPrimary.withValues(alpha: 0.22)),
          ),
          child: RepaintBoundary(
child: CustomPaint(
            painter: _DotGridPainter(_touch,
                primary: context.springIsDark
                    ? _fxLighten(context.springPrimary, 0.30)
                    : context.springPrimary,
                accent: context.springAccent),
            child: Center(
              child: Text('Drag to tilt',
                  style: TextStyle(
                      color: context.springSubInk,
                      fontWeight: FontWeight.w800)),
            ),
          )
),
        ),
      ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  _DotGridPainter(this.touch,
      {this.primary = SpringColors.primary,
      this.accent = SpringColors.accent});

  final Offset? touch;
  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 27.0;
    for (var x = gap; x < size.width; x += gap) {
      for (var y = gap; y < size.height; y += gap) {
        var point = Offset(x, y);
        var radius = 2.6;
        var color = primary.withValues(alpha: 0.42);
        if (touch != null) {
          final d = touch! - point;
          final dist = d.distance;
          if (dist < 105 && dist > 0.1) {
            final pull = (105 - dist) / 105;
            point += d / dist * pull * 17;
            radius += pull * 4.6;
            color = Color.lerp(primary, accent, pull)!;
          }
        }
        if (radius > 4.2) {
          canvas.drawCircle(point, radius + 3.5,
              Paint()..color = color.withValues(alpha: 0.22));
        }
        canvas.drawCircle(point, radius, Paint()..color = color);
      }
    }
    if (touch != null) {
      canvas.drawCircle(
        touch!,
        13,
        Paint()
          ..color = accent.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      canvas.drawCircle(touch!, 3, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter old) =>
      old.touch != touch || old.primary != primary || old.accent != accent;
}

/// Double-tap to like, with a big heart pop.
class DoubleTapHeart extends StatefulWidget {
  const DoubleTapHeart({super.key});

  @override
  State<DoubleTapHeart> createState() => _DoubleTapHeartState();
}

class _DoubleTapHeartState extends State<DoubleTapHeart>
    with SingleTickerProviderStateMixin {
  bool _liked = false;
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
  );

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11yButton(
      label: _liked ? 'Liked' : 'Like',
      checked: _liked,
      value: _liked ? '1,249 likes' : '1,248 likes',
      hint: 'Double-tap to like',
      onTap: () {
        if (_liked) {
          SpringHaptics.selection();
          setState(() => _liked = false);
        } else {
          SpringHaptics.success();
          setState(() => _liked = true);
          _pop.forward(from: 0);
        }
      },
      child: GestureDetector(
      onDoubleTap: () {
        SpringHaptics.success();
        setState(() => _liked = true);
        _pop.forward(from: 0);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: 240,
          decoration: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              context.springAccent,
              const Color(0xFFFF6B9D),
              context.springDeep,
            ],
          ).createShaderBox(),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('🌅', style: TextStyle(fontSize: 76)),
                  SizedBox(height: 10),
                  Text('Double-tap to like',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 17)),
                ],
              ),
              AnimatedBuilder(
                animation: _pop,
                builder: (context, _) {
                  if (!_pop.isAnimating && _pop.value == 0) {
                    return const SizedBox.shrink();
                  }
                  final t = _pop.value;
                  final scale = t < 0.35
                      ? Curves.easeOutBack.transform(t / 0.35)
                      : 1 - (t - 0.7).clamp(0.0, 0.3) / 0.3 * 0.25;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      // Burst particles flying out as the heart pops.
                      for (var i = 0; i < 10; i++)
                        Transform.translate(
                          offset: Offset(
                            math.cos(i * math.pi / 5) *
                                86 *
                                Curves.easeOutCubic.transform(t),
                            math.sin(i * math.pi / 5) *
                                    86 *
                                    Curves.easeOutCubic.transform(t) -
                                18 * t,
                          ),
                          child: Opacity(
                            opacity: (1 - t).clamp(0.0, 1.0),
                            child: Container(
                              width: i.isEven ? 7 : 5,
                              height: i.isEven ? 7 : 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i.isEven
                                    ? Colors.white
                                    : context.springAccent,
                              ),
                            ),
                          ),
                        ),
                      Opacity(
                        opacity: t < 0.7 ? 1 : 1 - (t - 0.7) / 0.3,
                        child: Transform.scale(
                          scale: scale * 1.15,
                          child: const Icon(Icons.favorite_rounded,
                              color: Colors.white,
                              size: 112,
                              shadows: [
                                Shadow(color: Colors.black26, blurRadius: 18)
                              ]),
                        ),
                      ),
                    ],
                  );
                },
              ),
              Positioned(
                left: 18,
                bottom: 16,
                child: Row(
                  children: [
                    Icon(
                      _liked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: _liked ? SpringColors.dangerRed : Colors.white,
                    ),
                    const SizedBox(width: 7),
                    Text(_liked ? '1,249' : '1,248',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900)),
                  ],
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

/// Story rings with rotating gradient; tap to mark seen.
class GradientAvatarRing extends StatefulWidget {
  const GradientAvatarRing({super.key});

  @override
  State<GradientAvatarRing> createState() => _GradientAvatarRingState();
}

class _GradientAvatarRingState extends State<GradientAvatarRing>
    with SingleTickerProviderStateMixin {
  bool _seen = false;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (emoji, name) in [('🧒', 'Emma'), ('👧', 'Liam'), ('👦', 'Noah')])
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            child: _A11yButton(
              label: '$name story',
              selected: _seen,
              value: _seen ? 'Seen' : 'Unseen',
              hint: 'Tap to mark seen',
              onTap: () {
                SpringHaptics.selection();
                setState(() => _seen = true);
              },
              child:             child: PressScale(
              onTap: () {
                SpringHaptics.selection();
                setState(() => _seen = true);
              },
              child: Column(
                children: [
                  AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) => Container(
                      width: 82,
                      height: 82,
                      padding: const EdgeInsets.all(3.4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _seen
                            ? null
                            : SweepGradient(
                                startAngle: _c.value * math.pi * 2,
                                endAngle: _c.value * math.pi * 2 + math.pi * 2,
                                colors: [
                                  context.springAccent,
                                  context.springPrimary,
                                  context.springDeep,
                                  context.springAccent,
                                ],
                              ),
                        color: _seen
                            ? context.springMutedIcon.withValues(alpha: 0.35)
                            : null,
                        boxShadow: _seen
                            ? null
                            : [
                                BoxShadow(
                                  color: context.springPrimary
                                      .withValues(alpha: 0.35),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: context.springOpaqueCard,
                          border: Border.all(
                              color: context.springOpaqueCard, width: 3),
                        ),
                        child: Center(
                            child: Text(emoji,
                                style: const TextStyle(fontSize: 36))),
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(name,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: context.springInk)),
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

/// A glowing neon route with travelling dots on a dark panel.
class NeonRoute extends StatefulWidget {
  const NeonRoute({super.key});

  @override
  State<NeonRoute> createState() => _NeonRouteState();
}

class _NeonRouteState extends State<NeonRoute>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _A11ySummary(
      label: 'Neon route with travelling dots',
      child: ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 235,
        decoration: BoxDecoration(gradient: _fxStage(context)),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => RepaintBoundary(
child: CustomPaint(
            painter: _NeonRoutePainter(_c.value,
                primary: _fxLighten(context.springPrimary, 0.30),
                deep: context.springDeep,
                accent: context.springAccent),
            child: const Padding(
              padding: EdgeInsets.all(22),
              child: Align(
                alignment: Alignment.topLeft,
                child: Text('NEON ROUTE',
                    style: TextStyle(
                        color: Colors.white70,
                        letterSpacing: 2.4,
                        fontSize: 11,
                        fontWeight: FontWeight.w900)),
              ),
            ),
          )
),
        ),
      ),
    ),
);
  }
}

class _NeonRoutePainter extends CustomPainter {
  _NeonRoutePainter(this.t,
      {this.primary = SpringColors.primary,
      this.deep = SpringColors.deep,
      this.accent = SpringColors.accent});

  final double t;
  final Color primary;
  final Color deep;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.1, size.height * 0.82)
      ..cubicTo(size.width * 0.3, size.height * 0.35,
          size.width * 0.42, size.height * 0.88, size.width * 0.58,
          size.height * 0.55)
      ..cubicTo(size.width * 0.72, size.height * 0.28,
          size.width * 0.8, size.height * 0.62, size.width * 0.9,
          size.height * 0.3);
    // Faint dashed guide under the neon tube.
    final guide = path.computeMetrics().first;
    for (var d = 0.0; d < guide.length; d += 14) {
      final a = guide.getTangentForOffset(d);
      final b = guide.getTangentForOffset(math.min(d + 6, guide.length));
      if (a != null && b != null) {
        canvas.drawLine(a.position, b.position,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.18)
              ..strokeWidth = 1.4
              ..strokeCap = StrokeCap.round);
      }
    }
    for (final (width, alpha) in [(15.0, 0.16), (8.0, 0.3), (3.6, 1.0)]) {
      canvas.drawPath(
        path,
        Paint()
          ..color = primary.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }
    final metric = path.computeMetrics().first;
    for (var i = 0; i < 4; i++) {
      final pos = (t + i * 0.25) % 1;
      final tangent = metric.getTangentForOffset(metric.length * pos);
      if (tangent != null) {
        canvas.drawCircle(
          tangent.position,
          13,
          Paint()..color = accent.withValues(alpha: 0.24),
        );
        canvas.drawCircle(
            tangent.position, 5.5, Paint()..color = accent);
        canvas.drawCircle(tangent.position, 2.2,
            Paint()..color = Colors.white.withValues(alpha: 0.95));
      }
    }
    for (final pos in [0.0, 1.0]) {
      final tangent = metric.getTangentForOffset(metric.length * pos);
      if (tangent != null) {
        canvas.drawCircle(
            tangent.position, 10, Paint()..color = Colors.white);
        canvas.drawCircle(tangent.position, 5, Paint()..color = deep);
      }
    }
  }

  @override
  bool shouldRepaint(_NeonRoutePainter old) =>
      old.t != t ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent;
}

// ===========================================================================
// ===========================================================================

// ===========================================================================
// Icon interaction variants
// ===========================================================================

/// A bookmark icon that fills with a spring pop and a small burst ring.
///
/// Real-use API: [saved] and [onChanged].
class BookmarkMorph extends StatefulWidget {
  const BookmarkMorph({
    super.key,
    required this.saved,
    required this.onChanged,
  });

  /// Whether the item is saved.
  final bool saved;

  /// Called with the new saved state when tapped.
  final ValueChanged<bool> onChanged;

  @override
  State<BookmarkMorph> createState() => _BookmarkMorphState();
}

class _BookmarkMorphState extends State<BookmarkMorph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );

  @override
  void didUpdateWidget(BookmarkMorph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.saved && !oldWidget.saved) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    void toggle() {
      SpringHaptics.selection();
      widget.onChanged(!widget.saved);
    }

    return _A11yButton(
      label: 'Bookmark',
      checked: widget.saved,
      value: widget.saved ? 'Saved' : 'Not saved',
      onTap: toggle,
      child: PressScale(
      onTap: toggle,
      child: AnimatedBuilder(
        animation: _pop,
        builder: (context, _) {
          final t = _pop.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              if (t > 0 && t < 1)
                Container(
                  width: 44 + 30 * t,
                  height: 44 + 30 * t,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: context.springAccent
                          .withValues(alpha: 0.6 * (1 - t)),
                      width: 2,
                    ),
                  ),
                ),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.springOpaqueCard,
                  border: Border.all(
                      color: context.springPrimary.withValues(alpha: 0.30)),
                  boxShadow: [
                    BoxShadow(
                      color: context.springDeep.withValues(alpha: 0.16),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Transform.scale(
                  scale: 1 + 0.35 * math.sin(t * math.pi),
                  child: AnimatedSwitcher(
                    duration: _motionDuration(
                      context,
                      const Duration(milliseconds: 260),
                    ),
                    child: Icon(
                      widget.saved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      key: ValueKey<bool>(widget.saved),
                      color: widget.saved
                          ? context.springAccent
                          : context.springSubInk,
                      size: 26,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      ),
    );
  }
}

/// A share icon that morphs into a check when the share completes.
///
/// Real-use API: tap triggers [onShare]; the check shows briefly.
class ShareMorph extends StatefulWidget {
  const ShareMorph({super.key, this.onShare});

  /// Called when the share button is tapped.
  final VoidCallback? onShare;

  @override
  State<ShareMorph> createState() => _ShareMorphState();
}

class _ShareMorphState extends State<ShareMorph> {
  bool _done = false;
  int _tapToken = 0;

  void _tap() {
    SpringHaptics.success();
    widget.onShare?.call();
    final token = ++_tapToken;
    setState(() => _done = true);
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      // Only the latest tap's timer may clear the check.
      if (mounted && token == _tapToken) {
        setState(() => _done = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _A11yButton(
      label: _done ? 'Shared' : 'Share',
      checked: _done,
      onTap: _tap,
      child: PressScale(
      onTap: _tap,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: _done ? null : context.springFlood,
          color: _done ? SpringColors.success : null,
          border: Border.all(color: Colors.white.withValues(alpha: 0.50)),
          boxShadow: [
            BoxShadow(
              color: (_done ? SpringColors.success : context.springDeep)
                  .withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, animation) => ScaleTransition(
            scale: animation,
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: Icon(
            _done ? Icons.check_rounded : Icons.share_rounded,
            key: ValueKey<bool>(_done),
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
      ),
    );
  }
}

/// A play/pause button whose icon morphs with a rotation and scale.
///
/// Real-use API: [playing] and [onChanged].
class PlayPauseMorph extends StatelessWidget {
  const PlayPauseMorph({
    super.key,
    required this.playing,
    required this.onChanged,
  });

  /// Whether playback is running.
  final bool playing;

  /// Called with the new playing state when tapped.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    void toggle() {
      SpringHaptics.selection();
      onChanged(!playing);
    }

    return _A11yButton(
      label: playing ? 'Pause' : 'Play',
      checked: playing,
      value: playing ? 'Playing' : 'Paused',
      onTap: toggle,
      child: PressScale(
      onTap: toggle,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: context.springFlood,
          boxShadow: [
            BoxShadow(
              color: context.springDeep.withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: _motionDuration(
            context,
            const Duration(milliseconds: 380),
          ),
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, animation) => RotationTransition(
            turns: Tween<double>(begin: 0.75, end: 1).animate(animation),
            child: ScaleTransition(scale: animation, child: child),
          ),
          child: Icon(
            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            key: ValueKey<bool>(playing),
            color: Colors.white,
            size: 32,
          ),
        ),
      ),
      ),
    );
  }
}

// ===========================================================================
// Premium loaders & effects (added locally; existing widgets untouched)
// ===========================================================================

/// Small status caption shared by the premium loaders/effects below, so
/// every tap or drag produces immediately readable feedback.
class _FxStatus extends StatelessWidget {
  const _FxStatus(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: _motionDuration(
        context,
        const Duration(milliseconds: 240),
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.35),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Container(
        key: ValueKey<String>(text),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: context.springSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: context.springPrimary.withValues(alpha: 0.22)),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: context.springSubInk,
          ),
        ),
      ),
    );
  }
}

/// A comet head racing around a ring, trailing a fading dotted tail.
///
/// Tap to pause or resume; the caption confirms the state. Colours follow
/// the active [SpringPaletteScope] in both themes, or [color] when given.
///
/// ```dart
/// const CometTrailLoader(label: 'Syncing your trips')
/// ```
class CometTrailLoader extends StatefulWidget {
  /// Creates a comet-trail loader.
  const CometTrailLoader({super.key, this.label = 'Loading', this.color});

  /// Caption shown under the ring while it runs.
  final String label;

  /// Recolours the comet; null uses the active palette.
  final Color? color;

  @override
  State<CometTrailLoader> createState() => _CometTrailLoaderState();
}

class _CometTrailLoaderState extends State<CometTrailLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();
  bool _paused = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    SpringHaptics.selection();
    setState(() => _paused = !_paused);
    if (_paused) {
      _c.stop();
    } else {
      _c.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => GlassBox(
          radius: 28,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: _A11yButton(
            label: widget.label,
            value: _paused ? 'Paused' : 'Loading',
            hint: _paused ? 'Tap to resume' : 'Tap to pause',
            onTap: _toggle,
            child: child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 84,
                  height: 84,
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) => RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
                      painter: _CometPainter(
                        _c.value,
                        context.springPrimary,
                        context.springAccent,
                        context.springMutedIcon,
                      ),
                    )
),
),
                  ),
                ),
                const SizedBox(height: 10),
                _FxStatus(_paused ? 'Paused — tap to resume' : widget.label),
              ],
            ),
          ),
),
        ),
      ),
    );
  }
}

class _CometPainter extends CustomPainter {
  const _CometPainter(this.t, this.primary, this.accent, this.track);

  final double t;
  final Color primary;
  final Color accent;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = track.withValues(alpha: 0.22),
    );
    final head = t * math.pi * 2 - math.pi / 2;
    for (var i = 16; i >= 1; i--) {
      final f = i / 16;
      final a = head - f * 1.9;
      final p = centre + Offset(math.cos(a), math.sin(a)) * radius;
      canvas.drawCircle(
        p,
        6.5 * (1 - f) + 1.2,
        Paint()
          ..color = Color.lerp(accent, primary, f)!
              .withValues(alpha: 0.85 * (1 - f) + 0.05),
      );
    }
    final hp = centre + Offset(math.cos(head), math.sin(head)) * radius;
    canvas.drawCircle(
      hp,
      11,
      Paint()
        ..color = primary.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawCircle(hp, 6.5, Paint()..color = primary);
    canvas.drawCircle(
      hp + const Offset(-2, -2),
      2.2,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(_CometPainter old) =>
      old.t != t || old.primary != primary || old.accent != accent;
}

/// A soft liquid blob that continuously morphs its outline, with a small
/// droplet orbiting it. Tap it for a squash-and-splash pop.
///
/// ```dart
/// const LiquidBlobLoader(label: 'Preparing your route')
/// ```
class LiquidBlobLoader extends StatefulWidget {
  /// Creates a morphing liquid-blob loader.
  const LiquidBlobLoader({super.key, this.label = 'Loading', this.color});

  /// Caption shown under the blob.
  final String label;

  /// Recolours the blob; null uses the active palette.
  final Color? color;

  @override
  State<LiquidBlobLoader> createState() => _LiquidBlobLoaderState();
}

class _LiquidBlobLoaderState extends State<LiquidBlobLoader>
    with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  int _splashes = 0;

  @override
  void dispose() {
    _c.dispose();
    _pop.dispose();
    super.dispose();
  }

  void _splash() {
    SpringHaptics.impact();
    setState(() => _splashes++);
    _pop.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => GlassBox(
          radius: 28,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: _A11yButton(
            label: widget.label,
            value: _splashes == 0 ? 'Loading' : 'Splash count $_splashes',
            hint: 'Tap for a squash-and-splash pop',
            onTap: _splash,
            child: child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _splash,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 92,
                  height: 84,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_c, _pop]),
                    builder: (context, _) {
                      final squash =
                          1 + 0.16 * math.sin(_pop.value * math.pi);
                      return Transform.scale(
                        scaleX: squash,
                        scaleY: 2 - squash > 0 ? 1 / squash : 1,
                        child: RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
                          painter: _BlobPainter(
                            _c.value,
                            context.springPrimary,
                            context.springDeep,
                            context.springAccent,
                            steps: _isLite(context) ? 40 : 72,
                          ),
                        )
),
),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                _FxStatus(
                  _splashes == 0
                      ? widget.label
                      : 'Splash ×$_splashes — keep tapping',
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

class _BlobPainter extends CustomPainter {
  const _BlobPainter(this.t, this.primary, this.deep, this.accent,
      {this.steps = 72});

  /// Outline points; lite quality passes fewer.
  final int steps;

  final double t;
  final Color primary;
  final Color deep;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final base = math.min(size.width, size.height) / 2 - 12;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final a = i / steps * math.pi * 2;
      final r = base *
          (1 +
              0.13 * math.sin(3 * a + t * math.pi * 2) +
              0.07 * math.sin(5 * a - t * math.pi * 4));
      final p = centre + Offset(math.cos(a), math.sin(a)) * r;
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    final rect = Rect.fromCircle(center: centre, radius: base + 8);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primary, deep],
        ).createShader(rect),
    );
    canvas.drawCircle(
      centre + Offset(-base * 0.34, -base * 0.38),
      base * 0.20,
      Paint()..color = Colors.white.withValues(alpha: 0.38),
    );
    final oa = t * math.pi * 2 * 1.5;
    final orbit = centre +
        Offset(math.cos(oa), math.sin(oa) * 0.72) * (base + 11);
    canvas.drawCircle(orbit, 5, Paint()..color = accent);
    canvas.drawCircle(
      orbit + const Offset(-1.5, -1.5),
      1.6,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(_BlobPainter old) =>
      old.t != t ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent ||
      old.steps != steps;
}

/// Seven rounded tiles toppling in a travelling domino wave.
///
/// Tap to reverse the wave direction; the caption names the direction.
///
/// ```dart
/// const DominoWaveLoader(label: 'Fetching stops')
/// ```
class DominoWaveLoader extends StatefulWidget {
  /// Creates a domino-wave loader.
  const DominoWaveLoader({super.key, this.label = 'Loading', this.color});

  /// Caption shown under the tiles.
  final String label;

  /// Recolours the tiles; null uses the active palette.
  final Color? color;

  @override
  State<DominoWaveLoader> createState() => _DominoWaveLoaderState();
}

class _DominoWaveLoaderState extends State<DominoWaveLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();
  bool _forward = true;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _flip() {
    SpringHaptics.selection();
    setState(() => _forward = !_forward);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => GlassBox(
          radius: 28,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: _A11yButton(
            label: widget.label,
            value: _forward ? 'Wave moving right' : 'Wave moving left',
            hint: 'Tap to reverse the wave',
            onTap: _flip,
            child: child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _flip,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 64,
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) => Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 7; i++) ...[
                          if (i > 0) const SizedBox(width: 7),
                          _tile(context, i),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _FxStatus(
                  '${widget.label} · wave ${_forward ? '→' : '←'} (tap to flip)',
                ),
              ],
            ),
          ),
),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, int i) {
    final order = _forward ? i : 6 - i;
    final phase = (_c.value - order * 0.09) % 1.0;
    final lift = math.max(0.0, math.sin(phase * math.pi * 2));
    final colour = Color.lerp(
      context.springPrimary,
      context.springAccent,
      i / 6,
    )!;
    return Transform.translate(
      offset: Offset(0, -13 * lift),
      child: Transform.rotate(
        angle: (_forward ? 1 : -1) * 0.20 * lift,
        alignment: Alignment.bottomCenter,
        child: Container(
          width: 17,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [colour, context.springDeep],
            ),
            boxShadow: [
              BoxShadow(
                color: colour.withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Center(
            child: Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An hourglass that drains, then flips end-over-end and drains again.
///
/// Tap to flip it immediately instead of waiting for the cycle.
///
/// ```dart
/// const HourglassFlipLoader(label: 'Almost there')
/// ```
class HourglassFlipLoader extends StatefulWidget {
  /// Creates an hourglass loader.
  const HourglassFlipLoader({super.key, this.label = 'Loading', this.color});

  /// Caption shown under the hourglass.
  final String label;

  /// Recolours the sand and frame; null uses the active palette.
  final Color? color;

  @override
  State<HourglassFlipLoader> createState() => _HourglassFlipLoaderState();
}

class _HourglassFlipLoaderState extends State<HourglassFlipLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();
  int _flips = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _flip() {
    SpringHaptics.impact();
    setState(() => _flips++);
    _c.forward(from: 0.78).whenComplete(() {
      if (mounted) _c.repeat();
    });
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => GlassBox(
          radius: 28,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: _A11yButton(
            label: widget.label,
            value: _flips == 0 ? 'Sand falling' : 'Flipped $_flips times',
            hint: 'Tap to flip now',
            onTap: _flip,
            child: child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _flip,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 72,
                  height: 86,
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) {
                      final v = _c.value;
                      // 0–0.78 drains, 0.78–1 flips 180°.
                      final flip = v < 0.78
                          ? 0.0
                          : Curves.easeInOutCubic
                                  .transform((v - 0.78) / 0.22) *
                              math.pi;
                      final drain = v < 0.78 ? v / 0.78 : 1.0;
                      return Transform.rotate(
                        angle: flip,
                        child: RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
                          painter: _HourglassPainter(
                            drain,
                            context.springPrimary,
                            context.springDeep,
                            context.springAccent,
                            context.springInk,
                          ),
                        )
),
),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                _FxStatus(
                  _flips == 0
                      ? '${widget.label} · tap to flip'
                      : 'Flipped ×$_flips — sand is falling',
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

class _HourglassPainter extends CustomPainter {
  const _HourglassPainter(
    this.drain,
    this.primary,
    this.deep,
    this.accent,
    this.ink,
  );

  final double drain;
  final Color primary;
  final Color deep;
  final Color accent;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final glass = Path()
      ..moveTo(cx - 24, 8)
      ..lineTo(cx + 24, 8)
      ..quadraticBezierTo(cx + 20, h * 0.34, cx + 3, h / 2)
      ..quadraticBezierTo(cx + 20, h * 0.66, cx + 24, h - 8)
      ..lineTo(cx - 24, h - 8)
      ..quadraticBezierTo(cx - 20, h * 0.66, cx - 3, h / 2)
      ..quadraticBezierTo(cx - 20, h * 0.34, cx - 24, 8)
      ..close();
    canvas.drawPath(
      glass,
      Paint()..color = primary.withValues(alpha: 0.10),
    );
    // Top sand shrinks, bottom pile grows.
    final topH = (h / 2 - 14) * (1 - drain);
    if (topH > 1) {
      final top = Path()
        ..moveTo(cx - 19, 12)
        ..lineTo(cx + 19, 12)
        ..lineTo(cx + 19 - 15 * (1 - topH / (h / 2)), 12 + topH)
        ..lineTo(cx - 19 + 15 * (1 - topH / (h / 2)), 12 + topH)
        ..close();
      canvas.drawPath(top, Paint()..color = accent);
    }
    final pileH = (h / 2 - 16) * drain;
    if (pileH > 1) {
      final pile = Path()
        ..moveTo(cx - 20, h - 12)
        ..lineTo(cx + 20, h - 12)
        ..lineTo(cx, h - 12 - pileH)
        ..close();
      canvas.drawPath(pile, Paint()..color = accent);
    }
    if (drain > 0.02 && drain < 0.98) {
      canvas.drawLine(
        Offset(cx, h / 2),
        Offset(cx, h - 12 - pileH),
        Paint()
          ..color = accent
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawPath(
      glass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = deep.withValues(alpha: 0.85),
    );
    for (final y in [6.0, h - 6]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, y), width: 58, height: 7),
          const Radius.circular(4),
        ),
        Paint()..color = ink.withValues(alpha: 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(_HourglassPainter old) =>
      old.drain != drain ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent ||
      old.ink != ink;
}

/// Five chunky segments that fill one after another, then reset — a
/// step-by-step indeterminate loader with a live percentage.
///
/// Tap to restart the sequence from zero.
///
/// ```dart
/// const SegmentProgressLoader(label: 'Downloading map')
/// ```
class SegmentProgressLoader extends StatefulWidget {
  /// Creates a segmented progress loader.
  const SegmentProgressLoader({super.key, this.label = 'Loading', this.color});

  /// Caption shown beside the percentage.
  final String label;

  /// Recolours the segments; null uses the active palette.
  final Color? color;

  @override
  State<SegmentProgressLoader> createState() => _SegmentProgressLoaderState();
}

class _SegmentProgressLoaderState extends State<SegmentProgressLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();
  int _restarts = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _restart() {
    SpringHaptics.selection();
    setState(() => _restarts++);
    _c.forward(from: 0).whenComplete(() {
      if (mounted) _c.repeat();
    });
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => GlassBox(
          radius: 28,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: _A11yButton(
            label: widget.label,
            value: _restarts == 0 ? 'Loading' : 'Restarted $_restarts times',
            hint: 'Tap to restart',
            onTap: _restart,
            child: child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _restart,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final v = Curves.easeInOut.transform(_c.value);
                final pct = (v * 100).round();
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < 5; i++) ...[
                          if (i > 0) const SizedBox(width: 7),
                          Expanded(child: _segment(context, i, v)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: _FxStatus(
                            _restarts == 0
                                ? widget.label
                                : '${widget.label} · restarted',
                          ),
                        ),
                        Text(
                          '$pct%',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: context.springPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
),
        ),
      ),
    );
  }

  Widget _segment(BuildContext context, int i, double v) {
    final fill = (v * 5 - i).clamp(0.0, 1.0);
    return Container(
      height: 16,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: context.springMutedIcon.withValues(alpha: 0.18),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: fill,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              colors: [
                Color.lerp(
                  context.springPrimary,
                  context.springAccent,
                  i / 4,
                )!,
                context.springDeep,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Three tilted gyroscope rings spinning on different axes around a
/// glowing core. Drag horizontally to spin it faster; it eases back.
///
/// ```dart
/// const GyroscopeRingsLoader(label: 'Calibrating')
/// ```
class GyroscopeRingsLoader extends StatefulWidget {
  /// Creates a gyroscope-rings loader.
  const GyroscopeRingsLoader({super.key, this.label = 'Loading', this.color});

  /// Caption shown under the rings.
  final String label;

  /// Recolours the rings; null uses the active palette.
  final Color? color;

  @override
  State<GyroscopeRingsLoader> createState() => _GyroscopeRingsLoaderState();
}

class _GyroscopeRingsLoaderState extends State<GyroscopeRingsLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat();
  double _boost = 0;
  bool _dragging = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _nudge(double delta) {
    SpringHaptics.selection();
    setState(() {
      _boost = (_boost + delta).clamp(-2.5, 2.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => GlassBox(
          radius: 28,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: _A11yAdjustable(
            label: widget.label,
            value: 'Spin boost ${_boost.toStringAsFixed(1)}',
            hint: 'Drag horizontally to spin faster',
            onIncrease: () => _nudge(0.5),
            onDecrease: () => _nudge(-0.5),
            child: child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => setState(() => _dragging = true),
            onHorizontalDragUpdate: (d) => setState(
              () => _boost = (_boost + d.delta.dx * 0.004).clamp(-2.5, 2.5),
            ),
            onHorizontalDragEnd: (_) => setState(() => _dragging = false),
            onHorizontalDragCancel: () => setState(() => _dragging = false),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 96,
                  height: 84,
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) {
                      if (!_dragging && _boost != 0) {
                        _boost *= 0.94;
                        if (_boost.abs() < 0.01) _boost = 0;
                      }
                      return RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
                        painter: _GyroPainter(
                          _c.value + _boost,
                          context.springPrimary,
                          context.springDeep,
                          context.springAccent,
                        ),
                      )
),
);
                    },
                  ),
                ),
                const SizedBox(height: 10),
                _FxStatus(
                  _dragging
                      ? 'Spinning faster…'
                      : '${widget.label} · drag to spin',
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

class _GyroPainter extends CustomPainter {
  const _GyroPainter(this.t, this.primary, this.deep, this.accent);

  final double t;
  final Color primary;
  final Color deep;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 6;
    final colours = [primary, accent, deep];
    for (var i = 0; i < 3; i++) {
      final phase = t * math.pi * 2 * (1 + i * 0.45) + i * 1.05;
      final squash = 0.28 + 0.62 * (0.5 + 0.5 * math.cos(phase));
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      canvas.rotate(i * math.pi / 3 + 0.35 * math.sin(t * math.pi * 2));
      canvas.scale(1, squash);
      canvas.drawCircle(
        Offset.zero,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..color = colours[i].withValues(alpha: 0.92),
      );
      final bead = Offset(math.cos(phase), math.sin(phase)) * r;
      canvas.drawCircle(bead, 4.6, Paint()..color = colours[i]);
      canvas.restore();
    }
    canvas.drawCircle(
      centre,
      13,
      Paint()
        ..color = primary.withValues(alpha: 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(centre, 7, Paint()..color = primary);
    canvas.drawCircle(
      centre + const Offset(-2, -2),
      2.4,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(_GyroPainter old) =>
      old.t != t || old.primary != primary || old.deep != deep || old.accent != accent;
}

/// A glass card with a prism that splits light into spectrum streaks.
/// Drag across it: the card tilts in 3D and the streaks follow your
/// finger; release and it springs flat.
///
/// ```dart
/// const GlassPrismCard(title: 'Spring Pass', subtitle: 'Drag to tilt')
/// ```
class GlassPrismCard extends StatefulWidget {
  /// Creates a prism glass card.
  const GlassPrismCard({
    super.key,
    this.title = 'Spring Pass',
    this.subtitle = 'Drag to tilt',
    this.color,
    this.onChanged,
  });

  /// Headline on the card.
  final String title;

  /// Caption under the headline; replaced by tilt feedback while dragging.
  final String subtitle;

  /// Recolours the card; null uses the active palette.
  final Color? color;

  /// Called with the horizontal tilt (-1 to 1) while dragging, 0 on release.
  final ValueChanged<double>? onChanged;

  @override
  State<GlassPrismCard> createState() => _GlassPrismCardState();
}

class _GlassPrismCardState extends State<GlassPrismCard> {
  Offset _tilt = Offset.zero;
  bool _dragging = false;

  void _nudge(double delta) {
    SpringHaptics.selection();
    setState(() {
      _tilt = Offset(
        (_tilt.dx + delta).clamp(-1.0, 1.0),
        _tilt.dy,
      );
    });
    widget.onChanged?.call(_tilt.dx);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth.isFinite ? c.maxWidth : 320.0;
            return _A11yAdjustable(
              label: widget.title,
              value: 'Tilt ${(_tilt.dx * 22).round()} degrees',
              hint: widget.subtitle,
              onIncrease: () => _nudge(0.2),
              onDecrease: () => _nudge(-0.2),
              child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) => setState(() => _dragging = true),
              onPanUpdate: (d) {
                setState(() {
                  _tilt = Offset(
                    (_tilt.dx + d.delta.dx / w * 2).clamp(-1.0, 1.0),
                    (_tilt.dy + d.delta.dy / 150 * 2).clamp(-1.0, 1.0),
                  );
                });
                widget.onChanged?.call(_tilt.dx);
              },
              onPanEnd: (_) {
                SpringHaptics.selection();
                setState(() {
                  _dragging = false;
                  _tilt = Offset.zero;
                });
                widget.onChanged?.call(0);
              },
              onPanCancel: () => setState(() {
                _dragging = false;
                _tilt = Offset.zero;
              }),
              child: AnimatedContainer(
                duration: _dragging
                    ? Duration.zero
                    : const Duration(milliseconds: 520),
                curve: Curves.easeOutBack,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateY(_tilt.dx * 0.38)
                  ..rotateX(-_tilt.dy * 0.30),
                transformAlignment: Alignment.center,
                height: 168,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [context.springDeep, context.springPrimary],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: context.springDeep.withValues(alpha: 0.38),
                      blurRadius: 26,
                      offset: Offset(_tilt.dx * -14, 14),
                    ),
                  ],
                ),
                child: GlassBox(
                  radius: 28,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
                          painter: _PrismPainter(_tilt, context.springAccent),
                        )
),
),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.diamond_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                                const Spacer(),
                                Text(
                                  _dragging
                                      ? '${(_tilt.dx * 22).round()}°'
                                      : 'PRISM',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              widget.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _dragging
                                  ? 'Light is splitting…'
                                  : widget.subtitle,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
);
          },
        ),
      ),
    );
  }
}

class _PrismPainter extends CustomPainter {
  const _PrismPainter(this.tilt, this.accent);

  final Offset tilt;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(
      size.width * (0.68 + tilt.dx * 0.16),
      size.height * (0.30 + tilt.dy * 0.18),
    );
    final spectrum = [
      const Color(0xFFFF5A5A),
      const Color(0xFFFFB84D),
      const Color(0xFFFFE45A),
      const Color(0xFF5AE08A),
      const Color(0xFF4DC9FF),
      const Color(0xFF9A6BFF),
    ];
    for (var i = 0; i < spectrum.length; i++) {
      final spread = (i - 2.5) * 0.085 + tilt.dx * 0.35;
      final end = origin +
          Offset(math.cos(spread), math.sin(spread) + 0.55) *
              size.width *
              0.85;
      canvas.drawLine(
        origin,
        end,
        Paint()
          ..color = spectrum[i].withValues(alpha: 0.55)
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawLine(
      Offset(0, origin.dy - 26),
      origin,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    final tri = Path()
      ..moveTo(origin.dx, origin.dy - 30)
      ..lineTo(origin.dx + 30, origin.dy + 24)
      ..lineTo(origin.dx - 30, origin.dy + 24)
      ..close();
    canvas.drawPath(
      tri,
      Paint()..color = Colors.white.withValues(alpha: 0.20),
    );
    canvas.drawPath(
      tri,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.75),
    );
    canvas.drawCircle(origin, 4, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_PrismPainter old) => old.tilt != tilt || old.accent != accent;
}

/// Headline letters that lean away from your finger like magnets,
/// scaling up as you pass, then spring back into line on release.
///
/// ```dart
/// const MagneticLetters(text: 'SPRING')
/// ```
class MagneticLetters extends StatefulWidget {
  /// Creates magnetic letters.
  const MagneticLetters({super.key, this.text = 'SPRING', this.color});

  /// The word to render; keep it short for the strongest effect.
  final String text;

  /// Recolours the letters; null uses the active palette.
  final Color? color;

  @override
  State<MagneticLetters> createState() => _MagneticLettersState();
}

class _MagneticLettersState extends State<MagneticLetters> {
  double? _pointerX;

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => GlassBox(
          radius: 28,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: LayoutBuilder(
            builder: (context, c) {
              final letters = widget.text.runes.map(String.fromCharCode).toList();
              final slot = c.maxWidth / math.max(1, letters.length);
              return _A11yAdjustable(
                label: widget.text,
                value: _pointerX == null
                    ? 'Letters in line'
                    : 'Letters leaning',
                hint: 'Drag across the letters',
                onIncrease: () {
                  SpringHaptics.selection();
                  setState(() {
                    _pointerX = ((_pointerX ?? c.maxWidth / 2) + 40)
                        .clamp(0.0, c.maxWidth);
                  });
                },
                onDecrease: () {
                  SpringHaptics.selection();
                  setState(() {
                    _pointerX = ((_pointerX ?? c.maxWidth / 2) - 40)
                        .clamp(0.0, c.maxWidth);
                  });
                },
                child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (d) =>
                    setState(() => _pointerX = d.localPosition.dx),
                onPanUpdate: (d) =>
                    setState(() => _pointerX = d.localPosition.dx),
                onPanEnd: (_) {
                  SpringHaptics.selection();
                  setState(() => _pointerX = null);
                },
                onPanCancel: () => setState(() => _pointerX = null),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 72,
                      child: Row(
                        children: [
                          for (var i = 0; i < letters.length; i++)
                            Expanded(child: _letter(context, letters[i], i, slot)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    _FxStatus(
                      _pointerX == null
                          ? 'Drag across the letters'
                          : 'Letters are dodging your finger',
                    ),
                  ],
                ),
              ),
);
            },
          ),
        ),
      ),
    );
  }

  Widget _letter(BuildContext context, String ch, int i, double slot) {
    var push = 0.0;
    var scale = 1.0;
    if (_pointerX != null) {
      final centre = slot * (i + 0.5);
      final dist = centre - _pointerX!;
      final influence = math.exp(-(dist * dist) / (2 * 46 * 46));
      push = (dist == 0 ? 1 : dist.sign) * influence * 16;
      scale = 1 + influence * 0.42;
    }
    return AnimatedContainer(
      duration: _pointerX == null
          ? const Duration(milliseconds: 560)
          : const Duration(milliseconds: 90),
      curve: Curves.easeOutBack,
      transform: Matrix4.identity()
        ..translateByDouble(push, -6 * (scale - 1), 0, 1)
        ..scaleByDouble(scale, scale, 1, 1),
      transformAlignment: Alignment.center,
      alignment: Alignment.center,
      child: Text(
        ch,
        style: TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.w900,
          color: Color.lerp(
            context.springPrimary,
            context.springAccent,
            widget.text.length <= 1 ? 0 : i / (widget.text.length - 1),
          ),
        ),
      ),
    );
  }
}

/// A surface where every tap blooms an irregular ink blot that expands,
/// thins and fades — like ink dropped in water. Tap repeatedly to layer.
///
/// ```dart
/// const InkBloomSurface(label: 'Tap to drop ink')
/// ```
class InkBloomSurface extends StatefulWidget {
  /// Creates an ink-bloom surface.
  const InkBloomSurface({super.key, this.label = 'Tap to drop ink', this.color});

  /// Caption shown at the bottom of the surface.
  final String label;

  /// Recolours the ink; null uses the active palette.
  final Color? color;

  @override
  State<InkBloomSurface> createState() => _InkBloomSurfaceState();
}

class _InkBloom {
  _InkBloom(this.at, this.seed, this.born);

  final Offset at;
  final double seed;
  final DateTime born;
}

class _InkBloomSurfaceState extends State<InkBloomSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  )..repeat();
  final List<_InkBloom> _blooms = [];
  int _drops = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _dropAt(Offset position) {
    SpringHaptics.light();
    setState(() {
      _drops++;
      _blooms.add(_InkBloom(position, _drops * 1.37, DateTime.now()));
      if (_blooms.length > 14) _blooms.removeAt(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: _A11yButton(
            label: widget.label,
            value: _drops == 0 ? 'No ink yet' : '$_drops ink drops',
            hint: 'Tap to drop ink at that point',
            onTap: () => _dropAt(const Offset(160, 95)),
            child: child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _dropAt(d.localPosition),
            child: Container(
              height: 190,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: context.springIsDark
                      ? [
                          context.springDeep.withValues(alpha: 0.55),
                          Colors.black.withValues(alpha: 0.65),
                        ]
                      : [
                          context.springPrimary.withValues(alpha: 0.14),
                          context.springAccent.withValues(alpha: 0.16),
                        ],
                ),
                border: Border.all(
                  color: context.springPrimary.withValues(alpha: 0.28),
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, _) {
                        final now = DateTime.now();
                        _blooms.removeWhere(
                          (b) => now.difference(b.born).inMilliseconds > 2600,
                        );
                        return RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
                          painter: _InkPainter(
                            List.of(_blooms),
                            now,
                            context.springPrimary,
                            context.springDeep,
                            context.springAccent,
                            steps: _isLite(context) ? 30 : 60,
                          ),
                        )
),
);
                      },
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12,
                    child: _FxStatus(
                      _drops == 0
                          ? widget.label
                          : '$_drops ink drop${_drops == 1 ? '' : 's'} — tap for more',
                    ),
                  ),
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

class _InkPainter extends CustomPainter {
  const _InkPainter(this.blooms, this.now, this.primary, this.deep, this.accent,
      {this.steps = 60});

  /// Points per blot outline; lite quality passes fewer.
  final int steps;

  final List<_InkBloom> blooms;
  final DateTime now;
  final Color primary;
  final Color deep;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in blooms) {
      final age = now.difference(b.born).inMilliseconds / 2600;
      if (age >= 1) continue;
      final eased = Curves.easeOutCubic.transform(age);
      final radius = 12 + eased * 92;
      final alpha = (1 - age) * 0.55;
      for (var ring = 0; ring < 3; ring++) {
        final path = Path();
        final rr = radius * (1 - ring * 0.24);
        for (var i = 0; i <= steps; i++) {
          final a = i / steps * math.pi * 2;
          final wobble = 1 +
              0.16 * math.sin(3 * a + b.seed + ring) +
              0.10 * math.sin(7 * a - b.seed * 2);
          final p = b.at + Offset(math.cos(a), math.sin(a)) * rr * wobble;
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        path.close();
        canvas.drawPath(
          path,
          Paint()
            ..color = [primary, deep, accent][ring]
                .withValues(alpha: alpha * (0.45 + ring * 0.22)),
        );
      }
      canvas.drawCircle(
        b.at,
        5 * (1 - age) + 1.5,
        Paint()..color = deep.withValues(alpha: alpha + 0.2),
      );
    }
  }

  @override
  bool shouldRepaint(_InkPainter old) => true;
}

/// A neon perspective grid rushing toward a striped sun on the horizon.
/// Drag sideways to steer; the vanishing point follows your finger.
///
/// ```dart
/// const NeonGridHorizon(label: 'Drag to steer')
/// ```
class NeonGridHorizon extends StatefulWidget {
  /// Creates a neon-grid horizon.
  const NeonGridHorizon({super.key, this.label = 'Drag to steer', this.color});

  /// Caption shown over the grid.
  final String label;

  /// Recolours the grid; null uses the active palette.
  final Color? color;

  @override
  State<NeonGridHorizon> createState() => _NeonGridHorizonState();
}

class _NeonGridHorizonState extends State<NeonGridHorizon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();
  double _steer = 0;
  bool _dragging = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _nudge(double delta) {
    SpringHaptics.selection();
    setState(() {
      _steer = (_steer + delta).clamp(-1.0, 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: _A11yAdjustable(
            label: widget.label,
            value: _steer < -0.05
                ? 'Steering left'
                : _steer > 0.05
                    ? 'Steering right'
                    : 'Steering straight',
            hint: 'Drag sideways to steer',
            onIncrease: () => _nudge(0.2),
            onDecrease: () => _nudge(-0.2),
            child: child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => setState(() => _dragging = true),
            onHorizontalDragUpdate: (d) => setState(
              () => _steer = (_steer + d.delta.dx / 160).clamp(-1.0, 1.0),
            ),
            onHorizontalDragEnd: (_) {
              SpringHaptics.selection();
              setState(() {
                _dragging = false;
                _steer = 0;
              });
            },
            onHorizontalDragCancel: () => setState(() {
              _dragging = false;
              _steer = 0;
            }),
            child: AnimatedContainer(
              duration: _dragging
                  ? Duration.zero
                  : const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              height: 200,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, _) => RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
                        painter: _NeonGridPainter(
                          _c.value,
                          _steer,
                          context.springPrimary,
                          context.springDeep,
                          context.springAccent,
                          stage: context.springPalette.shades.first,
                        ),
                      )
),
),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12,
                    child: Text(
                      _dragging
                          ? 'Steering ${_steer < -0.05 ? 'left' : _steer > 0.05 ? 'right' : 'straight'}…'
                          : widget.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                      ),
                    ),
                  ),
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

class _NeonGridPainter extends CustomPainter {
  const _NeonGridPainter(
    this.t,
    this.steer,
    this.primary,
    this.deep,
    this.accent, {
    this.stage = const Color(0xFF070B1E),
  });

  final double t;
  final double steer;
  final Color primary;
  final Color deep;
  final Color accent;
  final Color stage;

  @override
  void paint(Canvas canvas, Size size) {
    final horizon = size.height * 0.52;
    final sky = Rect.fromLTWH(0, 0, size.width, horizon);
    canvas.drawRect(
      sky,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          // Solid palette sky — a translucent primary let the page
          // bleed through and washed the horizon out in light mode.
          colors: [_fxDarken(deep, 0.42), deep],
        ).createShader(sky),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, horizon, size.width, size.height - horizon),
      Paint()..color = stage,
    );
    final sunCentre = Offset(size.width * (0.5 + steer * 0.18), horizon - 6);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, horizon));
    canvas.drawCircle(
      sunCentre,
      46,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accent, Color.lerp(accent, primary, 0.45)!],
        ).createShader(Rect.fromCircle(center: sunCentre, radius: 46)),
    );
    for (var i = 0; i < 4; i++) {
      final y = sunCentre.dy + 8 + i * 11;
      canvas.drawRect(
        Rect.fromLTWH(sunCentre.dx - 48, y, 96, 2.5 + i * 1.4),
        Paint()..color = deep.withValues(alpha: 0.85),
      );
    }
    canvas.restore();
    final vanish = Offset(size.width * (0.5 + steer * 0.30), horizon);
    final line = Paint()
      ..color = primary.withValues(alpha: 0.9)
      ..strokeWidth = 1.8
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
    for (var i = -8; i <= 8; i++) {
      canvas.drawLine(
        vanish,
        Offset(size.width / 2 + i * size.width * 0.16, size.height),
        line,
      );
    }
    for (var i = 0; i < 9; i++) {
      final f = ((i + t) / 9) % 1.0;
      final y = horizon + math.pow(f, 2.2) * (size.height - horizon);
      canvas.drawLine(
        Offset(0, y.toDouble()),
        Offset(size.width, y.toDouble()),
        Paint()
          ..color = accent.withValues(alpha: 0.25 + f * 0.65)
          ..strokeWidth = 1 + f * 2.2,
      );
    }
    canvas.drawLine(
      Offset(0, horizon),
      Offset(size.width, horizon),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_NeonGridPainter old) =>
      old.t != t ||
      old.steer != steer ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent ||
      old.stage != stage;
}

/// A jar of glowing fireflies drifting on sine paths. Tap or drag and
/// the whole swarm gathers around your finger, then disperses.
///
/// ```dart
/// const FireflyField(label: 'Tap to gather the fireflies')
/// ```
class FireflyField extends StatefulWidget {
  /// Creates a firefly field.
  const FireflyField({
    super.key,
    this.label = 'Tap to gather the fireflies',
    this.color,
  });

  /// Caption shown at the bottom.
  final String label;

  /// Recolours the glow; null uses the active palette accent.
  final Color? color;

  @override
  State<FireflyField> createState() => _FireflyFieldState();
}

class _FireflyFieldState extends State<FireflyField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();
  Offset? _attractor;
  int _gathers = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _gather() {
    SpringHaptics.light();
    setState(() {
      _gathers++;
      _attractor = const Offset(160, 95);
    });
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _attractor = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: _A11yButton(
            label: widget.label,
            value: _gathers == 0
                ? 'Fireflies drifting'
                : 'Gathered $_gathers times',
            hint: 'Tap or drag and the swarm gathers there',
            onTap: _gather,
            child: child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) {
              SpringHaptics.light();
              setState(() {
                _gathers++;
                _attractor = d.localPosition;
              });
            },
            onPanUpdate: (d) =>
                setState(() => _attractor = d.localPosition),
            onPanEnd: (_) => setState(() => _attractor = null),
            onTapUp: (_) => Future<void>.delayed(
              const Duration(milliseconds: 900),
              () {
                if (mounted) setState(() => _attractor = null);
              },
            ),
            child: Container(
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                // Solid deep palette stage in both themes; fireflies
                // and white caption stay readable on it.
                gradient: _fxStage(context),
                border: _fxStageRim(context),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, _) => RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
                        painter: _FireflyPainter(
                          _c.value,
                          _attractor,
                          context.springAccent,
                          context.springPrimary,
                          count: _isLite(context) ? 18 : 34,
                        ),
                      )
),
),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12,
                    child: Text(
                      _attractor != null
                          ? 'The swarm is gathering…'
                          : _gathers == 0
                              ? widget.label
                              : 'Gathered ×$_gathers — tap again',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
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

class _FireflyPainter extends CustomPainter {
  const _FireflyPainter(this.t, this.attractor, this.accent, this.primary,
      {this.count = 34});

  /// Firefly count; lite quality passes fewer.
  final int count;

  final double t;
  final Offset? attractor;
  final Color accent;
  final Color primary;

  @override
  void paint(Canvas canvas, Size size) {
    final time = t * math.pi * 2;
    for (var i = 0; i < count; i++) {
      final seed = i * 2.399963; // golden angle spread
      final home = Offset(
        size.width * (0.08 + 0.84 * ((i * 37 % 100) / 100)),
        size.height * (0.10 + 0.68 * ((i * 53 % 100) / 100)),
      );
      var p = home +
          Offset(
            math.sin(time * (0.7 + (i % 5) * 0.16) + seed) * 17,
            math.cos(time * (0.9 + (i % 4) * 0.14) + seed * 1.7) * 12,
          );
      if (attractor != null) {
        final orbit = attractor! +
            Offset(
              math.cos(seed + time * 2.2),
              math.sin(seed + time * 2.2),
            ) *
                (16 + (i % 6) * 8);
        p = Offset.lerp(p, orbit, 0.78)!;
      }
      final blink = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(time * 3 + seed * 4));
      final colour = i % 5 == 0 ? primary : accent;
      canvas.drawCircle(
        p,
        8 * blink,
        Paint()
          ..color = colour.withValues(alpha: 0.28 * blink)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(
        p,
        2.4,
        Paint()..color = Color.lerp(colour, Colors.white, 0.45)!,
      );
    }
    if (attractor != null) {
      canvas.drawCircle(
        attractor!,
        26,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white.withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(_FireflyPainter old) =>
      old.t != t ||
      old.attractor != attractor ||
      old.accent != accent ||
      old.primary != primary ||
      old.count != count;
}

/// A rotating kaleidoscope of mirrored petals. Drag in a circle to spin
/// it with real velocity; it coasts and eases back to a gentle idle turn.
///
/// ```dart
/// const KaleidoscopeWheel(label: 'Drag in a circle to spin')
/// ```
class KaleidoscopeWheel extends StatefulWidget {
  /// Creates a kaleidoscope wheel.
  const KaleidoscopeWheel({
    super.key,
    this.label = 'Drag in a circle to spin',
    this.color,
  });

  /// Caption shown under the wheel.
  final String label;

  /// Recolours the petals; null uses the active palette.
  final Color? color;

  @override
  State<KaleidoscopeWheel> createState() => _KaleidoscopeWheelState();
}

class _KaleidoscopeWheelState extends State<KaleidoscopeWheel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..repeat();
  double _spin = 0;
  double _velocity = 0;
  double? _lastAngle;
  bool _dragging = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _angleOf(Offset p, Size size) =>
      math.atan2(p.dy - size.height / 2, p.dx - size.width / 2);

  void _nudge(double delta) {
    SpringHaptics.selection();
    setState(() {
      _velocity = delta;
      _spin += delta * 6;
    });
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) => GlassBox(
          radius: 28,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LayoutBuilder(
                builder: (context, c) {
                  final size = Size(c.maxWidth, 190);
                  return _A11yAdjustable(
                    label: widget.label,
                    value: 'Spin velocity ${_velocity.toStringAsFixed(2)}',
                    hint: 'Drag in a circle to spin',
                    onIncrease: () => _nudge(0.08),
                    onDecrease: () => _nudge(-0.08),
                    child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (d) {
                      setState(() {
                        _dragging = true;
                        _velocity = 0;
                        _lastAngle = _angleOf(d.localPosition, size);
                      });
                    },
                    onPanUpdate: (d) {
                      final a = _angleOf(d.localPosition, size);
                      var delta = a - (_lastAngle ?? a);
                      if (delta > math.pi) delta -= math.pi * 2;
                      if (delta < -math.pi) delta += math.pi * 2;
                      setState(() {
                        _spin += delta;
                        _velocity = delta;
                        _lastAngle = a;
                      });
                    },
                    onPanEnd: (_) {
                      SpringHaptics.selection();
                      setState(() {
                        _dragging = false;
                        _lastAngle = null;
                      });
                    },
                    onPanCancel: () => setState(() {
                      _dragging = false;
                      _lastAngle = null;
                    }),
                    child: SizedBox(
                      height: 190,
                      child: AnimatedBuilder(
                        animation: _c,
                        builder: (context, _) {
                          if (!_dragging && _velocity.abs() > 0.0004) {
                            _spin += _velocity;
                            _velocity *= 0.94;
                          }
                          return RepaintBoundary(
child: SpringDecorative(
child: CustomPaint(
                            painter: _KaleidoPainter(
                              _c.value * math.pi * 2 + _spin,
                              context.springPrimary,
                              context.springDeep,
                              context.springAccent,
                              context.springIsDark,
                            ),
                          )
),
);
                        },
                      ),
                    ),
                  ),
);
                },
              ),
              const SizedBox(height: 10),
              _FxStatus(
                _dragging
                    ? 'Spinning… let go to coast'
                    : _velocity.abs() > 0.004
                        ? 'Coasting…'
                        : widget.label,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KaleidoPainter extends CustomPainter {
  const _KaleidoPainter(
    this.angle,
    this.primary,
    this.deep,
    this.accent,
    this.dark,
  );

  final double angle;
  final Color primary;
  final Color deep;
  final Color accent;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 4;
    canvas.drawCircle(
      centre,
      r,
      Paint()..color = (dark ? Colors.white : deep).withValues(alpha: 0.07),
    );
    final colours = [primary, accent, deep, primary.withValues(alpha: 0.65)];
    const petals = 12;
    for (var i = 0; i < petals; i++) {
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      canvas.rotate(angle + i * math.pi * 2 / petals);
      if (i.isOdd) canvas.scale(1, -1);
      final petal = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(r * 0.42, -r * 0.34, r * 0.94, 0)
        ..quadraticBezierTo(r * 0.42, r * 0.34, 0, 0)
        ..close();
      canvas.drawPath(
        petal,
        Paint()..color = colours[i % colours.length].withValues(alpha: 0.72),
      );
      canvas.drawCircle(
        Offset(r * 0.66, 0),
        r * 0.10,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
      canvas.restore();
    }
    canvas.drawCircle(centre, 15, Paint()..color = accent);
    canvas.drawCircle(
      centre,
      15,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = primary.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(_KaleidoPainter old) =>
      old.angle != angle ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent ||
      old.dark != dark;
}
