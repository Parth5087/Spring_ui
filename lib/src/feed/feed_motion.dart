import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/glass.dart';
import '../core/spring_accessibility.dart';
import '../core/spring_haptics.dart';
import '../core/spring_motion.dart';
import '../theme/spring_palettes.dart';

/// Shine finishes for [SpringTiltShineCard].
enum SpringShineStyle {
  /// Soft light spot that follows the pointer.
  glare,

  /// Reflective metallic band sweeping across the card.
  metallic,

  /// Rainbow holographic foil with glitter.
  holographic,

  /// Nebula glow with twinkling starbursts.
  cosmos,

  /// Holographic sweep under dense glitter.
  galaxy,

  /// Etched metal with crisp diffraction lines.
  etched,

  /// Silver metallic band.
  silver,

  /// Gold metallic band.
  gold,

  /// No shine.
  none,
}

/// Chart shapes for [SpringClipChart].
enum SpringClipChartStyle {
  /// Smooth line revealed by a clip rect.
  line,

  /// Filled area revealed by a clip rect.
  area,

  /// Bars revealed by a clip rect.
  bars,

  /// Grouped bars, two series side by side.
  groupedBars,

  /// Stacked area, two series.
  stackedArea,

  /// Step line.
  stepLine,

  /// Line with dashed target reference line and legend.
  dashedTarget,

  /// Donut pie with centre total.
  donut,

  /// Semicircle gauge pie.
  semicircle,

  /// Compact sparkline, no axes.
  sparkline,

  /// Radar web.
  radar,

  /// Radial gauge with segmented thresholds.
  gauge,

  /// Concentric progress rings.
  rings,

  /// Intensity heatmap grid.
  heatmap,

  /// Conversion funnel with drop-off badges.
  funnel,

  /// OHLC candlesticks.
  candlestick,

  /// Scatter bubbles.
  scatter,
}

/// Expansion targets for [SpringExpandableCard].
enum SpringExpandMode {
  /// Morphs to a near-fullscreen page.
  fullscreen,

  /// Morphs to a centred dialog panel.
  dialog,

  /// Morphs to a bottom sheet panel.
  sheet,

  /// Morphs to custom bounds.
  custom,
}

/// Spring physics presets for [SpringExpandableCard].
enum SpringExpandPhysics {
  /// Fast, minimal overshoot.
  snappy,

  /// Pronounced overshoot.
  bouncy,

  /// Slow, gentle settle.
  gentle,
}

/// Indicator motion for [SpringPullRefresh].
enum SpringPullMotion {
  /// Indicator stays at the edge; content stays in place.
  fixed,

  /// Indicator moves with the pulled content.
  follow,

  /// Follows until fully revealed, then holds at the edge.
  unFollow,
}

/// Indicator appearances for [SpringPullRefresh].
enum SpringPullIndicator {
  classic,
  material,
  cupertino,
  bezier,
  bezierCircle,
  waterDrop,
  waterDropMaterial,
  phoenix,
  taurus,
  delivery,
}

/// Layout position for [SpringPullRefresh].
enum SpringPullPosition { above, behind, custom }

/// OTP choreographies for [SpringFeedOtp].
enum SpringFeedOtpStyle {
  /// Elastic band pulls further back with every digit, then fires.
  slingshot,

  /// Blob mascot hatches, chomps digits, morphs to a verified badge.
  blob,

  /// Cosmic arc flow with glowing slots and autofill bubbles.
  sigil,

  /// Nodes expand into a neural lattice, then collapse to a check.
  nexus,

  /// Burning electric outlines with bolts between filled boxes.
  lightning,

  /// Boxes fill with animated liquid waves.
  liquid,

  /// Boxes scatter into an orbiting circle while verifying.
  motion,

  /// Clean classic slots with scale and fade entry.
  standard,

  /// Slingshot avatar through a widening portal to a profile card.
  slingshotAvatar,

  /// Custom-builder style slots with obscured glyphs.
  custom,
}

/// Snackbar finishes for [SpringSnackBarView] (36 styles).
enum SpringSnackStyle {
  iosToast,
  materialSingleLine,
  nativeAlert,
  slimLine,
  classic,
  frosted,
  minimal,
  gradient,
  floating,
  material,
  ios,
  outlined,
  aurora,
  dynamicIsland,
  cyberpunk,
  brutalist,
  spotlight,
  progressBar,
  ribbon,
  timeline,
  neon,
  glass,
  neumorphic,
  pixel,
  grunge,
  stripe,
  threeDimensional,
  dotted,
  compact,
  pill,
  iconOnly,
  card,
  expanded,
  banner,
  bubble,
  diagonal,
}

/// Semantic type for [SpringSnackBarView].
enum SpringSnackType {
  success,
  error,
  warning,
  info,
  primary,
  secondary,
  dark,
  light,
  gradient,
  custom,
}

/// A 3D card that tilts toward the finger with a solid edge between its
/// faces and a pointer-following shine finish. Drag across it; release
/// springs it flat. Follows the selected palette, or [color] when given.
class SpringTiltShineCard extends StatefulWidget {
  /// Creates a tilt shine card.
  const SpringTiltShineCard({
    super.key,
    this.style = SpringShineStyle.holographic,
    this.title = 'Spring Pass',
    this.subtitle = 'Premium member',
    this.color,
  });

  /// Shine finish.
  final SpringShineStyle style;

  /// Card title.
  final String title;

  /// Card subtitle.
  final String subtitle;

  /// Optional colour override; null follows the selected palette.
  final Color? color;

  @override
  State<SpringTiltShineCard> createState() => _SpringTiltShineCardState();
}

