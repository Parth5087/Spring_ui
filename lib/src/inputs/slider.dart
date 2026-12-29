part of 'inputs.dart';

// ---------------------------------------------------------------------------
// Slider
// ---------------------------------------------------------------------------

/// Visual style for [SpringSlider].
enum SpringSliderStyle {
  /// Gradient track with a glowing halo thumb.
  aurora,

  /// Ruler ticks with a grip pill thumb and value bubble.
  ruler,

  /// A big glass orb thumb carrying the percentage.
  orb,

  /// A sine-wave track whose amplitude grows with the value.
  wave,

  /// Thick glass track with a clear oval lens thumb.
  liquidGlass,

  /// Thumb stretches like goo with a metaball bridge to the fill.
  gooey,

  /// Filled tide wave under a thumb riding the crest.
  waveTide,

  /// Snaps magnetically to ten detents with dots on the track.
  magneticSnap,

  /// Neon tube track with a glowing ring thumb.
  neonGlow,

  /// A bubble above the thumb pops bigger while dragging.
  bubblePop,

  /// Two thumbs selecting a range; see [SpringSlider.endValue].
  rangeDual,

  /// Vertical glass column slider, filled from the bottom.
  verticalGlass,

  /// Thumb hangs on a sagging elastic rope that stretches while dragging.
  elasticRope,

  /// Palette particles trail and fade behind the moving thumb.
  particleTrail,

  /// Thumb travels along a semicircular arc with tick marks.
  arcSlider,
}

/// A controlled slider with fifteen premium styles.
///
/// Real-use API: [value] between [min] and [max], [onChanged], and
/// optional [divisions] to snap, [label] and [color]. Drag or tap
/// anywhere on the track.
///
/// ```dart
/// SpringSlider(
///   value: volume,
///   label: 'Volume',
///   style: SpringSliderStyle.aurora,
///   onChanged: (v) => setState(() => volume = v),
/// )
/// ```
class SpringSlider extends StatefulWidget {
  /// Creates a slider.
  const SpringSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.style = SpringSliderStyle.aurora,
    this.color,
    this.label,
    this.endValue,
    this.onRangeChanged,
  });

  /// Current value, between [min] and [max].
  final double value;

  /// Called with the new value while dragging or tapping.
  final ValueChanged<double> onChanged;

  /// Minimum value.
  final double min;

  /// Maximum value.
  final double max;

  /// When set, the value snaps to this many equal steps.
  final int? divisions;

  /// Visual style.
  final SpringSliderStyle style;

  /// Recolors track and thumb; null uses the active palette.
  final Color? color;

  /// Optional label shown above the track with the value.
  final String? label;

  /// Range end for [SpringSliderStyle.rangeDual]; [value] is the start.
  final double? endValue;

  /// Called with (start, end) for [SpringSliderStyle.rangeDual].
  final void Function(double start, double end)? onRangeChanged;

  @override
  State<SpringSlider> createState() => _SpringSliderState();
}

class _SpringSliderState extends State<SpringSlider> {
  bool _dragging = false;
  int _activeThumb = 0;
  final List<_TrailParticle> _particles = [];
  Timer? _particleTimer;
  double _lastFraction = 0;

  @override
  void initState() {
    super.initState();
    _lastFraction = _fraction;
  }