class _SpringTiltShineCardState extends State<SpringTiltShineCard>
    with TickerProviderStateMixin {
  Offset _tilt = Offset.zero;
  Offset _tiltFrom = Offset.zero;
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  /// Springs the card flat on release, with a small overshoot
  /// past flat before it settles (follow-through), instead of
  /// snapping straight to zero.
  late final AnimationController _return = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  )..addListener(() {
      if (!mounted) return;
      final k = Curves.easeOutBack.transform(_return.value);
      setState(() => _tilt = _tiltFrom * (1 - k));
    });

  @override
  void dispose() {
    _spin.dispose();
    _return.dispose();
    super.dispose();
  }

  bool get _reduced =>
      context.springMotion.shouldReduceMotion(context);

  void _update(Offset local, Size size) {
    _return.stop();
    setState(() {
      _tilt = Offset(
        ((local.dx / size.width) - 0.5).clamp(-0.5, 0.5),
        ((local.dy / size.height) - 0.5).clamp(-0.5, 0.5),
      );
    });
  }

  void _release() {
    if (_tilt == Offset.zero) return;
    if (_reduced) {
      setState(() => _tilt = Offset.zero);
      return;
    }
    _tiltFrom = _tilt;
    _return.duration = context.springMotion
        .durationFor(const Duration(milliseconds: 460));
    _return.forward(from: 0);
  }

  void _spinCard() {
    SpringHaptics.selection();
    if (_reduced) {
      _spin.value = 0;
      return;
    }
    _spin.duration = context.springMotion
        .durationFor(const Duration(milliseconds: 1400));
    _spin.forward(from: 0);
  }

  /// Keyboard tilt: arrows lean the card, Enter/Space spins it.
  void _nudge(double dx, double dy) {
    _return.stop();
    setState(() {
      _tilt = Offset(
        (_tilt.dx + dx).clamp(-0.5, 0.5),
        (_tilt.dy + dy).clamp(-0.5, 0.5),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) {
          final primary = context.springPrimary;
          final deep = context.springDeep;
          final accent = context.springAccent;
          final lite =
              context.springQuality == SpringMotionQuality.lite;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                value: widget.subtitle,
                hint: 'Drag to tilt, or use arrow keys',
                child: SpringFocusable(
                  label: widget.title,
                  onActivate: _spinCard,
                  onIncrease: () => _nudge(0.12, -0.12),
                  onDecrease: () => _nudge(-0.12, 0.12),
                  child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = math.min(
                    constraints.maxWidth.isFinite
                        ? constraints.maxWidth
                        : 340.0,
                    340.0,
                  );
                  final size = Size(width, width * 0.60);
                  return Listener(
                    onPointerDown: (e) => _update(e.localPosition, size),
                    onPointerMove: (e) => _update(e.localPosition, size),
                    onPointerUp: (_) => _release(),
                    onPointerCancel: (_) => _release(),
                    child: AnimatedBuilder(
                      animation: _spin,
                      builder: (context, child) {
                        final spin = Curves.easeInOutCubic
                            .transform(_spin.value) *
                            math.pi *
                            2;
                        final matrix = Matrix4.identity()
                          ..setEntry(3, 2, 0.0012)
                          ..rotateX(-_tilt.dy * 0.55)
                          ..rotateY(_tilt.dx * 0.65 + spin);
                        final scale = _tilt == Offset.zero ? 1.0 : 1.03;
                        return Transform.scale(
                          scale: scale,
                          child: Transform(
                            alignment: Alignment.center,
                            transform: matrix,
                            child: child,
                          ),
                        );
                      },
                      child: SizedBox(
                        width: size.width,
                        height: size.height,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Transform.translate(
                                offset: Offset(
                                  -_tilt.dx * 26,
                                  16 - _tilt.dy * 18,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(24),
                                    color: deep.withValues(alpha: 0.35),
                                  ),
                                ),
                              ),
                            ),
                            for (var i = 5; i >= 1; i--)
                              Positioned.fill(
                                child: Transform.translate(
                                  offset: Offset(
                                    _tilt.dx * i * 2.4,
                                    i * 1.1 - _tilt.dy * i * 2.0,
                                  ),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(24),
                                      color: Color.lerp(deep, primary, i / 7),
                                    ),
                                  ),
                                ),
                              ),
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: Stack(
                                  children: [
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [primary, deep],
                                        ),
                                      ),
                                      child: const SizedBox.expand(),
                                    ),
                                    Positioned.fill(
                                      child: RepaintBoundary(
                                        child: SpringDecorative(
                                          child: CustomPaint(
                                            painter: _ShinePainter(
                                              style: widget.style,
                                              tilt: _tilt,
                                              accent: accent,
                                              lite: lite,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Transform.translate(
                                                offset: Offset(
                                                  _tilt.dx * 22,
                                                  _tilt.dy * 22,
                                                ),
                                                child: Icon(
                                                  Icons.bolt_rounded,
                                                  color: accent,
                                                  size: 28,
                                                ),
                                              ),
                                              const Spacer(),
                                              const Icon(
                                                Icons.contactless_rounded,
                                                color: Colors.white70,
                                              ),
                                            ],
                                          ),
                                          const Spacer(),
                                          Text(
                                            widget.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 24,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            widget.subtitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          const Text(
                                            '••••  4242',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: Colors.white,
                                              letterSpacing: 3,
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
                          ],
                        ),
                      ),
                    ),
                  );
                },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: _spinCard,
                icon: const Icon(Icons.threesixty_rounded, size: 18),
                label: const Text('Spin'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ShinePainter extends CustomPainter {
  const _ShinePainter({
    required this.style,
    required this.tilt,
    required this.accent,
    this.lite = false,
  });

  final SpringShineStyle style;
  final Offset tilt;
  final Color accent;

  /// Lite quality: a third of the glitter, wider etched lines.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final spot = Offset(
      size.width * (0.5 + tilt.dx),
      size.height * (0.5 + tilt.dy),
    );
    switch (style) {
      case SpringShineStyle.glare:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Colors.white.withValues(alpha: 0.55),
                Colors.white.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: spot, radius: size.width)),
        );
      case SpringShineStyle.metallic:
        _band(canvas, size, [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: 0.65),
          accent.withValues(alpha: 0.35),
          Colors.white.withValues(alpha: 0),
        ]);
      case SpringShineStyle.holographic:
        _band(canvas, size, [
          const Color(0xFFFF8AD8).withValues(alpha: 0.45),
          const Color(0xFF8AF3FF).withValues(alpha: 0.45),
          const Color(0xFFFFF59D).withValues(alpha: 0.45),
          const Color(0xFFB39DDB).withValues(alpha: 0.45),
        ]);
        _glitter(canvas, size, lite ? 30 : 90);
      case SpringShineStyle.cosmos:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFF7C4DFF).withValues(alpha: 0.55),
                const Color(0xFF00BCD4).withValues(alpha: 0.15),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: spot, radius: size.width)),
        );
        _glitter(canvas, size, lite ? 20 : 60);
      case SpringShineStyle.galaxy:
        _band(canvas, size, [
          const Color(0xFF8AF3FF).withValues(alpha: 0.35),
          const Color(0xFFFF8AD8).withValues(alpha: 0.35),
          Colors.white.withValues(alpha: 0.25),
        ]);
        _glitter(canvas, size, lite ? 50 : 180);
      case SpringShineStyle.silver:
        _band(canvas, size, [
          Colors.white.withValues(alpha: 0),
          const Color(0xFFE8ECF1).withValues(alpha: 0.85),
          const Color(0xFF9AA7B8).withValues(alpha: 0.55),
          Colors.white.withValues(alpha: 0),
        ]);
      case SpringShineStyle.gold:
        _band(canvas, size, [
          Colors.white.withValues(alpha: 0),
          const Color(0xFFFFE29A).withValues(alpha: 0.9),
          const Color(0xFFC9A227).withValues(alpha: 0.6),
          Colors.white.withValues(alpha: 0),
        ]);
      case SpringShineStyle.none:
        break;
      case SpringShineStyle.etched:
        final paint = Paint()
          ..color = Colors.white.withValues(alpha: 0.20)
          ..strokeWidth = 1;
        for (var x = -size.height; x < size.width; x += lite ? 14 : 7) {
          canvas.drawLine(
            Offset(x + tilt.dx * 30, 0),
            Offset(x + size.height + tilt.dx * 30, size.height),
            paint,
          );
        }
        _band(canvas, size, [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: 0.5),
          Colors.white.withValues(alpha: 0),
        ]);
    }
  }

  void _band(Canvas canvas, Size size, List<Color> colors) {
    final shift = tilt.dx * size.width * 1.4;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(
          Rect.fromLTWH(shift - size.width * 0.4, 0, size.width * 1.2,
              size.height),
        ),
    );
  }

  void _glitter(Canvas canvas, Size size, int count) {
    final random = math.Random(42);
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.8);
    for (var i = 0; i < count; i++) {
      final p = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      final r = 0.7 + random.nextDouble() * 1.6;
      canvas.drawCircle(p, r, paint);
      if (i % 9 == 0) {
        canvas.drawLine(
          p + Offset(-r * 3, 0),
          p + Offset(r * 3, 0),
          paint..strokeWidth = 0.8,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ShinePainter old) =>
      old.style != style ||
      old.tilt != tilt ||
      old.accent != accent ||
      old.lite != lite;
}

/// A chart whose entrance is a clip-rect reveal (no per-frame path
/// measuring), with drag scrubbing, a crosshair and an edge-clamped
/// tooltip. Tap replay to watch the reveal again.
class SpringClipChart extends StatefulWidget {
  /// Creates a clip-reveal chart.
  const SpringClipChart({
    super.key,
    this.style = SpringClipChartStyle.area,
    this.points = const [8, 11, 9, 13, 12, 16, 18, 15, 20, 24],
    this.color,
  });

  /// Chart shape.
  final SpringClipChartStyle style;

  /// Data points.
  final List<double> points;

  /// Optional colour override; null follows the selected palette.
  final Color? color;

  @override
  State<SpringClipChart> createState() => _SpringClipChartState();
}

class _SpringClipChartState extends State<SpringClipChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  int? _scrub;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion: the chart rests fully revealed.
    if (context.springMotion.shouldReduceMotion(context)) {
      _reveal.stop();
      _reveal.value = 1;
    }
  }

  @override
  void didUpdateWidget(SpringClipChart old) {
    super.didUpdateWidget(old);
    if (old.style != widget.style) _replay();
    if (_scrub != null && _scrub! >= widget.points.length) {
      _scrub = widget.points.isEmpty ? null : widget.points.length - 1;
    }
  }

  void _replay() {
    if (context.springMotion.shouldReduceMotion(context)) {
      _reveal.value = 1;
      return;
    }
    _reveal.duration = context.springMotion
        .durationFor(const Duration(milliseconds: 900));
    _reveal.forward(from: 0);
  }

  /// Keyboard / screen-reader scrubbing, one point at a time.
  void _step(int delta) {
    if (widget.points.isEmpty) return;
    final next = ((_scrub ?? 0) + delta)
        .clamp(0, widget.points.length - 1);
    if (next != _scrub) {
      SpringHaptics.selection();
      setState(() => _scrub = next);
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  void _scrubAt(Offset local, double width) {
    if (widget.points.isEmpty || width <= 0) return;
    final i = (local.dx / width * widget.points.length)
        .floor()
        .clamp(0, widget.points.length - 1);
    if (i != _scrub) {
      SpringHaptics.selection();
      setState(() => _scrub = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) {
          final lite =
              context.springQuality == SpringMotionQuality.lite;
          final scrubLabel = _scrub == null || widget.points.isEmpty
              ? 'No point selected'
              : 'Point ${_scrub! + 1} of ${widget.points.length}: '
                  '${widget.points[_scrub!].toStringAsFixed(0)}';
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                value: scrubLabel,
                hint: 'Drag to scrub, or use arrow keys',
                child: SpringFocusable(
                  label: '${widget.style.name} chart',
                  onActivate: _replay,
                  onIncrease: () => _step(1),
                  onDecrease: () => _step(-1),
                  child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth.isFinite
                      ? constraints.maxWidth
                      : 340.0;
                  return GestureDetector(
                    onHorizontalDragStart: (d) =>
                        _scrubAt(d.localPosition, width),
                    onHorizontalDragUpdate: (d) =>
                        _scrubAt(d.localPosition, width),
                    // The scrubbed value stays after release so the
                    // reader can keep it; Replay clears the reveal,
                    // not the reading.
                    onHorizontalDragEnd: (_) {},
                    onHorizontalDragCancel: () {},
                    onTapDown: (d) => _scrubAt(d.localPosition, width),
                    excludeFromSemantics: true,
                    child: RepaintBoundary(
                      child: SpringDecorative(
                        child: AnimatedBuilder(
                      animation: _reveal,
                      builder: (context, _) => CustomPaint(
                        size: Size(width, 180),
                        painter: _ClipChartPainter(
                          points: widget.points,
                          style: widget.style,
                          progress:
                              Curves.easeOutCubic.transform(_reveal.value),
                          scrub: _scrub,
                          primary: context.springPrimary,
                          deep: context.springDeep,
                          accent: context.springAccent,
                          ink: context.springInk,
                          grid: context.springInk.withValues(alpha: 0.12),
                          lite: lite,
                        ),
                      ),
                        ),
                      ),
                    ),
                  );
                },
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                    _scrub == null || widget.points.isEmpty
                        ? 'Drag to scrub'
                        : 'Point ${_scrub! + 1}: '
                            '${widget.points[_scrub!].toStringAsFixed(0)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.springSubInk),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _replay,
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: const Text('Replay'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ClipChartPainter extends CustomPainter {
  const _ClipChartPainter({
    required this.points,
    required this.style,
    required this.progress,
    required this.scrub,
    required this.primary,
    required this.deep,
    required this.accent,
    required this.ink,
    required this.grid,
    this.lite = false,
  });

  final List<double> points;
  final SpringClipChartStyle style;
  final double progress;
  final int? scrub;
  final Color primary;
  final Color deep;
  final Color accent;
  final Color ink;
  final Color grid;

  /// Lite quality: sparser dashed grid.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    // Degenerate data must not crash the painter: an empty or
    // single-point series simply draws nothing to scrub.
    if (points.length < 2 || size.width <= 16) return;
    final plot = Rect.fromLTWH(8, 24, size.width - 16, size.height - 44);
    final maxV = math.max(points.reduce(math.max) * 1.15, 1.0);
    Offset at(int i) => Offset(
          plot.left + plot.width * i / (points.length - 1),
          plot.bottom - plot.height * points[i] / maxV,
        );
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var r = 0; r <= 3; r++) {
      final y = plot.top + plot.height * r / 3;
      for (var x = plot.left; x < plot.right; x += lite ? 20 : 10) {
        canvas.drawLine(Offset(x, y), Offset(x + 5, y), gridPaint);
      }
    }
    if (style != SpringClipChartStyle.line &&
        style != SpringClipChartStyle.area &&
        style != SpringClipChartStyle.bars) {
      _paintExtra(canvas, size, plot, maxV);
      if (scrub != null) _paintScrub(canvas, size, plot, maxV, at);
      return;
    }
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(
        plot.left - 4,
        0,
        plot.left + plot.width * progress + 4,
        size.height,
      ),
    );
    if (style == SpringClipChartStyle.bars) {
      final slot = plot.width / points.length;
      for (var i = 0; i < points.length; i++) {
        final h = plot.height * points[i] / maxV;
        final bar = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            plot.left + slot * i + slot * 0.18,
            plot.bottom - h,
            slot * 0.64,
            h,
          ),
          const Radius.circular(6),
        );
        canvas.drawRRect(
          bar,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [primary, deep],
            ).createShader(bar.outerRect),
        );
      }
    } else {
      final path = Path()..moveTo(at(0).dx, at(0).dy);
      for (var i = 1; i < points.length; i++) {
        final prev = at(i - 1);
        final cur = at(i);
        final mid = Offset((prev.dx + cur.dx) / 2, (prev.dy + cur.dy) / 2);
        path.quadraticBezierTo(prev.dx, prev.dy, mid.dx, mid.dy);
        if (i == points.length - 1) path.lineTo(cur.dx, cur.dy);
      }
      if (style == SpringClipChartStyle.area) {
        final fill = Path.from(path)
          ..lineTo(plot.right, plot.bottom)
          ..lineTo(plot.left, plot.bottom)
          ..close();
        canvas.drawPath(
          fill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                primary.withValues(alpha: 0.45),
                primary.withValues(alpha: 0.02),
              ],
            ).createShader(plot),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      for (var i = 0; i < points.length; i++) {
        canvas.drawCircle(at(i), 3.5, Paint()..color = accent);
      }
    }
    canvas.restore();
    if (scrub != null) {
      final p = style == SpringClipChartStyle.bars
          ? Offset(
              plot.left +
                  plot.width / points.length * (scrub! + 0.5),
              plot.bottom -
                  plot.height * points[scrub!] / maxV,
            )
          : at(scrub!);
      canvas.drawLine(
        Offset(p.dx, plot.top),
        Offset(p.dx, plot.bottom),
        Paint()
          ..color = accent.withValues(alpha: 0.7)
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(p, 7, Paint()..color = accent);
      canvas.drawCircle(p, 3.5, Paint()..color = Colors.white);
      final label = points[scrub!].toStringAsFixed(0);
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final tipX = (p.dx - tp.width / 2 - 8)
          .clamp(0.0, size.width - tp.width - 16);
      final tip = RRect.fromRectAndRadius(
        Rect.fromLTWH(tipX, 0, tp.width + 16, 24),
        const Radius.circular(12),
      );
      canvas.drawRRect(tip, Paint()..color = deep);
      tp.paint(canvas, Offset(tipX + 8, 4));
    }
  }

  void _paintScrub(
    Canvas canvas,
    Size size,
    Rect plot,
    double maxV,
    Offset Function(int) at,
  ) {
    final p = at(scrub!);
    canvas.drawLine(
      Offset(p.dx, plot.top),
      Offset(p.dx, plot.bottom),
      Paint()
        ..color = accent.withValues(alpha: 0.7)
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(p, 7, Paint()..color = accent);
    canvas.drawCircle(p, 3.5, Paint()..color = Colors.white);
  }

  void _paintExtra(Canvas canvas, Size size, Rect plot, double maxV) {
    final cols = [primary, accent, deep, const Color(0xFF34D399),
      const Color(0xFFFF8A65)];
    final centre = plot.center;
    final total = points.reduce((a, b) => a + b);
    void label(String text, Offset o, Color c, double fs) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: c,
            fontSize: fs,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
    }

    switch (style) {
      case SpringClipChartStyle.groupedBars:
      case SpringClipChartStyle.stackedArea:
      case SpringClipChartStyle.stepLine:
      case SpringClipChartStyle.dashedTarget:
      case SpringClipChartStyle.sparkline:
        final slot = plot.width / points.length;
        if (style == SpringClipChartStyle.groupedBars) {
          for (var i = 0; i < points.length; i++) {
            for (var k = 0; k < 2; k++) {
              final v = k == 0 ? points[i] : points[i] * 0.62;
              final h = plot.height * v / maxV * progress;
              canvas.drawRRect(
                RRect.fromRectAndRadius(
                  Rect.fromLTWH(
                    plot.left + slot * i + slot * (0.08 + k * 0.42),
                    plot.bottom - h,
                    slot * 0.36,
                    h,
                  ),
                  const Radius.circular(5),
                ),
                Paint()..color = cols[k],
              );
            }
          }
        } else {
          Offset at2(int i, double f) => Offset(
                plot.left + plot.width * i / (points.length - 1),
                plot.bottom - plot.height * points[i] * f / maxV,
              );
          canvas.save();
          canvas.clipRect(
            Rect.fromLTRB(plot.left, 0,
                plot.left + plot.width * progress, size.height),
          );
          if (style == SpringClipChartStyle.stackedArea) {
            for (final f in [1.0, 0.55]) {
              final path = Path()..moveTo(at2(0, f).dx, at2(0, f).dy);
              for (var i = 1; i < points.length; i++) {
                path.lineTo(at2(i, f).dx, at2(i, f).dy);
              }
              path
                ..lineTo(plot.right, plot.bottom)
                ..lineTo(plot.left, plot.bottom)
                ..close();
              canvas.drawPath(
                path,
                Paint()
                  ..color = (f == 1.0 ? primary : accent)
                      .withValues(alpha: 0.45),
              );
            }
          } else {
            final path = Path()..moveTo(at2(0, 1).dx, at2(0, 1).dy);
            for (var i = 1; i < points.length; i++) {
              if (style == SpringClipChartStyle.stepLine) {
                path.lineTo(at2(i, 1).dx, at2(i - 1, 1).dy);
              }
              path.lineTo(at2(i, 1).dx, at2(i, 1).dy);
            }
            canvas.drawPath(
              path,
              Paint()
                ..color = primary
                ..style = PaintingStyle.stroke
                ..strokeWidth =
                    style == SpringClipChartStyle.sparkline ? 2.4 : 3
                ..strokeCap = StrokeCap.round,
            );
            if (style == SpringClipChartStyle.dashedTarget) {
              final y = plot.bottom - plot.height * 0.78;
              for (var x = plot.left; x < plot.right; x += 12) {
                canvas.drawLine(
                  Offset(x, y),
                  Offset(x + 7, y),
                  Paint()
                    ..color = accent
                    ..strokeWidth = 2,
                );
              }
              label('Goal', Offset(plot.left + 22, y - 12), accent, 12);
            }
          }
          canvas.restore();
        }
        // Legend pills.
        for (var k = 0; k < 2; k++) {
          final o = Offset(plot.left + 10 + k * 92, 12);
          canvas.drawCircle(o, 5, Paint()..color = cols[k]);
          label(k == 0 ? 'Series A' : 'Series B',
              o + const Offset(38, 0), ink, 11);
        }
      case SpringClipChartStyle.donut:
      case SpringClipChartStyle.semicircle:
        final r = math.min(plot.width, plot.height) / 2 - 6;
        final rect = Rect.fromCircle(center: centre, radius: r);
        var start = -math.pi / 2;
        final sweepTotal =
            (style == SpringClipChartStyle.donut ? math.pi * 2 : math.pi) *
                progress;
        final slices = [54.0, 28.0, 18.0];
        for (var i = 0; i < slices.length; i++) {
          final sweep = sweepTotal * slices[i] / 100;
          canvas.drawArc(
            rect,
            start,
            sweep - 0.04,
            false,
            Paint()
              ..color = cols[i]
              ..style = PaintingStyle.stroke
              ..strokeWidth = 26
              ..strokeCap = StrokeCap.butt,
          );
          start += sweep;
        }
        label(
          style == SpringClipChartStyle.donut ? '54%' : '72%',
          centre,
          ink,
          22,
        );
      case SpringClipChartStyle.radar:
        final r = plot.height / 2 - 8;
        for (var ring = 1; ring <= 3; ring++) {
          final path = Path();
          for (var i = 0; i <= 6; i++) {
            final a = -math.pi / 2 + i * math.pi / 3;
            final o = centre +
                Offset(math.cos(a), math.sin(a)) * (r * ring / 3);
            i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
          }
          canvas.drawPath(
            path,
            Paint()
              ..color = grid
              ..style = PaintingStyle.stroke,
          );
        }
        final data = Path();
        for (var i = 0; i <= 6; i++) {
          final a = -math.pi / 2 + i * math.pi / 3;
          final v = points[i % points.length] / maxV * progress;
          final o = centre + Offset(math.cos(a), math.sin(a)) * (r * v);
          i == 0 ? data.moveTo(o.dx, o.dy) : data.lineTo(o.dx, o.dy);
        }
        canvas.drawPath(
          data,
          Paint()..color = primary.withValues(alpha: 0.35),
        );
        canvas.drawPath(
          data,
          Paint()
            ..color = primary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
      case SpringClipChartStyle.gauge:
        final r = plot.width / 3;
        final rect = Rect.fromCircle(
          center: Offset(centre.dx, plot.bottom - 10),
          radius: r,
        );
        for (var i = 0; i < 3; i++) {
          canvas.drawArc(
            rect,
            math.pi + i * math.pi / 3,
            math.pi / 3 - 0.05,
            false,
            Paint()
              ..color = cols[i].withValues(alpha: 0.35)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 18,
          );
        }
        canvas.drawArc(
          rect,
          math.pi,
          math.pi * 0.72 * progress,
          false,
          Paint()
            ..color = primary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 18
            ..strokeCap = StrokeCap.round,
        );
        label('72', Offset(centre.dx, plot.bottom - 34), ink, 26);
      case SpringClipChartStyle.rings:
        for (var i = 0; i < 3; i++) {
          final r = 58.0 - i * 17;
          final rect = Rect.fromCircle(center: centre, radius: r);
          canvas.drawArc(
            rect,
            0,
            math.pi * 2,
            false,
            Paint()
              ..color = cols[i].withValues(alpha: 0.18)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 11,
          );
          canvas.drawArc(
            rect,
            -math.pi / 2,
            math.pi * 2 * (0.85 - i * 0.18) * progress,
            false,
            Paint()
              ..color = cols[i]
              ..style = PaintingStyle.stroke
              ..strokeWidth = 11
              ..strokeCap = StrokeCap.round,
          );
        }
      case SpringClipChartStyle.heatmap:
        const colsN = 10;
        const rowsN = 5;
        final cw = plot.width / colsN;
        final ch = plot.height / rowsN;
        final rnd = math.Random(7);
        for (var y = 0; y < rowsN; y++) {
          for (var x = 0; x < colsN; x++) {
            final v = rnd.nextDouble();
            if ((x + y * colsN) / (colsN * rowsN) > progress) continue;
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(
                  plot.left + x * cw + 2,
                  plot.top + y * ch + 2,
                  cw - 4,
                  ch - 4,
                ),
                const Radius.circular(5),
              ),
              Paint()
                ..color = primary.withValues(alpha: 0.12 + v * 0.8),
            );
          }
        }
      case SpringClipChartStyle.funnel:
        final stages = [100.0, 72.0, 48.0, 30.0];
        for (var i = 0; i < stages.length; i++) {
          final w = plot.width * stages[i] / 100 * progress;
          final h = plot.height / stages.length - 8;
          final rect = Rect.fromLTWH(
            centre.dx - w / 2,
            plot.top + i * (h + 8),
            w,
            h,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(8)),
            Paint()..color = cols[i],
          );
          label('${stages[i].round()}%', rect.center, Colors.white, 13);
        }
      case SpringClipChartStyle.candlestick:
        final slot = plot.width / points.length;
        for (var i = 0; i < points.length; i++) {
          final open = points[i];
          final close = i + 1 < points.length ? points[i + 1] : open + 2;
          final up = close >= open;
          final c = up ? const Color(0xFF34D399) : const Color(0xFFFF6B6B);
          final x = plot.left + slot * (i + 0.5);
          double yOf(double v) =>
              plot.bottom - plot.height * v / maxV * progress;
          canvas.drawLine(
            Offset(x, yOf(math.max(open, close) + 2)),
            Offset(x, yOf(math.min(open, close) - 2)),
            Paint()
              ..color = c
              ..strokeWidth = 2,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTRB(
                x - slot * 0.28,
                yOf(math.max(open, close)),
                x + slot * 0.28,
                yOf(math.min(open, close)),
              ),
              const Radius.circular(3),
            ),
            Paint()..color = c,
          );
        }
      case SpringClipChartStyle.scatter:
        final rnd = math.Random(11);
        for (var i = 0; i < 26; i++) {
          if (i / 26 > progress) break;
          final o = Offset(
            plot.left + rnd.nextDouble() * plot.width,
            plot.top + rnd.nextDouble() * plot.height,
          );
          canvas.drawCircle(
            o,
            4 + rnd.nextDouble() * 9,
            Paint()..color = cols[i % cols.length].withValues(alpha: 0.55),
          );
        }
      default:
        break;
    }
    if (total == 0) return;
  }

  @override
  bool shouldRepaint(_ClipChartPainter old) =>
      old.progress != progress ||
      old.scrub != scrub ||
      old.style != style ||
      old.points != points ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent ||
      old.ink != ink ||
      old.grid != grid ||
      old.lite != lite;
}

/// A card that morphs into a fullscreen page, dialog or sheet with
/// spring overshoot: position, size, corner radius and colour travel
/// together, shared title and icon scale with it, and dragging the
/// expanded view down sends it home.
class SpringExpandableCard extends StatefulWidget {
  /// Creates an expandable card.
  const SpringExpandableCard({
    super.key,
    this.mode = SpringExpandMode.fullscreen,
    this.physics = SpringExpandPhysics.bouncy,
    this.title = 'Aurora Trip',
    this.subtitle = 'Tap to expand · drag down to close',
    this.color,
  });

  /// Expansion target.
  final SpringExpandMode mode;

  /// Spring physics preset.
  final SpringExpandPhysics physics;

  /// Card title.
  final String title;

  /// Card subtitle.
  final String subtitle;

  /// Optional colour override; null follows the selected palette.
  final Color? color;

  @override
  State<SpringExpandableCard> createState() => _SpringExpandableCardState();
}

class _SpringExpandableCardState extends State<SpringExpandableCard>
    with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  double _drag = 0;
  double _dragFrom = 0;

  /// Springs a released drag back home instead of snapping the
  /// card to zero offset in one frame.
  late final AnimationController _dragReturn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  )..addListener(() {
      if (!mounted) return;
      final k = Curves.easeOutBack.transform(_dragReturn.value);
      setState(() => _drag = _dragFrom * (1 - k));
    });

  @override
  void dispose() {
    _c.dispose();
    _dragReturn.dispose();
    super.dispose();
  }

  bool get _reduced =>
      context.springMotion.shouldReduceMotion(context);

  void _toggle() {
    SpringHaptics.selection();
    _dragReturn.stop();
    _drag = 0;
    if (_reduced) {
      // Settled end state, no morph travel.
      _c.value = _c.value > 0.5 ? 0 : 1;
      return;
    }
    if (_c.value > 0.5) {
      _c.animateTo(
        0,
        curve: Curves.easeOutCubic,
        duration: context.springMotion
            .durationFor(const Duration(milliseconds: 480)),
      );
    } else {
      _c.animateTo(
        1,
        curve: switch (widget.physics) {
          SpringExpandPhysics.snappy => Curves.easeOutCubic,
          SpringExpandPhysics.bouncy => Curves.easeOutBack,
          SpringExpandPhysics.gentle => Curves.easeInOutCubic,
        },
        duration: context.springMotion.durationFor(
          switch (widget.physics) {
            SpringExpandPhysics.snappy =>
              const Duration(milliseconds: 380),
            SpringExpandPhysics.bouncy =>
              const Duration(milliseconds: 650),
            SpringExpandPhysics.gentle =>
              const Duration(milliseconds: 900),
          },
        ),
      );
    }
  }

  void _endDrag(double velocity) {
    if (_drag > 90 || velocity > 700) {
      SpringHaptics.impact();
      if (_reduced) {
        setState(() => _drag = 0);
        _c.value = 0;
        return;
      }
      _c.animateTo(
        0,
        curve: Curves.easeOutCubic,
        duration: context.springMotion
            .durationFor(const Duration(milliseconds: 480)),
      );
    }
    if (_drag == 0) return;
    if (_reduced) {
      setState(() => _drag = 0);
      return;
    }
    _dragFrom = _drag;
    _dragReturn.duration = context.springMotion
        .durationFor(const Duration(milliseconds: 420));
    _dragReturn.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) {
          // Large text needs a taller expanded card, or the body
          // and chips overflow the fixed target height.
          final textScale =
              MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
          final targetHeight = switch (widget.mode) {
                SpringExpandMode.fullscreen => 420.0,
                SpringExpandMode.dialog => 300.0,
                SpringExpandMode.sheet => 340.0,
                SpringExpandMode.custom => 260.0,
              } *
              textScale;
          return AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value.clamp(0.0, 1.15);
              final eased = t.clamp(0.0, 1.0);
              final height = ui.lerpDouble(120, targetHeight, eased)!;
              final radius = ui.lerpDouble(24, 12, eased)!;
              final widthFactor = switch (widget.mode) {
                SpringExpandMode.dialog => ui.lerpDouble(1, 0.86, eased)!,
                SpringExpandMode.custom => ui.lerpDouble(1, 0.72, eased)!,
                _ => 1.0,
              };
              return Align(
                alignment: widget.mode == SpringExpandMode.sheet
                    ? Alignment.bottomCenter
                    : Alignment.center,
                child: FractionallySizedBox(
                  widthFactor: widthFactor,
                  child: Semantics(
                    value: eased > 0.5 ? 'Expanded' : 'Collapsed',
                    hint: eased > 0.5
                        ? 'Double tap or drag down to close'
                        : 'Double tap to expand',
                    child: SpringFocusable(
                      label: widget.title,
                      onActivate: _toggle,
                      child: GestureDetector(
                    onTap: _toggle,
                    excludeFromSemantics: true,
                    // Only claim vertical drags once expanded, so a
                    // collapsed card never blocks page scrolling.
                    onVerticalDragUpdate: eased > 0.5
                        ? (d) {
                            _dragReturn.stop();
                            setState(() => _drag =
                                (_drag + d.delta.dy).clamp(0.0, 220.0));
                          }
                        : null,
                    onVerticalDragEnd: eased > 0.5
                        ? (d) => _endDrag(d.primaryVelocity ?? 0)
                        : null,
                    onVerticalDragCancel:
                        eased > 0.5 ? () => _endDrag(0) : null,
                    child: Transform.translate(
                      offset: Offset(0, _drag),
                      child: Container(
                        height: height,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(radius),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              context.springPrimary,
                              context.springDeep,
                            ],
                          ),
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.explore_rounded,
                                  color: context.springAccent,
                                  size: ui.lerpDouble(30, 44, eased),
                                ),
                                const Spacer(),
                                Icon(
                                  eased > 0.5
                                      ? Icons.close_rounded
                                      : Icons.open_in_full_rounded,
                                  color: Colors.white70,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: ui.lerpDouble(20, 30, eased),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              widget.subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70),
                            ),
                            if (eased > 0.35) ...[
                              const SizedBox(height: 18),
                              Opacity(
                                opacity:
                                    ((eased - 0.35) / 0.65).clamp(0.0, 1.0),
                                child: const Text(
                                  'The same card, grown into a page. '
                                  'Shared elements travelled with the '
                                  'morph instead of cross-fading, and a '
                                  'drag down hands its speed to the '
                                  'collapse.',
                                  maxLines: 6,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Wrap(
                                spacing: 8,
                                children: [
                                  for (final chip in const [
                                    'Spring physics',
                                    'Drag to dismiss',
                                    'Shared elements',
                                  ])
                                    Chip(
                                      label: Text(chip),
                                      backgroundColor:
                                          Colors.white.withValues(
                                        alpha: 0.18,
                                      ),
                                      labelStyle: const TextStyle(
                                        color: Colors.white,
                                      ),
                                      side: BorderSide.none,
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Pull-to-refresh with three indicator motions: [SpringPullMotion.fixed]
/// stays at the edge, [SpringPullMotion.follow] rides the content, and
/// [SpringPullMotion.unFollow] follows until fully revealed, then holds
/// at the edge while the content keeps moving. Drag the list down.
class SpringPullRefresh extends StatefulWidget {
  /// Creates a pull-to-refresh demo surface.
  const SpringPullRefresh({
    super.key,
    this.motion = SpringPullMotion.unFollow,
    this.indicator = SpringPullIndicator.classic,
    this.position = SpringPullPosition.above,
    this.color,
  });

  /// Indicator motion style.
  final SpringPullMotion motion;

  /// Indicator appearance.
  final SpringPullIndicator indicator;

  /// Layout position.
  final SpringPullPosition position;

  /// Optional colour override; null follows the selected palette.
  final Color? color;

  @override
  State<SpringPullRefresh> createState() => _SpringPullRefreshState();
}

class _SpringPullRefreshState extends State<SpringPullRefresh>
    with SingleTickerProviderStateMixin {
  double _pull = 0;
  bool _refreshing = false;
  bool _done = false;
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  static const double _extent = 64;
  static const double _trigger = 84;

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  bool get _reduced =>
      context.springMotion.shouldReduceMotion(context);

  /// Programmatic refresh: the keyboard / screen-reader path,
  /// which cannot pull.
  void _refreshNow() {
    if (_refreshing) return;
    setState(() => _pull = _trigger);
    _release();
  }

  Future<void> _release() async {
    if (_pull >= _trigger && !_refreshing) {
      final reduced = _reduced;
      setState(() {
        _refreshing = true;
        _done = false;
        _pull = _extent;
      });
      // Reduced motion: the indicator rests instead of spinning,
      // and the refresh settles without the long waits.
      if (!reduced) _spin.repeat();
      SpringHaptics.impact();
      await Future<void>.delayed(
        reduced
            ? Duration.zero
            : context.springMotion
                .durationFor(const Duration(milliseconds: 1300)),
      );
      if (!mounted) return;
      _spin.stop();
      setState(() {
        _refreshing = false;
        _done = true;
      });
      SpringHaptics.success();
      await Future<void>.delayed(
        reduced
            ? Duration.zero
            : context.springMotion
                .durationFor(const Duration(milliseconds: 650)),
      );
      if (!mounted) return;
      setState(() {
        _done = false;
        _pull = 0;
      });
    } else if (!_refreshing) {
      setState(() => _pull = 0);
    }
  }

  Widget? _indicatorIcon(BuildContext context, double revealed) {
    final icon = switch (widget.indicator) {
      SpringPullIndicator.classic => null,
      SpringPullIndicator.material => Icons.arrow_downward_rounded,
      SpringPullIndicator.cupertino => Icons.more_horiz_rounded,
      SpringPullIndicator.bezier => Icons.waves_rounded,
      SpringPullIndicator.bezierCircle => Icons.circle_outlined,
      SpringPullIndicator.waterDrop => Icons.water_drop_rounded,
      SpringPullIndicator.waterDropMaterial => Icons.opacity_rounded,
      SpringPullIndicator.phoenix => Icons.local_fire_department_rounded,
      SpringPullIndicator.taurus => Icons.pets_rounded,
      SpringPullIndicator.delivery => Icons.delivery_dining_rounded,
    };
    if (icon == null) return null;
    return Transform.rotate(
      angle: _refreshing ? 0 : revealed * math.pi,
      child: Icon(icon, color: Colors.white),
    );
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) {
          final revealed = (_pull / _extent).clamp(0.0, 1.0);
          final indicatorY = switch (widget.motion) {
            SpringPullMotion.fixed => 10.0,
            SpringPullMotion.follow => _pull - _extent + 10,
            // Follows the content until fully revealed, then holds
            // at the edge while the content keeps moving.
            SpringPullMotion.unFollow =>
              math.min(_pull, _extent) - _extent + 10,
          };
          final contentY =
              widget.motion == SpringPullMotion.fixed ? 0.0 : _pull;
          final status = _refreshing
              ? 'Refreshing'
              : _done
                  ? 'Updated just now'
                  : _pull >= _trigger
                      ? 'Release to refresh'
                      : 'Pull down to refresh';
          return Semantics(
            value: status,
            liveRegion: _refreshing || _done,
            hint: 'Drag down, or double tap to refresh',
            child: SpringFocusable(
              label: 'Pull to refresh',
              onActivate: _refreshNow,
              child: GestureDetector(
            onVerticalDragUpdate: (d) {
              if (_refreshing) return;
              setState(() {
                _pull = (_pull + d.delta.dy * 0.55).clamp(0.0, 150.0);
                _done = false;
              });
            },
            onVerticalDragEnd: (_) => _release(),
            // A cancelled drag must not leave the surface pulled.
            onVerticalDragCancel: _release,
            excludeFromSemantics: true,
            child: Container(
              height: 300,
              decoration: BoxDecoration(
                color: context.springSurface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: context.springInk.withValues(alpha: 0.10),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  children: [
                    Positioned(
                      top: indicatorY,
                      left: 0,
                      right: 0,
                      child: Opacity(
                        opacity: _refreshing || _done
                            ? 1
                            : revealed.clamp(0.0, 1.0),
                        child: Center(
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: context.springFlood,
                            ),
                            child: _done
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                  )
                                : _indicatorIcon(context, revealed) ??
                                    AnimatedBuilder(
                                    animation: _spin,
                                    builder: (context, child) =>
                                        Transform.rotate(
                                      angle: _refreshing
                                          ? _spin.value * math.pi * 2
                                          : revealed * math.pi * 1.6,
                                      child: child,
                                    ),
                                    child: const Icon(
                                      Icons.refresh_rounded,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, contentY),
                      child: Column(
                        children: [
                          const SizedBox(height: 14),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                            _refreshing
                                ? 'Refreshing…'
                                : _done
                                    ? 'Updated just now'
                                    : _pull >= _trigger
                                        ? 'Release to refresh'
                                        : 'Pull down',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: context.springSubInk,
                              fontWeight: FontWeight.w600,
                            ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (var i = 0; i < 4; i++)
                            Container(
                              margin: const EdgeInsets.fromLTRB(
                                  16, 0, 16, 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: context.springOpaqueCard,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: context.springPrimary
                                        .withValues(alpha: 0.18),
                                    child: Icon(
                                      Icons.route_rounded,
                                      color: context.springPrimary,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Route ${i + 1} update',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: context.springInk,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${i + 2}m',
                                    style: TextStyle(
                                      color: context.springSubInk,
                                    ),
                                  ),
                                ],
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
            ),
          );
        },
      ),
    );
  }
}

/// A four-digit OTP entry with ten choreographies. Tap the keypad;
/// `1234` verifies with the style's finale, anything else shakes as an
/// error. Follows the selected palette, or [color] when given.
class SpringFeedOtp extends StatefulWidget {
  /// Creates a feed OTP entry.
  const SpringFeedOtp({
    super.key,
    this.style = SpringFeedOtpStyle.slingshot,
    this.color,
    this.onVerified,
  });

  /// Choreography style.
  final SpringFeedOtpStyle style;

  /// Optional colour override; null follows the selected palette.
  final Color? color;

  /// Called when the correct code is entered.
  final VoidCallback? onVerified;

  @override
  State<SpringFeedOtp> createState() => _SpringFeedOtpState();
}

enum _OtpPhase { entering, verifying, success, error }

class _SpringFeedOtpState extends State<SpringFeedOtp>
    with TickerProviderStateMixin {
  String _code = '';
  _OtpPhase _phase = _OtpPhase.entering;
  late final AnimationController _fx = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  Timer? _timer;

  @override
  void didUpdateWidget(SpringFeedOtp old) {
    super.didUpdateWidget(old);
    if (old.style != widget.style) _reset();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fx.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _code = '';
      _phase = _OtpPhase.entering;
    });
    _fx.reset();
  }

  bool get _reduced =>
      context.springMotion.shouldReduceMotion(context);

  void _tap(String key) {
    if (_phase == _OtpPhase.verifying || _phase == _OtpPhase.success) {
      return;
    }
    SpringHaptics.selection();
    setState(() {
      _phase = _OtpPhase.entering;
      if (key == '⌫') {
        if (_code.isNotEmpty) {
          _code = _code.substring(0, _code.length - 1);
        }
      } else if (_code.length < 4) {
        _code += key;
      }
    });
    if (_code.length == 4) _verify();
  }

  void _verify() {
    setState(() => _phase = _OtpPhase.verifying);
    if (_reduced) {
      // Settled finale frame, no choreography travel.
      _fx.value = 1;
    } else {
      _fx.duration = context.springMotion
          .durationFor(const Duration(milliseconds: 1100));
      _fx.forward(from: 0);
    }
    _timer = Timer(
      _reduced
          ? Duration.zero
          : context.springMotion
              .durationFor(const Duration(milliseconds: 1150)),
      () {
        if (!mounted) return;
        if (_code == '1234') {
          setState(() => _phase = _OtpPhase.success);
          SpringHaptics.success();
          widget.onVerified?.call();
        } else {
          setState(() => _phase = _OtpPhase.error);
          if (!_reduced) {
            _shake.duration = context.springMotion
                .durationFor(const Duration(milliseconds: 420));
            _shake.forward(from: 0);
          }
          SpringHaptics.warning();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) {
          final lite =
              context.springQuality == SpringMotionQuality.lite;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: Listenable.merge([_fx, _shake]),
                builder: (context, _) {
                  final shakeX = _phase == _OtpPhase.error
                      ? math.sin(_shake.value * math.pi * 6) *
                          10 *
                          (1 - _shake.value)
                      : 0.0;
                  return Transform.translate(
                    offset: Offset(shakeX, 0),
                    child: SizedBox(
                      height: 150,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: RepaintBoundary(
                              child: SpringDecorative(
                                child: CustomPaint(
                                  painter: _OtpFxPainter(
                                    style: widget.style,
                                    phase: _phase,
                                    t: _fx.value,
                                    filled: _code.length,
                                    primary: context.springPrimary,
                                    deep: context.springDeep,
                                    accent: context.springAccent,
                                    lite: lite,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_phase == _OtpPhase.success)
                            SpringDecorative(
                              child: _successBadge(context),
                            )
                          else
                            Semantics(
                              label: 'Verification code',
                              value: '${_code.length} of 4 digits entered',
                              child: SpringDecorative(
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    for (var i = 0; i < 4; i++)
                                      _slot(context, i),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  switch (_phase) {
                    _OtpPhase.entering => 'Enter 1234 to verify',
                    _OtpPhase.verifying => 'Verifying…',
                    _OtpPhase.success => 'Verified & secured',
                    _OtpPhase.error => 'Wrong code — try 1234',
                  },
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _phase == _OtpPhase.error
                        ? Colors.redAccent
                        : context.springSubInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final key in const [
                    '1', '2', '3', '4', '5', '6', '7', '8', '9', '⌫', '0',
                  ])
                    _key(context, key),
                  _key(context, '↺', onTap: _reset),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _successBadge(BuildContext context) {
    final scale = 0.6 + 0.4 * Curves.easeOutBack.transform(
      (_fx.value).clamp(0.0, 1.0),
    );
    return Transform.scale(
      scale: scale,
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFF34D399), Color(0xFF059669)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF34D399).withValues(alpha: 0.45),
              blurRadius: 24,
            ),
          ],
        ),
        child: const Icon(
          Icons.check_rounded,
          color: Colors.white,
          size: 42,
        ),
      ),
    );
  }

  Widget _slot(BuildContext context, int i) {
    final filled = i < _code.length;
    final active = i == _code.length && _phase == _OtpPhase.entering;
    final t = _fx.value;
    var offset = Offset.zero;
    var scale = filled ? 1.05 : 1.0;
    if (_phase == _OtpPhase.verifying) {
      switch (widget.style) {
        case SpringFeedOtpStyle.motion:
          final angle = t * math.pi * 2 + i * math.pi / 2;
          offset = Offset(math.cos(angle) * 52, math.sin(angle) * 34);
          scale = 0.82;
        case SpringFeedOtpStyle.nexus:
          offset = Offset(
            (i % 2 == 0 ? -34 : 34) * t,
            (i < 2 ? -26 : 26) * t,
          );
        case SpringFeedOtpStyle.blob:
          offset = Offset((i - 1.5) * 14 * t, -10 * math.sin(t * math.pi));
        case SpringFeedOtpStyle.slingshot:
        case SpringFeedOtpStyle.slingshotAvatar:
          offset = Offset(0, -26 * math.sin(t * math.pi));
        default:
          offset = Offset(0, -6 * math.sin(t * math.pi + i));
      }
    }
    final border = _phase == _OtpPhase.error
        ? Colors.redAccent
        : filled || active
            ? context.springPrimary
            : context.springInk.withValues(alpha: 0.22);
    return Transform.translate(
      offset: offset,
      child: Transform.scale(
        scale: scale,
        child: Container(
          width: 58,
          height: 68,
          margin: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            color: context.springOpaqueCard,
            borderRadius: BorderRadius.circular(
              widget.style == SpringFeedOtpStyle.sigil ? 29 : 16,
            ),
            border: Border.all(color: border, width: active ? 2.4 : 1.6),
            boxShadow: filled
                ? [
                    BoxShadow(
                      color:
                          context.springPrimary.withValues(alpha: 0.28),
                      blurRadius: 16,
                    ),
                  ]
                : null,
          ),
          child: Stack(
            children: [
              if (widget.style == SpringFeedOtpStyle.liquid && filled)
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: CustomPaint(
                      painter: _LiquidSlotPainter(
                        color: _phase == _OtpPhase.error
                            ? Colors.redAccent
                            : context.springPrimary,
                        level: 0.75,
                        wave: _fx.value + i * 0.2,
                      ),
                    ),
                  ),
                ),
              Center(
                child: Text(
                  filled
                      ? (widget.style == SpringFeedOtpStyle.custom
                          ? '●'
                          : _code[i])
                      : '',
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.3),
                  style: TextStyle(
                    color: widget.style == SpringFeedOtpStyle.liquid
                        ? Colors.white
                        : context.springInk,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (active)
                Center(
                  child: Container(
                    width: 2,
                    height: 26,
                    color: context.springPrimary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _key(BuildContext context, String label, {VoidCallback? onTap}) {
    final action = onTap ?? () => _tap(label);
    final semanticLabel = switch (label) {
      '⌫' => 'Delete digit',
      '↺' => 'Reset code',
      _ => 'Digit $label',
    };
    return Semantics(
      button: true,
      label: semanticLabel,
      onTap: action,
      child: SpringTouchTarget(
        child: Material(
          color: context.springSurface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: action,
            excludeFromSemantics: true,
            child: SizedBox(
              width: 52,
              // 48 minimum touch target height.
              height: 48,
              child: Center(
                child: SpringDecorative(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: context.springInk,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidSlotPainter extends CustomPainter {
  const _LiquidSlotPainter({
    required this.color,
    required this.level,
    required this.wave,
  });

  final Color color;
  final double level;
  final double wave;

  @override
  void paint(Canvas canvas, Size size) {
    final top = size.height * (1 - level);
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x += 4) {
      path.lineTo(
        x,
        top + math.sin(x / size.width * math.pi * 2 + wave * 6) * 4,
      );
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.85));
  }

  @override
  bool shouldRepaint(_LiquidSlotPainter old) =>
      old.wave != wave || old.color != color || old.level != level;
}

class _OtpFxPainter extends CustomPainter {
  const _OtpFxPainter({
    required this.style,
    required this.phase,
    required this.t,
    required this.filled,
    required this.primary,
    required this.deep,
    required this.accent,
    this.lite = false,
  });

  final SpringFeedOtpStyle style;
  final _OtpPhase phase;
  final double t;
  final int filled;
  final Color primary;
  final Color deep;
  final Color accent;

  /// Lite quality: fewer orbit/spark particles.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final slotCentres = [
      for (var i = 0; i < 4; i++)
        Offset(centre.dx + (i - 1.5) * 68, centre.dy),
    ];
    switch (style) {
      case SpringFeedOtpStyle.slingshot:
        final pull = filled * 16.0;
        final paint = Paint()
          ..color = accent
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        final anchorL = Offset(centre.dx - 150, centre.dy - 34);
        final anchorR = Offset(centre.dx + 150, centre.dy - 34);
        final pouch = Offset(centre.dx, centre.dy - 34 + pull);
        canvas.drawLine(anchorL, pouch, paint);
        canvas.drawLine(anchorR, pouch, paint);
        canvas.drawCircle(pouch, 7, Paint()..color = accent);
        if (phase == _OtpPhase.verifying) {
          canvas.drawCircle(
            Offset(centre.dx, centre.dy - 34 - 40 * t),
            7,
            Paint()..color = primary,
          );
        }
      case SpringFeedOtpStyle.blob:
        final x = slotCentres[math.min(filled, 3)].dx;
        final body = Offset(x, centre.dy - 52);
        final paint = Paint()..color = primary;
        canvas.drawCircle(body, 20, paint);
        canvas.drawCircle(
          body + const Offset(-7, -4),
          3.4,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          body + const Offset(7, -4),
          3.4,
          Paint()..color = Colors.white,
        );
        final mouth = Path()
          ..addArc(
            Rect.fromCircle(center: body + const Offset(0, 4), radius: 9),
            0.2,
            math.pi - 0.4,
          );
        canvas.drawPath(
          mouth,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
      case SpringFeedOtpStyle.sigil:
        for (var i = 0; i < 4; i++) {
          final arc = Paint()
            ..color = (i < filled ? accent : primary)
                .withValues(alpha: 0.8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            Rect.fromCircle(center: slotCentres[i], radius: 42),
            -math.pi / 2 + t * 2,
            math.pi * 1.3,
            false,
            arc,
          );
        }
        for (var i = 0; i < (lite ? 6 : 14); i++) {
          final a = i * 2.4 + t * 3;
          canvas.drawCircle(
            centre + Offset(math.cos(a) * 130, math.sin(a) * 58),
            1.8,
            Paint()..color = accent.withValues(alpha: 0.8),
          );
        }
      case SpringFeedOtpStyle.nexus:
        if (phase == _OtpPhase.verifying) {
          final nodes = [
            for (var i = 0; i < 4; i++)
              slotCentres[i] +
                  Offset(
                    (i % 2 == 0 ? -34 : 34) * t,
                    (i < 2 ? -26 : 26) * t,
                  ),
          ];
          final line = Paint()
            ..color = primary.withValues(alpha: 0.75)
            ..strokeWidth = 2;
          for (var i = 0; i < 4; i++) {
            for (var j = i + 1; j < 4; j++) {
              canvas.drawLine(nodes[i], nodes[j], line);
            }
            canvas.drawCircle(nodes[i], 5, Paint()..color = accent);
          }
        }
      case SpringFeedOtpStyle.lightning:
        final bolt = Paint()
          ..color = accent
          ..strokeWidth = 2.6
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < filled - 1; i++) {
          final a = slotCentres[i] + const Offset(30, -20);
          final b = slotCentres[i + 1] + const Offset(-30, -20);
          final mid = Offset((a.dx + b.dx) / 2, a.dy - 12);
          canvas.drawPath(
            Path()
              ..moveTo(a.dx, a.dy)
              ..lineTo(mid.dx, mid.dy)
              ..lineTo(b.dx, b.dy),
            bolt,
          );
        }
        for (var i = 0; i < filled; i++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: slotCentres[i],
                width: 64,
                height: 74,
              ),
              const Radius.circular(18),
            ),
            Paint()
              ..color = accent.withValues(alpha: 0.55)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }
      case SpringFeedOtpStyle.motion:
        if (phase == _OtpPhase.verifying) {
          canvas.drawCircle(
            centre,
            62,
            Paint()
              ..color = primary.withValues(alpha: 0.35)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }
      case SpringFeedOtpStyle.slingshotAvatar:
        final open = 18.0 + filled * 14.0;
        canvas.drawCircle(
          Offset(centre.dx, centre.dy - 52),
          open,
          Paint()
            ..color = accent.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
        canvas.drawCircle(
          Offset(
            centre.dx,
            centre.dy - 52 - (phase == _OtpPhase.verifying ? 30 * t : 0),
          ),
          13,
          Paint()..color = primary,
        );
        canvas.drawCircle(
          Offset(
            centre.dx,
            centre.dy - 56 - (phase == _OtpPhase.verifying ? 30 * t : 0),
          ),
          5,
          Paint()..color = Colors.white,
        );
      case SpringFeedOtpStyle.custom:
        for (var i = 0; i < filled; i++) {
          canvas.drawCircle(
            slotCentres[i] + const Offset(0, -46),
            4,
            Paint()..color = accent,
          );
        }
      case SpringFeedOtpStyle.liquid:
      case SpringFeedOtpStyle.standard:
        break;
    }
    if (phase == _OtpPhase.success) {
      for (var i = 0; i < (lite ? 8 : 18); i++) {
        final a = i * math.pi / 9;
        final r = 52 + 26 * t;
        canvas.drawCircle(
          centre + Offset(math.cos(a) * r, math.sin(a) * r * 0.8),
          3,
          Paint()..color = i.isEven ? accent : primary,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_OtpFxPainter old) =>
      old.t != t ||
      old.phase != phase ||
      old.filled != filled ||
      old.style != style ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent ||
      old.lite != lite;
}

/// An inline snackbar preview: renders any of the 36 [SpringSnackStyle]
/// finishes directly in the tree, no Overlay needed, with a live
/// countdown progress bar, close button and action. Tap it to replay
/// the entrance; swipe it away and tap the replay chip to bring it back.
class SpringSnackBarView extends StatefulWidget {
  /// Creates an inline snackbar view.
  const SpringSnackBarView({
    super.key,
    this.style = SpringSnackStyle.aurora,
    this.type = SpringSnackType.primary,
    this.title = 'Saved',
    this.message = 'Your changes are live',
    this.actionLabel = 'UNDO',
    this.color,
    this.onAction,
  });

  /// Visual style (36 options).
  final SpringSnackStyle style;

  /// Semantic type: preset colour and icon.
  final SpringSnackType type;

  /// Title text.
  final String title;

  /// Message text.
  final String message;

  /// Action label, or null for no action.
  final String? actionLabel;

  /// Optional colour override; null follows the selected palette.
  final Color? color;

  /// Action callback.
  final VoidCallback? onAction;

  @override
  State<SpringSnackBarView> createState() => _SpringSnackBarViewState();
}

class _SpringSnackBarViewState extends State<SpringSnackBarView>
    with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  )..forward();
  bool _visible = true;
  double _dragX = 0;
  double _dragFrom = 0;

  /// Springs a released swipe back instead of snapping to zero.
  late final AnimationController _snap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..addListener(() {
      if (!mounted) return;
      final k = Curves.easeOutBack.transform(_snap.value);
      setState(() => _dragX = _dragFrom * (1 - k));
    });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion: rest at the settled entrance frame with a
    // full countdown bar, instead of travelling in.
    if (context.springMotion.shouldReduceMotion(context)) {
      _c.stop();
      if (_c.value < 0.14) _c.value = 0.14;
    }
  }

  @override
  void didUpdateWidget(SpringSnackBarView old) {
    super.didUpdateWidget(old);
    if (old.style != widget.style || old.type != widget.type) {
      _visible = true;
      _dragX = 0;
      _replay();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _snap.dispose();
    super.dispose();
  }

  bool get _reduced =>
      context.springMotion.shouldReduceMotion(context);

  void _replay() {
    if (_reduced) {
      _c.stop();
      _c.value = 0.14;
      return;
    }
    _c.duration = context.springMotion
        .durationFor(const Duration(milliseconds: 4200));
    _c.forward(from: 0);
  }

  void _dismiss() {
    SpringHaptics.selection();
    setState(() {
      _visible = false;
      _dragX = 0;
    });
  }

  void _endDrag() {
    if (_dragX.abs() > 90) {
      _dismiss();
      return;
    }
    if (_dragX == 0) return;
    if (_reduced) {
      setState(() => _dragX = 0);
      return;
    }
    _dragFrom = _dragX;
    _snap.duration = context.springMotion
        .durationFor(const Duration(milliseconds: 380));
    _snap.forward(from: 0);
  }

  Color _typeColor(BuildContext context) => switch (widget.type) {
        SpringSnackType.success => const Color(0xFF10B981),
        SpringSnackType.error => const Color(0xFFEF4444),
        SpringSnackType.warning => const Color(0xFFF59E0B),
        SpringSnackType.info => const Color(0xFF3B82F6),
        SpringSnackType.primary => context.springPrimary,
        SpringSnackType.secondary => context.springDeep,
        SpringSnackType.dark => const Color(0xFF1F2937),
        SpringSnackType.light => const Color(0xFFF8FAFC),
        SpringSnackType.gradient => context.springAccent,
        SpringSnackType.custom => context.springPrimary,
      };

  IconData get _icon => switch (widget.type) {
        SpringSnackType.success => Icons.check_circle_rounded,
        SpringSnackType.error => Icons.error_rounded,
        SpringSnackType.warning => Icons.warning_amber_rounded,
        SpringSnackType.info => Icons.info_rounded,
        SpringSnackType.primary => Icons.bolt_rounded,
        SpringSnackType.secondary => Icons.star_rounded,
        SpringSnackType.dark => Icons.dark_mode_rounded,
        SpringSnackType.light => Icons.light_mode_rounded,
        SpringSnackType.gradient => Icons.gradient_rounded,
        SpringSnackType.custom => Icons.tune_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(
        builder: (context) {
          if (!_visible) {
            return Center(
              child: ActionChip(
                avatar: const Icon(Icons.replay_rounded, size: 18),
                label: const Text('Show snackbar'),
                onPressed: () {
                  SpringHaptics.selection();
                  setState(() {
                    _visible = true;
                    _dragX = 0;
                  });
                  _replay();
                },
              ),
            );
          }
          return AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final enter =
                  Curves.easeOutBack.transform((_c.value / 0.14).clamp(0.0, 1.0));
              final progress = 1 - ((_c.value - 0.14) / 0.86).clamp(0.0, 1.0);
              // Swipe feedback: the bar fades as it is dragged
              // toward the dismiss threshold.
              final dragFade =
                  1 - (_dragX.abs() / 220).clamp(0.0, 0.55);
              return Transform.translate(
                offset: Offset(_dragX, (1 - enter) * 36),
                child: Opacity(
                  opacity: enter.clamp(0.0, 1.0) * dragFade,
                  child: Semantics(
                    container: true,
                    label: '${widget.title}. ${widget.message}',
                    hint: 'Swipe to dismiss, double tap to replay',
                    onTap: _replay,
                    child: GestureDetector(
                      onHorizontalDragUpdate: (d) {
                        _snap.stop();
                        setState(() => _dragX += d.delta.dx);
                      },
                      onHorizontalDragEnd: (_) => _endDrag(),
                      onHorizontalDragCancel: _endDrag,
                      onTap: _replay,
                      excludeFromSemantics: true,
                      child: _body(context, progress),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, double progress) {
    final style = widget.style;
    final lite = context.springQuality == SpringMotionQuality.lite;
    final typeColor = _typeColor(context);
    final dark = context.springIsDark;
    final glass = style == SpringSnackStyle.frosted ||
        style == SpringSnackStyle.glass ||
        style == SpringSnackStyle.ios ||
        style == SpringSnackStyle.iosToast;
    final singleLine = style == SpringSnackStyle.iosToast ||
        style == SpringSnackStyle.materialSingleLine ||
        style == SpringSnackStyle.nativeAlert ||
        style == SpringSnackStyle.slimLine ||
        style == SpringSnackStyle.compact;
    final radius = switch (style) {
      SpringSnackStyle.pill ||
      SpringSnackStyle.iosToast ||
      SpringSnackStyle.dynamicIsland =>
        999.0,
      SpringSnackStyle.brutalist ||
      SpringSnackStyle.pixel ||
      SpringSnackStyle.banner =>
        0.0,
      SpringSnackStyle.card || SpringSnackStyle.expanded => 20.0,
      _ => 16.0,
    };
    final lightSurface = widget.type == SpringSnackType.light ||
        style == SpringSnackStyle.material ||
        style == SpringSnackStyle.nativeAlert ||
        style == SpringSnackStyle.materialSingleLine;
    final ink = lightSurface
        ? const Color(0xFF0F172A)
        : glass && !dark
            ? const Color(0xFF0F172A)
            : Colors.white;
    final subInk = ink.withValues(alpha: 0.72);

    BoxDecoration decoration() {
      final base = switch (style) {
        SpringSnackStyle.gradient ||
        SpringSnackStyle.aurora =>
          BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              colors: [
                typeColor,
                context.springDeep,
                context.springAccent,
              ],
            ),
          ),
        SpringSnackStyle.cyberpunk => BoxDecoration(
            color: const Color(0xFF0B0F1A),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: const Color(0xFF00F5D4), width: 1.6),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFF15BB5).withValues(alpha: 0.5),
                offset: const Offset(4, 4),
              ),
            ],
          ),
        SpringSnackStyle.brutalist => BoxDecoration(
            color: context.springAccent,
            border: Border.all(color: Colors.black, width: 2.4),
            boxShadow: const [
              BoxShadow(color: Colors.black, offset: Offset(5, 5)),
            ],
          ),
        SpringSnackStyle.neon => BoxDecoration(
            color: const Color(0xFF101018),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: typeColor, width: 1.8),
            boxShadow: [
              BoxShadow(color: typeColor.withValues(alpha: 0.65),
                  blurRadius: 18),
            ],
          ),
        SpringSnackStyle.neumorphic => BoxDecoration(
            color: dark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.5 : 0.18),
                offset: const Offset(5, 5),
                blurRadius: 10,
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: dark ? 0.08 : 0.9),
                offset: const Offset(-5, -5),
                blurRadius: 10,
              ),
            ],
          ),
        SpringSnackStyle.outlined => BoxDecoration(
            color: context.springOpaqueCard,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: typeColor, width: 1.8),
          ),
        SpringSnackStyle.minimal ||
        SpringSnackStyle.slimLine =>
          BoxDecoration(
            color: context.springOpaqueCard,
            border: Border(left: BorderSide(color: typeColor, width: 4)),
          ),
        SpringSnackStyle.dynamicIsland => BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(radius),
          ),
        _ => BoxDecoration(
            color: glass
                ? Colors.transparent
                : lightSurface
                    ? Colors.white
                    : typeColor,
            borderRadius: BorderRadius.circular(radius),
            border: null,
            boxShadow: style == SpringSnackStyle.floating ||
                    style == SpringSnackStyle.card ||
                    style == SpringSnackStyle.threeDimensional
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.32),
                      blurRadius: 22,
                      offset: Offset(
                        style == SpringSnackStyle.diagonal ? 8 : 0,
                        10,
                      ),
                    ),
                  ]
                : null,
          ),
      };
      return base;
    }

    Widget content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: singleLine ? 14 : 16,
        vertical: singleLine ? 10 : 14,
      ),
      child: Row(
        mainAxisSize: style == SpringSnackStyle.compact ||
                style == SpringSnackStyle.pill ||
                style == SpringSnackStyle.iconOnly
            ? MainAxisSize.min
            : MainAxisSize.max,
        children: [
          if (style == SpringSnackStyle.timeline)
            Column(
              children: [
                Icon(_icon, color: ink, size: 20),
                Container(
                  width: 2,
                  height: 26,
                  color: ink.withValues(alpha: 0.4),
                ),
              ],
            )
          else
            Container(
              width: singleLine ? 28 : 38,
              height: singleLine ? 28 : 38,
              decoration: BoxDecoration(
                color: ink.withValues(alpha: 0.16),
                shape: style == SpringSnackStyle.pixel
                    ? BoxShape.rectangle
                    : BoxShape.circle,
              ),
              child: Icon(_icon, color: ink, size: singleLine ? 17 : 21),
            ),
          if (style != SpringSnackStyle.iconOnly) ...[
            const SizedBox(width: 12),
            Flexible(
              child: SpringDecorative(
                child: singleLine
                  ? Text(
                      widget.message,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'now',
                              style: TextStyle(color: subInk, fontSize: 11),
                            ),
                          ],
                        ),
                        Text(
                          widget.message,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: subInk, fontSize: 13),
                        ),
                      ],
                    ),
              ),
            ),
          ],
          if (widget.actionLabel != null &&
              style != SpringSnackStyle.iconOnly) ...[
            const SizedBox(width: 10),
            if (style == SpringSnackStyle.progressBar)
              SpringDecorative(
                child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 38,
                    height: 38,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 3,
                      color: ink,
                      backgroundColor: ink.withValues(alpha: 0.25),
                    ),
                  ),
                  Text(
                    '${(progress * 4).ceil()}',
                    style: TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ],
                ),
              ),
            SpringTouchTarget(
              child: TextButton(
                // Always enabled: a label with no callback still
                // acknowledges the tap instead of looking live
                // while doing nothing.
                onPressed: () {
                  SpringHaptics.selection();
                  widget.onAction?.call();
                },
                child: Text(
                  widget.actionLabel!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      TextStyle(color: ink, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
          SpringTouchTarget(
            child: IconButton(
              tooltip: 'Dismiss',
              onPressed: _dismiss,
              icon: Icon(Icons.close_rounded, color: subInk, size: 18),
            ),
          ),
        ],
      ),
    );

    if (style == SpringSnackStyle.ribbon) {
      content = Stack(
        children: [
          content,
          Positioned(
            top: 0,
            right: 18,
            child: Container(
              width: 22,
              height: 30,
              color: context.springAccent,
              child: const Icon(
                Icons.bookmark_rounded,
                size: 14,
                color: Colors.white,
              ),
            ),
          ),
        ],
      );
    }

    Widget snack = Container(
      decoration: decoration(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: [
            if (style == SpringSnackStyle.pixel ||
                style == SpringSnackStyle.grunge ||
                style == SpringSnackStyle.stripe ||
                style == SpringSnackStyle.dotted ||
                style == SpringSnackStyle.spotlight)
              Positioned.fill(
                child: SpringDecorative(
                  child: CustomPaint(
                    painter: _SnackTexturePainter(
                      style: style,
                      color: ink,
                      lite: lite,
                    ),
                  ),
                ),
              ),
            content,
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress.clamp(0.0, 1.0),
                child: Container(
                  height: 3,
                  color: ink.withValues(alpha: 0.75),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (glass) {
      // Exact package glass: blur 24, shine border, radial glow.
      snack = GlassBox(radius: radius, child: snack);
    }
    if (style == SpringSnackStyle.diagonal) {
      snack = ClipPath(
        clipper: _DiagonalClipper(),
        child: snack,
      );
    }
    if (style == SpringSnackStyle.bubble) {
      snack = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          snack,
          Padding(
            padding: const EdgeInsets.only(left: 34),
            child: CustomPaint(
              size: const Size(22, 12),
              painter: _BubbleTailPainter(color: typeColor),
            ),
          ),
        ],
      );
    }
    if (style == SpringSnackStyle.compact ||
        style == SpringSnackStyle.pill) {
      snack = Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: 0.74, child: snack),
      );
    }
    if (style == SpringSnackStyle.iconOnly) {
      // Wide enough for the icon plus a 48 px dismiss target;
      // the old 86 px box overflowed its own row.
      snack = Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(width: 148, child: snack),
      );
    }
    return snack;
  }
}

class _SnackTexturePainter extends CustomPainter {
  const _SnackTexturePainter({
    required this.style,
    required this.color,
    this.lite = false,
  });

  final SpringSnackStyle style;
  final Color color;

  /// Lite quality: sparser texture marks.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case SpringSnackStyle.pixel:
        final paint = Paint()..color = color.withValues(alpha: 0.16);
        for (var x = 0.0; x < size.width; x += 12) {
          for (var y = 0.0; y < size.height; y += 12) {
            if (((x + y) / 12).round().isEven) {
              canvas.drawRect(Rect.fromLTWH(x, y, 6, 6), paint);
            }
          }
        }
      case SpringSnackStyle.grunge:
        final random = math.Random(7);
        final paint = Paint()..color = color.withValues(alpha: 0.20);
        for (var i = 0; i < (lite ? 40 : 130); i++) {
          canvas.drawCircle(
            Offset(
              random.nextDouble() * size.width,
              random.nextDouble() * size.height,
            ),
            random.nextDouble() * 2.2,
            paint,
          );
        }
      case SpringSnackStyle.stripe:
        final paint = Paint()
          ..color = color.withValues(alpha: 0.14)
          ..strokeWidth = 7;
        for (var x = -size.height; x < size.width; x += lite ? 36 : 22) {
          canvas.drawLine(
            Offset(x, size.height),
            Offset(x + size.height, 0),
            paint,
          );
        }
      case SpringSnackStyle.dotted:
        final paint = Paint()..color = color.withValues(alpha: 0.28);
        for (var x = 8.0; x < size.width; x += lite ? 26 : 16) {
          for (var y = 8.0; y < size.height; y += lite ? 26 : 16) {
            canvas.drawCircle(Offset(x, y), 1.8, paint);
          }
        }
      case SpringSnackStyle.spotlight:
        canvas.drawRect(
          Offset.zero & size,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Colors.white.withValues(alpha: 0.5),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(
                center: Offset(size.width * 0.3, size.height / 2),
                radius: size.width * 0.7,
              ),
            ),
        );
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(_SnackTexturePainter old) =>
      old.style != style || old.color != color || old.lite != lite;
}

class _DiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(14, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width - 14, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(_DiagonalClipper old) => false;
}

class _BubbleTailPainter extends CustomPainter {
  const _BubbleTailPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(size.width * 0.4, size.height, size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BubbleTailPainter old) => old.color != color;
}