  @override
  void didUpdateWidget(SpringSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.style == SpringSliderStyle.particleTrail &&
        !_reduceMotion(context) &&
        (_fraction - _lastFraction).abs() > 0.004) {
      final lite = _isLite(context);
      final dir = _fraction > _lastFraction ? 1.0 : -1.0;
      final random = math.Random();
      for (var i = 0; i < (lite ? 1 : 3); i++) {
        _particles.add(_TrailParticle(
          fraction: _fraction,
          drift: -dir * (0.02 + random.nextDouble() * 0.05),
          rise: 8 + random.nextDouble() * 18,
          size: 2.5 + random.nextDouble() * 3.5,
          born: DateTime.now(),
        ));
      }
      final cap = lite ? 14 : 42;
      if (_particles.length > cap) {
        _particles.removeRange(0, _particles.length - cap);
      }
      _particleTimer ??= Timer.periodic(
          Duration(milliseconds: lite ? 32 : 16), (_) {
        if (!mounted) return;
        final now = DateTime.now();
        _particles.removeWhere(
            (particle) => now.difference(particle.born).inMilliseconds > 650);
        if (_particles.isEmpty) {
          _particleTimer?.cancel();
          _particleTimer = null;
        }
        setState(() {});
      });
    }
    _lastFraction = _fraction;
  }

  @override
  void dispose() {
    _particleTimer?.cancel();
    super.dispose();
  }

  double get _endFraction {
    final end = widget.endValue ?? widget.max;
    return widget.max == widget.min
        ? 1
        : ((end - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);
  }

  double get _fraction => widget.max == widget.min
      ? 0
      : ((widget.value - widget.min) / (widget.max - widget.min))
          .clamp(0.0, 1.0);

  String get _valueText {
    if (widget.style == SpringSliderStyle.rangeDual) {
      return '${(_fraction * 100).round()}% – ${(_endFraction * 100).round()}%';
    }
    if (widget.max <= 1) return '${(_fraction * 100).round()}%';
    final v = widget.value;
    return v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
  }

  void _update(double dx, double width) {
    const inset = 20.0;
    var f = ((dx - inset) / (width - inset * 2)).clamp(0.0, 1.0);
    var divisions = widget.divisions;
    if (widget.style == SpringSliderStyle.magneticSnap) divisions ??= 10;
    if (divisions != null && divisions > 0) {
      f = (f * divisions).round() / divisions;
    }
    if (widget.style == SpringSliderStyle.rangeDual) {
      if (!_dragging) {
        _activeThumb = (f - _fraction).abs() <= (f - _endFraction).abs() ? 0 : 1;
      }
      var start = _fraction;
      var end = _endFraction;
      if (_activeThumb == 0) {
        start = f.clamp(0.0, end - 0.02);
      } else {
        end = f.clamp(start + 0.02, 1.0);
      }
      final span = widget.max - widget.min;
      final nextStart = widget.min + start * span;
      final nextEnd = widget.min + end * span;
      if ((nextStart - widget.value).abs() > 0.0001 ||
          (nextEnd - (widget.endValue ?? widget.max)).abs() > 0.0001) {
        SpringHaptics.selection();
        widget.onChanged(nextStart);
        widget.onRangeChanged?.call(nextStart, nextEnd);
      }
      return;
    }
    final next = widget.min + f * (widget.max - widget.min);
    if ((next - widget.value).abs() > 0.0001) {
      if (divisions != null) SpringHaptics.selection();
      widget.onChanged(next);
    }
  }

  void _updateVertical(double dy, double height) {
    const inset = 26.0;
    final f = (1 - (dy - inset) / (height - inset * 2)).clamp(0.0, 1.0);
    final next = widget.min + f * (widget.max - widget.min);
    if ((next - widget.value).abs() > 0.0001) widget.onChanged(next);
  }

  Widget _baseTrack(BuildContext context, double width, double height) {
    return Positioned(
      left: 20,
      right: 20,
      top: (48 - height) / 2,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: context.springSurface,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }

  Widget _fillTrack(SpringPalette palette, double width, double height,
      {double from = 0, double? to, bool glow = false}) {
    final end = to ?? _fraction;
    return Positioned(
      left: 20 + (width - 40) * from,
      width: (width - 40) * (end - from).clamp(0.0, 1.0).toDouble(),
      top: (48 - height) / 2,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: palette.flood,
          borderRadius: BorderRadius.circular(999),
          boxShadow: glow
              ? [
                  BoxShadow(
                      color: palette.primary.withValues(alpha: 0.65),
                      blurRadius: 16,
                      spreadRadius: 2)
                ]
              : null,
        ),
      ),
    );
  }

  Widget _ringThumb(SpringPalette palette, double x,
      {double size = 30, bool filled = true}) {
    return Positioned(
      left: x - size / 2,
      top: (48 - size) / 2,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? Colors.white : Colors.transparent,
          border: Border.all(color: palette.primary, width: 3),
          boxShadow: [
            BoxShadow(
                color: palette.primary.withValues(alpha: 0.45),
                blurRadius: _dragging ? 18 : 8)
          ],
        ),
        child: Center(
          child: Container(
            width: 8,
            height: 8,
            decoration:
                BoxDecoration(shape: BoxShape.circle, color: palette.deep),
          ),
        ),
      ),
    );
  }


  /// Simple real-glass lens thumb: clear backdrop blur with a slight
  /// saturation lift, one thin bright rim and a transparent centre, so
  /// the track and fill show through the glass and the value sits
  /// directly on it. No chip, dots, shadow or streak. It grows a touch
  /// while dragging, scaling from its centre so it never drifts.
  Widget _glassLensThumb(BuildContext context,
      {required double width, required double height}) {
    final dark = context.springIsDark;
    final radius = BorderRadius.circular(999);
    return SizedBox(
      width: width,
      height: height,
      child: Center(
        child: AnimatedScale(
          scale: _dragging ? 1.09 : 1,
          duration: _motionDuration(
            context,
            const Duration(milliseconds: 240),
          ),
          curve: Curves.easeOutCubic,
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ui.ImageFilter.compose(
                outer: const ColorFilter.matrix(<double>[
                  1.275, -0.250, -0.025, 0, 0, //
                  -0.075, 1.100, -0.025, 0, 0, //
                  -0.075, -0.250, 1.325, 0, 0, //
                  0, 0, 0, 1, 0, //
                ]),
                // Lite quality keeps the lens, softens the blur cost.
                inner: ui.ImageFilter.blur(
                  sigmaX: _isLite(context) ? 4 : 12,
                  sigmaY: _isLite(context) ? 4 : 12,
                ),
              ),
              child: Container(
                width: width - 6,
                height: height - 4,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: dark ? 0.08 : 0.14),
                  borderRadius: radius,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: dark ? 0.5 : 0.95),
                    width: 1.2,
                  ),
                ),
                child: Text(_valueText,
                    style: TextStyle(
                        color: context.springInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _track(BuildContext context, SpringPalette palette, double width) {
    const inset = 20.0;
    final f = _fraction;
    final thumbX = inset + (width - inset * 2) * f;
    switch (widget.style) {
      case SpringSliderStyle.aurora:
        return SizedBox(
          height: 48,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Positioned(
                left: inset,
                right: inset,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: context.springSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                width: (width - inset * 2) * f,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      palette.deep,
                      palette.primary,
                      palette.accent,
                    ]),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                          color: palette.primary.withValues(alpha: 0.45),
                          blurRadius: 12,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: thumbX - (_dragging ? 17 : 14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  width: _dragging ? 34 : 28,
                  height: _dragging ? 34 : 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: palette.primary, width: 3),
                    boxShadow: [
                      BoxShadow(
                          color: palette.primary.withValues(alpha: 0.5),
                          blurRadius: _dragging ? 20 : 10,
                          spreadRadius: _dragging ? 3 : 0),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle, color: palette.deep),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.ruler:
        final ticks = widget.divisions ?? 20;
        return SizedBox(
          height: 66,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: thumbX - 26,
                top: 0,
                child: Container(
                  width: 52,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_valueText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900)),
                ),
              ),
              Positioned(
                left: inset,
                right: inset,
                bottom: 8,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i <= ticks; i++)
                      Container(
                        width: 2.4,
                        height: i % 5 == 0 ? 20 : 11,
                        decoration: BoxDecoration(
                          color: i / ticks <= f
                              ? palette.primary
                              : context.springSubInk.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                left: thumbX - 8,
                bottom: 0,
                child: Container(
                  width: 16,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                          color: palette.deep.withValues(alpha: 0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: const Icon(Icons.drag_indicator_rounded,
                      size: 13, color: Colors.white),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.orb:
        final size = _dragging ? 54.0 : 46.0;
        return SizedBox(
          height: 62,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: inset,
                right: inset,
                top: 28,
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: context.springSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                top: 28,
                width: (width - inset * 2) * f,
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: (thumbX - size / 2).clamp(2.0, width - size - 2).toDouble(),
                top: (62 - size) / 2,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: palette.flood,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.65),
                        width: 1.6),
                  ),
                  child: Center(
                    child: Text(_valueText,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.wave:
        return SizedBox(
          height: 54,
          child: CustomPaint(
            size: Size(width, 54),
            painter: _WaveTrackPainter(
              f,
              palette.primary,
              palette.deep,
              context.springSubInk.withValues(alpha: 0.3),
            ),
          ),
        );
      case SpringSliderStyle.liquidGlass:
        return SizedBox(
          height: 56,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: inset,
                right: inset,
                top: 11,
                child: Container(
                  height: 34,
                  decoration: BoxDecoration(
                    color: context.springSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: context.springSubInk.withValues(alpha: 0.18)),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                width: (width - inset * 2) * f,
                top: 11,
                child: Container(
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: (thumbX - 34).clamp(2.0, width - 70).toDouble(),
                top: 4,
                child: _glassLensThumb(context, width: 68, height: 48),
              ),
            ],
          ),
        );
      case SpringSliderStyle.gooey:
        final gooW = _dragging ? 64.0 : 40.0;
        return SizedBox(
          height: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _baseTrack(context, width, 14),
              _fillTrack(palette, width, 14),
              Positioned(
                left: (thumbX - gooW / 2).clamp(2.0, width - gooW - 2).toDouble(),
                top: 9,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutBack,
                  width: gooW,
                  height: _dragging ? 30 : 34,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                          color: palette.primary.withValues(alpha: 0.5),
                          blurRadius: 14,
                          offset: const Offset(0, 5))
                    ],
                  ),
                  child: const Center(
                    child: Icon(Icons.swap_horiz_rounded,
                        size: 18, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.waveTide:
        return SizedBox(
          height: 62,
          child: CustomPaint(
            size: Size(width, 62),
            painter: _WaveTidePainter(
              f,
              palette.primary,
              palette.deep,
              context.springSurface,
            ),
          ),
        );
      case SpringSliderStyle.magneticSnap:
        return SizedBox(
          height: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _baseTrack(context, width, 8),
              _fillTrack(palette, width, 8),
              for (var i = 0; i <= 10; i++)
                Positioned(
                  left: inset + (width - inset * 2) * i / 10 - 3,
                  top: 21,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: (f * 10).round() == i ? 10 : 6,
                    height: (f * 10).round() == i ? 10 : 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i / 10 <= f
                          ? Colors.white
                          : context.springSubInk.withValues(alpha: 0.45),
                      border: Border.all(color: palette.primary, width: 1.4),
                    ),
                  ),
                ),
              _ringThumb(palette, thumbX, size: _dragging ? 36 : 30),
            ],
          ),
        );
      case SpringSliderStyle.neonGlow:
        return SizedBox(
          height: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _baseTrack(context, width, 6),
              _fillTrack(palette, width, 6, glow: true),
              Positioned(
                left: thumbX - 17,
                top: 7,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.springOpaqueCard,
                    border: Border.all(color: palette.primary, width: 2.6),
                    boxShadow: [
                      BoxShadow(
                          color: palette.primary.withValues(alpha: 0.85),
                          blurRadius: _dragging ? 26 : 16,
                          spreadRadius: _dragging ? 3 : 1)
                    ],
                  ),
                  child: Icon(Icons.bolt_rounded,
                      size: 17, color: palette.primary),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.bubblePop:
        final bubble = _dragging ? 54.0 : 40.0;
        return SizedBox(
          height: 104,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: (thumbX - bubble / 2).clamp(2.0, width - bubble - 2).toDouble(),
                top: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutBack,
                  width: bubble,
                  height: bubble,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: palette.flood,
                    boxShadow: [
                      BoxShadow(
                          color: palette.primary.withValues(alpha: 0.5),
                          blurRadius: 14,
                          offset: const Offset(0, 5))
                    ],
                  ),
                  child: Center(
                    child: Text(_valueText,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                right: inset,
                bottom: 22,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: context.springSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                width: (width - inset * 2) * f,
                bottom: 22,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: thumbX - 13,
                bottom: 14,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: palette.primary, width: 3),
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.rangeDual:
        final endX = inset + (width - inset * 2) * _endFraction;
        return SizedBox(
          height: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _baseTrack(context, width, 10),
              _fillTrack(palette, width, 10, from: f, to: _endFraction),
              _ringThumb(palette, thumbX,
                  size: _dragging && _activeThumb == 0 ? 36 : 30),
              _ringThumb(palette, endX,
                  size: _dragging && _activeThumb == 1 ? 36 : 30),
            ],
          ),
        );
      case SpringSliderStyle.verticalGlass:
        const height = 230.0;
        final thumbY = 26 + (height - 52) * (1 - f);
        return SizedBox(
          height: height,
          child: Center(
            child: SizedBox(
              width: 76,
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 11,
                    right: 11,
                    top: 8,
                    bottom: 8,
                    child: Container(
                      decoration: BoxDecoration(
                        color: context.springSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                            color:
                                context.springSubInk.withValues(alpha: 0.18)),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 11,
                    right: 11,
                    bottom: 8,
                    height: (height - 16) * f,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [palette.deep, palette.primary],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: (thumbY - 29).clamp(2.0, height - 60).toDouble(),
                    child: _glassLensThumb(context, width: 76, height: 58),
                  ),
                ],
              ),
            ),
          ),
        );
      case SpringSliderStyle.elasticRope:
        return SizedBox(
          height: 76,
          child: CustomPaint(
            size: Size(width, 76),
            painter: _ElasticRopePainter(
              fraction: f,
              primary: palette.primary,
              deep: palette.deep,
              inactive: context.springSubInk.withValues(alpha: 0.35),
              dragging: _dragging,
              valueText: _valueText,
            ),
          ),
        );
      case SpringSliderStyle.particleTrail:
        return SizedBox(
          height: 62,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: inset,
                right: inset,
                top: 27,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: context.springSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                top: 27,
                width: (width - inset * 2) * f,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    gradient: palette.flood,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned.fill(
                child: SpringDecorative(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _ParticleTrailPainter(
                        particles: List.of(_particles),
                        primary: palette.primary,
                        accent: palette.accent,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: (thumbX - 17).clamp(2.0, width - 36).toDouble(),
                top: 14,
                child: AnimatedScale(
                  scale: _dragging ? 1.18 : 1,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: palette.flood,
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.8),
                          width: 1.6),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded,
                        size: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringSliderStyle.arcSlider:
        return SizedBox(
          height: 150,
          child: SpringDecorative(
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size(width, 150),
                painter: _ArcSliderPainter(
              fraction: f,
              primary: palette.primary,
              deep: palette.deep,
              inactive: context.springSubInk.withValues(alpha: 0.3),
              dragging: _dragging,
                  valueText: _valueText,
                  ink: context.springInk,
                ),
              ),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final span = widget.max - widget.min;
    final divisions = widget.divisions ??
        (widget.style == SpringSliderStyle.magneticSnap ? 10 : 20);
    final step = span <= 0 ? 0.0 : span / divisions;
    String textFor(double v) {
      if (widget.max <= 1) {
        final f = span <= 0 ? 0.0 : (v - widget.min) / span;
        return '${(f.clamp(0.0, 1.0) * 100).round()}%';
      }
      return v == v.roundToDouble()
          ? '${v.round()}'
          : v.toStringAsFixed(1);
    }

    final isRange = widget.style == SpringSliderStyle.rangeDual;
    final end = widget.endValue ?? widget.max;
    return _SpringAdjustable(
      label: widget.label ?? 'Slider',
      value: _valueText,
      increasedValue: isRange
          ? '${textFor(widget.value)} – '
              '${textFor((end + step).clamp(widget.min, widget.max))}'
          : textFor((widget.value + step).clamp(widget.min, widget.max)),
      decreasedValue: isRange
          ? '${textFor(widget.value)} – '
              '${textFor((end - step).clamp(widget.min, widget.max))}'
          : textFor((widget.value - step).clamp(widget.min, widget.max)),
      hint: isRange ? 'Adjusts the upper value' : null,
      onIncrease: (isRange ? end : widget.value) < widget.max
          ? () {
              SpringHaptics.selection();
              if (isRange) {
                final nextEnd =
                    (end + step).clamp(widget.value, widget.max);
                widget.onRangeChanged?.call(widget.value, nextEnd);
              } else {
                widget.onChanged(
                  (widget.value + step).clamp(widget.min, widget.max),
                );
              }
            }
          : null,
      onDecrease: (isRange ? end : widget.value) > widget.min
          ? () {
              SpringHaptics.selection();
              if (isRange) {
                final nextEnd =
                    (end - step).clamp(widget.value, widget.max);
                widget.onRangeChanged?.call(widget.value, nextEnd);
              } else {
                widget.onChanged(
                  (widget.value - step).clamp(widget.min, widget.max),
                );
              }
            }
          : null,
      touchTarget: true,
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    widget.label!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: context.springInk,
                    ),
                  ),
                ),
                Text(_valueText,
                    style: TextStyle(
                        fontWeight: FontWeight.w900, color: palette.deep)),
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final vertical =
                widget.style == SpringSliderStyle.verticalGlass;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => vertical
                  ? _updateVertical(d.localPosition.dy, 230)
                  : _update(d.localPosition.dx, width),
              onHorizontalDragStart: vertical
                  ? null
                  : (d) {
                      _update(d.localPosition.dx, width);
                      setState(() => _dragging = true);
                    },
              onHorizontalDragUpdate: vertical
                  ? null
                  : (d) => _update(d.localPosition.dx, width),
              onHorizontalDragEnd:
                  vertical ? null : (_) => setState(() => _dragging = false),
              onHorizontalDragCancel:
                  vertical ? null : () => setState(() => _dragging = false),
              onVerticalDragStart: vertical
                  ? (d) {
                      setState(() => _dragging = true);
                      _updateVertical(d.localPosition.dy, 230);
                    }
                  : null,
              onVerticalDragUpdate: vertical
                  ? (d) => _updateVertical(d.localPosition.dy, 230)
                  : null,
              onVerticalDragEnd:
                  vertical ? (_) => setState(() => _dragging = false) : null,
              onVerticalDragCancel:
                  vertical ? () => setState(() => _dragging = false) : null,
              child: RepaintBoundary(
                child: _track(context, palette, width),
              ),
            );
          },
        ),
        ],
      ),
    );
  }
}



class _TrailParticle {
  const _TrailParticle({
    required this.fraction,
    required this.drift,
    required this.rise,
    required this.size,
    required this.born,
  });

  final double fraction;
  final double drift;
  final double rise;
  final double size;
  final DateTime born;
}

class _ParticleTrailPainter extends CustomPainter {
  _ParticleTrailPainter({
    required this.particles,
    required this.primary,
    required this.accent,
  });

  final List<_TrailParticle> particles;
  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 20.0;
    final now = DateTime.now();
    for (var i = 0; i < particles.length; i++) {
      final particle = particles[i];
      final age = now.difference(particle.born).inMilliseconds / 650;
      if (age < 0 || age > 1) continue;
      final eased = Curves.easeOutCubic.transform(age);
      final x = inset +
          (size.width - inset * 2) *
              (particle.fraction + particle.drift * eased)
                  .clamp(0.0, 1.0)
                  .toDouble();
      final y = 31 - particle.rise * eased;
      canvas.drawCircle(
        Offset(x, y),
        particle.size * (1 - age * 0.65),
        Paint()
          ..color = (i.isEven ? primary : accent)
              .withValues(alpha: (1 - age) * 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(_ParticleTrailPainter old) => true;
}

/// Sagging elastic-rope painter for [SpringSliderStyle.elasticRope].
class _ElasticRopePainter extends CustomPainter {
  _ElasticRopePainter({
    required this.fraction,
    required this.primary,
    required this.deep,
    required this.inactive,
    required this.dragging,
    required this.valueText,
  });

  final double fraction;
  final Color primary;
  final Color deep;
  final Color inactive;
  final bool dragging;
  final String valueText;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 24.0;
    final start = Offset(inset, 24);
    final end = Offset(size.width - inset, 24);
    final sag = dragging ? 38.0 : 24.0;
    final control = Offset(size.width / 2, 24 + sag * 2);
    Offset pointAt(double t) {
      final a = Offset.lerp(start, control, t)!;
      final b = Offset.lerp(control, end, t)!;
      return Offset.lerp(a, b, t)!;
    }

    Path rope(double from, double to) {
      final path = Path();
      for (var i = 0; i <= 48; i++) {
        final point = pointAt(from + (to - from) * i / 48);
        i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
      }
      return path;
    }

    for (final anchor in [start, end]) {
      canvas.drawCircle(anchor, 5, Paint()..color = inactive);
      canvas.drawCircle(anchor, 2.2, Paint()..color = Colors.white);
    }
    canvas.drawPath(
      rope(0, 1),
      Paint()
        ..color = inactive
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    if (fraction > 0) {
      canvas.drawPath(
        rope(0, fraction),
        Paint()
          ..shader = LinearGradient(colors: [deep, primary])
              .createShader(Offset.zero & size)
          ..strokeWidth = dragging ? 5 : 4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
    final thumb = pointAt(fraction);
    final radius = dragging ? 19.0 : 16.0;
    canvas.drawCircle(
      thumb,
      radius,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primary, deep],
        ).createShader(Rect.fromCircle(center: thumb, radius: radius)),
    );
    canvas.drawCircle(
      thumb,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke,
    );
    final text = TextPainter(
      text: TextSpan(
        text: valueText,
        style: const TextStyle(
            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, thumb - Offset(text.width / 2, text.height / 2));
  }

  @override
  bool shouldRepaint(_ElasticRopePainter old) =>
      old.fraction != fraction || old.dragging != dragging;
}

/// Semicircular arc painter for [SpringSliderStyle.arcSlider].
class _ArcSliderPainter extends CustomPainter {
  _ArcSliderPainter({
    required this.fraction,
    required this.primary,
    required this.deep,
    required this.inactive,
    required this.dragging,
    required this.valueText,
    required this.ink,
  });

  final double fraction;
  final Color primary;
  final Color deep;
  final Color inactive;
  final bool dragging;
  final String valueText;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width / 2 - 28, 104.0);
    final center = Offset(size.width / 2, 126);
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i <= 20; i++) {
      final angle = math.pi + math.pi * i / 20;
      final inner = center + Offset(math.cos(angle), math.sin(angle)) * (radius - (i % 5 == 0 ? 13 : 8));
      final outer = center + Offset(math.cos(angle), math.sin(angle)) * (radius - 3);
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = i / 20 <= fraction ? primary : inactive
          ..strokeWidth = i % 5 == 0 ? 2.4 : 1.6
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = inactive.withValues(alpha: 0.45)
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    if (fraction > 0) {
      canvas.drawArc(
        rect,
        math.pi,
        math.pi * fraction,
        false,
        Paint()
          ..shader = LinearGradient(colors: [deep, primary])
              .createShader(rect)
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
    final angle = math.pi + math.pi * fraction;
    final thumb = center + Offset(math.cos(angle), math.sin(angle)) * radius;
    final thumbRadius = dragging ? 19.0 : 16.0;
    canvas.drawCircle(thumb, thumbRadius, Paint()..color = Colors.white);
    canvas.drawCircle(
      thumb,
      thumbRadius,
      Paint()
        ..color = primary
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(thumb, 5, Paint()..color = deep);
    final text = TextPainter(
      text: TextSpan(
        text: valueText,
        style: TextStyle(color: ink, fontSize: 24, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, center - Offset(text.width / 2, 42));
  }

  @override
  bool shouldRepaint(_ArcSliderPainter old) =>
      old.fraction != fraction || old.dragging != dragging || old.ink != ink;
}

/// Filled tide-wave painter for [SpringSliderStyle.waveTide].
class _WaveTidePainter extends CustomPainter {
  _WaveTidePainter(this.fraction, this.primary, this.deep, this.surface);

  final double fraction;
  final Color primary;
  final Color deep;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 20.0;
    final trackWidth = size.width - inset * 2;
    final baseY = size.height - 12;
    Offset crest(double f) => Offset(
          inset + trackWidth * f,
          20 + math.sin(f * math.pi * 4) * 6,
        );
    final bg = Path()
      ..moveTo(inset, baseY)
      ..lineTo(inset + trackWidth, baseY)
      ..lineTo(inset + trackWidth, 26)
      ..lineTo(inset, 26)
      ..close();
    canvas.drawPath(bg, Paint()..color = surface);
    if (fraction > 0) {
      final tide = Path()..moveTo(inset, baseY);
      const steps = 64;
      for (var i = 0; i <= steps; i++) {
        final f = fraction * i / steps;
        final p = crest(f);
        tide.lineTo(p.dx, p.dy);
      }
      tide
        ..lineTo(inset + trackWidth * fraction, baseY)
        ..close();
      canvas.drawPath(
        tide,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [primary, deep],
          ).createShader(Offset.zero & size),
      );
    }
    final thumb = crest(fraction);
    canvas.drawCircle(
        thumb,
        15,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill);
    canvas.drawCircle(
        thumb,
        15,
        Paint()
          ..color = primary
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke);
    canvas.drawCircle(thumb, 5, Paint()..color = deep);
  }

  @override
  bool shouldRepaint(_WaveTidePainter old) =>
      old.fraction != fraction || old.primary != primary;
}

/// Sine-wave track painter for [SpringSliderStyle.wave].
class _WaveTrackPainter extends CustomPainter {
  _WaveTrackPainter(this.fraction, this.primary, this.deep, this.inactive);

  final double fraction;
  final Color primary;
  final Color deep;
  final Color inactive;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 20.0;
    final trackWidth = size.width - inset * 2;
    final amplitude = 3 + 8 * fraction;
    Offset pointAt(double f) {
      final x = inset + trackWidth * f;
      final y = size.height / 2 + math.sin(f * math.pi * 4) * amplitude;
      return Offset(x, y);
    }

    Path wavePath(double from, double to) {
      final path = Path();
      const steps = 64;
      for (var i = 0; i <= steps; i++) {
        final f = from + (to - from) * i / steps;
        final p = pointAt(f);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      return path;
    }

    canvas.drawPath(
        wavePath(0, 1),
        Paint()
          ..color = inactive
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke);
    if (fraction > 0) {
      canvas.drawPath(
          wavePath(0, fraction),
          Paint()
            ..shader = LinearGradient(colors: [deep, primary])
                .createShader(Offset.zero & size)
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke);
    }
    final thumb = pointAt(fraction);
    canvas.drawCircle(
        thumb,
        13,
        Paint()..color = primary.withValues(alpha: 0.25));
    canvas.drawCircle(thumb, 10, Paint()..color = Colors.white);
    canvas.drawCircle(
        thumb,
        10,
        Paint()
          ..color = primary
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke);
    canvas.drawCircle(thumb, 3.4, Paint()..color = deep);
  }

  @override
  bool shouldRepaint(_WaveTrackPainter old) =>
      old.fraction != fraction || old.primary != primary;
}


/// Real emoji glyph with a unique morph: it flips, bounces and wiggles
/// into place, full colour when active and softly greyed when not.
class _EmojiGlyph extends StatelessWidget {
  const _EmojiGlyph({super.key, required this.emoji, required this.size,
      this.active = true, this.picked = false, this.index = 0});
  final String emoji;
  final double size;
  final bool active;
  final bool picked;
  final int index;

  @override
  Widget build(BuildContext context) {
    final glyph = Text(emoji,
        style: TextStyle(fontSize: size, height: 1.0));
    final coloured = active
        ? glyph
        : ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              0.33, 0.59, 0.11, 0, 0,
              0.33, 0.59, 0.11, 0, 0,
              0.33, 0.59, 0.11, 0, 0,
              0, 0, 0, 0.45, 0,
            ]),
            child: glyph);
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('emoji-$emoji-$active-$picked'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 640 + index * 60),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        final c = t.clamp(0.0, 1.0);
        final bounce = math.sin(c * math.pi);
        final wiggle = math.sin(c * math.pi * 3) * (1 - c);
        return Transform.translate(
          offset: Offset(0, picked ? -10 * bounce : -4 * bounce),
          child: Transform.rotate(
            angle: (picked ? 0.22 : 0.10) * wiggle,
            child: Transform.scale(
              scale: (picked ? 0.72 : 0.88) +
                  (picked ? 0.40 : 0.12) * c +
                  0.10 * bounce,
              child: child,
            ),
          ),
        );
      },
      child: coloured,
    );
  }
}

/// One real-emoji rating step on a glass disc, with a mini-emoji burst
/// when it becomes the picked step.
class _EmojiRatingStep extends StatelessWidget {
  const _EmojiRatingStep({required this.emoji, required this.active,
      required this.picked, required this.index, required this.palette,
      this.size = 36});
  final String emoji;
  final bool active;
  final bool picked;
  final int index;
  final SpringPalette palette;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(alignment: Alignment.center, clipBehavior: Clip.none,
        children: [
      AnimatedContainer(
        duration: Duration(milliseconds: 380 + index * 55),
        curve: Curves.easeOutCubic,
        width: size + 12, height: size + 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: picked
              ? palette.primary.withValues(alpha: 0.20)
              : active
                  ? palette.primary.withValues(alpha: 0.12)
                  : context.springCard,
          border: Border.all(
              color: picked
                  ? palette.primary.withValues(alpha: 0.75)
                  : active
                      ? palette.primary.withValues(alpha: 0.42)
                      : context.springSubInk.withValues(alpha: 0.14),
              width: picked ? 1.8 : 1.2),
          boxShadow: picked
              ? [BoxShadow(color: palette.primary.withValues(alpha: 0.34),
                  blurRadius: 18, offset: const Offset(0, 7))]
              : null,
        ),
      ),
      if (picked)
        for (var k = 0; k < 5; k++)
          TweenAnimationBuilder<double>(
            key: ValueKey<String>('emoji-burst-$index-$k'),
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 780 + k * 60),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) {
              final a = -math.pi / 2 + (k - 2) * 0.55;
              return Transform.translate(
                offset: Offset(math.cos(a) * 34 * t,
                    math.sin(a) * 34 * t - 8 * t),
                child: Opacity(
                  opacity: (1 - t).clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: t * (k.isEven ? 1.6 : -1.6),
                    child: Text(emoji,
                        style: const TextStyle(fontSize: 13, height: 1.0)),
                  ),
                ),
              );
            },
          ),
      _EmojiGlyph(emoji: emoji, size: size, active: active,
          picked: picked, index: index),
    ]);
  }
}

/// Clips a star to its left [fraction], so a half star fills from the
/// left edge exactly (never the right half).
class _LeftFractionClipper extends CustomClipper<Rect> {
  const _LeftFractionClipper(this.fraction);
  final double fraction;
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction.clamp(0.0, 1.0), size.height);
  @override
  bool shouldReclip(_LeftFractionClipper old) => old.fraction != fraction;
}

