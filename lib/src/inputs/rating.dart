part of 'inputs.dart';

// ---------------------------------------------------------------------------
// Rating
// ---------------------------------------------------------------------------

/// Visual style for [SpringRating].
enum SpringRatingStyle {
  /// Hearts pop and fill in sequence.
  hearts,

  /// Mood faces from very dissatisfied to very satisfied.
  moodFaces,

  /// Signal bars of growing height light up.
  signalBars,

  /// Rotated gem diamonds sparkle when active.
  gems,

  /// A clear glass lens slides over the stars, magnifying the pick.
  glassLens,

  /// Liquid rises inside each star outline like a filling glass.
  liquidFillStars,

  /// Stars sit on an arc; a satellite dot orbits the active ones.
  orbitStars,

  /// Stars stretch and bridge like goo before snapping round.
  gooeyStars,

  /// Confetti bursts over the stars as the rating lands.
  confettiRating,

  /// Mood faces morph: the picked face grows, the rest shrink back.
  emojiMorph,
  /// Stars bounce in sequence with squash.
  starBounce,

  /// Stars with animated score pill.
  scorePill,

  /// Mood gauge arc fills.
  moodGauge,

  /// Score flies to badge.
  scoreFly,

  /// Stars plus selectable tags.
  ratingTags,

  /// Score wheel rolls.
  scoreWheel,

  /// Half-star precision fill.
  halfStars,

  /// Mood slider faces.
  moodSlider,

  /// Review distribution bars.
  reviewBars,

  /// Stars morph to thanks check.
  thanksMorph,
}

/// A controlled rating selector with ten premium styles.
///
/// Real-use API: [value] from 0 to [count], [onChanged], optional
/// [labels] shown under the row and [color]. Tap or slide across.
///
/// ```dart
/// SpringRating(
///   value: rating,
///   style: SpringRatingStyle.hearts,
///   onChanged: (v) => setState(() => rating = v),
/// )
/// ```
class SpringRating extends StatelessWidget {
  /// Creates a rating selector.
  const SpringRating({
    super.key,
    required this.value,
    required this.onChanged,
    this.count = 5,
    this.style = SpringRatingStyle.hearts,
    this.color,
    this.labels,
  });

  /// Current rating, 0 (none) to [count].
  final int value;

  /// Called with the picked rating, 1 to [count].
  final ValueChanged<int> onChanged;

  /// Number of steps.
  final int count;

  /// Visual style.
  final SpringRatingStyle style;

  /// Recolors active steps; null uses the active palette.
  final Color? color;

  /// Optional per-step labels; the active one shows under the row.
  final List<String>? labels;

  static const _faces = ['😖', '😕', '😐', '🙂', '😍'];

  void _pickAt(double dx, double width) {
    final picked = (dx / (width / count)).ceil().clamp(1, count);
    if (picked != value) {
      SpringHaptics.selection();
      onChanged(picked);
    }
  }

  Widget _step(BuildContext context, int index, SpringPalette palette) {
    final active = index < value;
    final inactive = context.springSubInk.withValues(alpha: 0.35);
    switch (style) {
      case SpringRatingStyle.hearts:
        return _RatingStep(active: active, index: index, palette: palette,
            icon: active ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 36);
      case SpringRatingStyle.moodFaces:
        return _EmojiRatingStep(
            emoji: _faces[(index * (_faces.length - 1) / math.max(1, count - 1)).round().clamp(0, _faces.length - 1)],
            active: active, picked: index == value - 1,
            index: index, palette: palette, size: 34);
      case SpringRatingStyle.signalBars:
        return TweenAnimationBuilder<double>(
          key: ValueKey<bool>(active),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 560 + index * 70),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -4 * math.sin(t * math.pi) : 0),
            child: Transform.scale(scale: active ? 0.8 + 0.2 * t : 1, child: child),
          ),
          child: AnimatedContainer(
            duration: Duration(milliseconds: 420 + index * 70), curve: Curves.easeOutCubic,
            width: 34, height: 16.0 + index * 10,
            decoration: BoxDecoration(
              gradient: active ? palette.flood : null,
              color: active ? null : context.springSurface,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: active ? Colors.white.withValues(alpha: 0.5) : inactive),
              boxShadow: active ? [BoxShadow(color: palette.primary.withValues(alpha: 0.38), blurRadius: 14, offset: const Offset(0, 6))] : null,
            ),
            child: active ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
          ),
        );

      case SpringRatingStyle.glassLens:
        return _RatingStep(active: active, index: index, palette: palette,
            icon: active ? Icons.star_rounded : Icons.star_outline_rounded,
            size: index == value - 1 ? 44 : 36, disc: false);
      case SpringRatingStyle.liquidFillStars:
        return TweenAnimationBuilder<double>(
          key: ValueKey<bool>(active),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 640 + index * 80),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Transform.scale(
              scale: active ? 0.9 + 0.1 * t + math.sin(t * math.pi) * 0.08 : 1,
              child: child),
          child: Stack(alignment: Alignment.center, children: [
            Icon(Icons.star_outline_rounded, size: 42,
                color: context.springSubInk.withValues(alpha: 0.4)),
            if (active)
              TweenAnimationBuilder<double>(
                key: ValueKey<String>('fill-$index'),
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 640 + index * 80),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) => ClipRect(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    widthFactor: 1,
                    heightFactor: t.clamp(0.02, 1.0),
                    child: ShaderMask(
                      shaderCallback: (b) => palette.flood.createShader(b),
                      child: const Icon(Icons.star_rounded,
                          size: 42, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ]),
        );
      case SpringRatingStyle.orbitStars:
        final arcY = -16 * math.sin(math.pi * index / math.max(1, count - 1));
        return Transform.translate(
          offset: Offset(0, arcY),
          child: Stack(alignment: Alignment.center, clipBehavior: Clip.none,
              children: [
            _RatingStep(active: active, index: index, palette: palette,
                icon: active ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 36),
            if (active)
              TweenAnimationBuilder<double>(
                key: ValueKey<String>('orbit-$index'),
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 1100 + index * 120),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) {
                  final a = t * math.pi * 2 + index;
                  return Transform.translate(
                    offset: Offset(math.cos(a) * 27, math.sin(a) * 12),
                    child: Container(width: 7, height: 7,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle, color: palette.primary)),
                  );
                },
              ),
          ]),
        );
      case SpringRatingStyle.gooeyStars:
        return TweenAnimationBuilder<double>(
          key: ValueKey<bool>(active),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 620 + index * 70),
          curve: Curves.easeOutBack,
          builder: (context, t, child) {
            final stretch = active ? math.sin(t.clamp(0.0, 1.0) * math.pi) : 0.0;
            return Transform.scale(
                scaleX: 1 + 0.5 * stretch,
                scaleY: 1 - 0.2 * stretch,
                child: child);
          },
          child: Stack(alignment: Alignment.center, clipBehavior: Clip.none,
              children: [
            if (active && index < value - 1)
              Transform.translate(
                offset: const Offset(29, 0),
                child: Container(width: 20, height: 12,
                    decoration: BoxDecoration(
                        gradient: palette.flood,
                        borderRadius: BorderRadius.circular(999))),
              ),
            active
                ? ShaderMask(
                    shaderCallback: (b) => palette.flood.createShader(b),
                    child: const Icon(Icons.star_rounded,
                        size: 40, color: Colors.white))
                : Icon(Icons.star_outline_rounded, size: 40,
                    color: context.springSubInk.withValues(alpha: 0.38)),
          ]),
        );
      case SpringRatingStyle.confettiRating:
        return Stack(alignment: Alignment.center, clipBehavior: Clip.none,
            children: [
          _RatingStep(active: active, index: index, palette: palette,
              icon: active ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 38),
          if (active)
            for (var k = 0; k < 10; k++)
              TweenAnimationBuilder<double>(
                key: ValueKey<String>('confetti-$index-$k'),
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 900 + index * 80),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) {
                  final a = -math.pi / 2 + (k - 4.5) * 0.32;
                  final dx = math.cos(a) * 34 * t;
                  final dy = math.sin(a) * 40 * t + 46 * t * t;
                  return Transform.translate(
                    offset: Offset(dx, dy),
                    child: Transform.rotate(
                      angle: t * (k.isEven ? 4.0 : -4.0),
                      child: Opacity(
                        opacity: (1 - t).clamp(0.0, 1.0),
                        child: Container(
                          width: k % 3 == 0 ? 5 : 8, height: 4,
                          decoration: BoxDecoration(
                            color: [palette.primary, palette.deep, palette.accent][k % 3],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
        ]);
      case SpringRatingStyle.emojiMorph:
        final picked = index == value - 1;
        return AnimatedScale(
          duration: const Duration(milliseconds: 460),
          curve: Curves.easeOutBack,
          scale: picked ? 1.12 : (active ? 0.97 : 0.84),
          child: _EmojiRatingStep(
              emoji: _faces[(index * (_faces.length - 1) / math.max(1, count - 1)).round().clamp(0, _faces.length - 1)],
              active: active, picked: picked,
              index: index, palette: palette, size: picked ? 38 : 34),
        );
      case SpringRatingStyle.starBounce:
      case SpringRatingStyle.scorePill:
      case SpringRatingStyle.moodGauge:
      case SpringRatingStyle.scoreFly:
      case SpringRatingStyle.ratingTags:
      case SpringRatingStyle.scoreWheel:
        // Whole-layout reel styles are dispatched to _ReelRating in build().
        return const SizedBox.shrink();
      case SpringRatingStyle.halfStars:
        return TweenAnimationBuilder<double>(
          key: ValueKey<String>('halfStars-$index-$active'),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 620 + index * 80),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -10 * math.sin(t.clamp(0.0,1.0) * math.pi) : 0),
            child: Transform.scale(scale: active ? 0.85 + 0.25 * t.clamp(0.0,1.0) : 0.92, child: child)),
          child: _RatingStep(active: active, index: index, palette: palette,
              icon: active ? Icons.star_rounded : Icons.star_outline_rounded, size: 38),
        );
      case SpringRatingStyle.moodSlider:
        return TweenAnimationBuilder<double>(
          key: ValueKey<String>('moodSlider-$index-$active'),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 620 + index * 80),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -10 * math.sin(t.clamp(0.0,1.0) * math.pi) : 0),
            child: Transform.scale(scale: active ? 0.85 + 0.25 * t.clamp(0.0,1.0) : 0.92, child: child)),
          child: _RatingStep(active: active, index: index, palette: palette,
              icon: active ? Icons.star_rounded : Icons.star_outline_rounded, size: 38),
        );
      case SpringRatingStyle.reviewBars:
        return TweenAnimationBuilder<double>(
          key: ValueKey<String>('reviewBars-$index-$active'),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 620 + index * 80),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -10 * math.sin(t.clamp(0.0,1.0) * math.pi) : 0),
            child: Transform.scale(scale: active ? 0.85 + 0.25 * t.clamp(0.0,1.0) : 0.92, child: child)),
          child: _RatingStep(active: active, index: index, palette: palette,
              icon: active ? Icons.star_rounded : Icons.star_outline_rounded, size: 38),
        );
      case SpringRatingStyle.thanksMorph:
        return TweenAnimationBuilder<double>(
          key: ValueKey<String>('thanksMorph-$index-$active'),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 620 + index * 80),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -10 * math.sin(t.clamp(0.0,1.0) * math.pi) : 0),
            child: Transform.scale(scale: active ? 0.85 + 0.25 * t.clamp(0.0,1.0) : 0.92, child: child)),
          child: _RatingStep(active: active, index: index, palette: palette,
              icon: active ? Icons.star_rounded : Icons.star_outline_rounded, size: 38),
        );
      case SpringRatingStyle.gems:
        return TweenAnimationBuilder<double>(
          key: ValueKey<bool>(active),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 640 + index * 70),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, active ? -6 * math.sin(t * math.pi) : 0),
            child: Transform.rotate(angle: active ? (1 - t) * 0.6 : 0, child: child),
          ),
          child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
            if (active)
              for (var k = 0; k < 6; k++)
                TweenAnimationBuilder<double>(
                  key: ValueKey<String>('gem-$index-$k'),
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 640 + index * 70),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, _) {
                    final a = k * math.pi / 3;
                    return Transform.translate(
                      offset: Offset(math.cos(a) * (12 + 16 * t), math.sin(a) * (12 + 16 * t)),
                      child: Opacity(opacity: (1 - t) * 0.9, child: Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: palette.primary))),
                    );
                  },
                ),
            Transform.rotate(
              angle: math.pi / 4,
              child: AnimatedContainer(
                duration: Duration(milliseconds: 420 + index * 70), curve: Curves.easeOutCubic,
                width: 30, height: 30,
                decoration: BoxDecoration(
                  gradient: active ? palette.flood : null,
                  color: active ? null : context.springSurface,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: active ? Colors.white.withValues(alpha: 0.55) : inactive, width: 1.6),
                  boxShadow: active ? [BoxShadow(color: palette.primary.withValues(alpha: 0.42), blurRadius: 16, offset: const Offset(0, 6))] : null,
                ),
                child: active ? Center(child: Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white))) : null,
              ),
            ),
          ]),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    final label = labels != null && value >= 1 && value <= labels!.length
        ? labels![value - 1]
        : null;
    final Widget body;
    if (style.index >= SpringRatingStyle.starBounce.index) {
      // Reel layouts are fixed-width cards; scale down when narrow.
      body = FittedBox(
        fit: BoxFit.scaleDown,
        child: _ReelRating(
          value: value,
          onChanged: onChanged,
          style: style,
          palette: palette,
        ),
      );
    } else {
      body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = math.min(constraints.maxWidth, count * 64.0);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _pickAt(d.localPosition.dx, width),
              onHorizontalDragUpdate: (d) =>
                  _pickAt(d.localPosition.dx, width),
              child: SizedBox(
                width: width,
                height: style == SpringRatingStyle.signalBars
                    ? 72
                    : (style == SpringRatingStyle.orbitStars ||
                            style == SpringRatingStyle.confettiRating)
                        ? 90
                        : 68,
                child: Stack(clipBehavior: Clip.none, children: [
                  Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment:
                      style == SpringRatingStyle.signalBars
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.center,
                  children: [
                    for (var i = 0; i < count; i++)
                      Expanded(child: Align(alignment: style == SpringRatingStyle.signalBars ? Alignment.bottomCenter : Alignment.center, child: _step(context, i, palette))),
                  ],
                  ),
                  if (style == SpringRatingStyle.glassLens && value > 0)
                    AnimatedPositioned(
                      duration: _motionDuration(
                        context,
                        const Duration(milliseconds: 460),
                      ),
                      curve: Curves.easeOutCubic,
                      left: (width / count) * (value - 0.5) - 33,
                      top: 1,
                      child: IgnorePointer(
                        child: Container(
                          width: 66, height: 66,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(
                                alpha: context.springIsDark ? 0.05 : 0.10),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.85),
                                width: 1.4),
                          ),
                          child: Center(
                            child: ShaderMask(
                              shaderCallback: (b) => palette.flood.createShader(b),
                              child: const Icon(Icons.star_rounded,
                                  size: 52, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            );
          },
        ),
        if (label != null) ...[
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                        begin: const Offset(0, 0.4), end: Offset.zero)
                    .animate(animation),
                child: child,
              ),
            ),
            child: Text(label,
                key: ValueKey<String>(label),
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: context.springInk)),
          ),
        ],
        ],
      );
    }
    return _SpringAdjustable(
      label: 'Rating',
      value: label == null
          ? '$value of $count'
          : '$value of $count, $label',
      increasedValue: '${(value + 1).clamp(0, count)} of $count',
      decreasedValue: '${(value - 1).clamp(0, count)} of $count',
      onIncrease: value < count
          ? () {
              SpringHaptics.selection();
              onChanged(value + 1);
            }
          : null,
      onDecrease: value > 1
          ? () {
              SpringHaptics.selection();
              onChanged(value - 1);
            }
          : null,
      touchTarget: true,
      child: RepaintBoundary(child: body),
    );
  }
}

// --- Reel rating mechanics (demos 14-23): each style is a whole layout ---
class _ReelRating extends StatefulWidget {
  const _ReelRating({required this.value, required this.onChanged,
      required this.style, required this.palette});
  final int value;
  final ValueChanged<int> onChanged;
  final SpringRatingStyle style;
  final SpringPalette palette;
  @override
  State<_ReelRating> createState() => _ReelRatingState();
}

class _ReelRatingState extends State<_ReelRating> {
  final Set<String> _tags = {};
  double _half = 3.5;
  static const _moods = ['Awful', 'Bad', 'Okay', 'Good', 'Love it!'];
  static const _faces = ['😖', '😕', '😐', '🙂', '😍'];
  int get v => widget.value.clamp(0, 5);
  SpringPalette get pal => widget.palette;
  void pick(int n) {
    if (n != v) { SpringHaptics.selection(); widget.onChanged(n.clamp(1, 5)); }
  }
  Widget starIcon(bool active, double size) => active
      ? ShaderMask(shaderCallback: (b) => pal.flood.createShader(b),
          child: Icon(Icons.star_rounded, size: size, color: Colors.white))
      : Icon(Icons.star_outline_rounded, size: size,
          color: context.springSubInk.withValues(alpha: 0.38));
  Widget starsRow({double size = 40, double gap = 10}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++) ...[
          if (i > 1) SizedBox(width: gap),
          GestureDetector(onTap: () => pick(i), child: starIcon(i <= v, size)),
        ],
      ]);
  static const _gold = Color(0xFFFFC94D);
  static const _card = Color(0xFF171423);
  Widget goldStar(bool active, double size) => Icon(
      active ? Icons.star_rounded : Icons.star_outline_rounded, size: size,
      color: active ? _gold : const Color(0xFF8E8AA8),
      shadows: active ? const [Shadow(color: Color(0x66FFC94D), blurRadius: 14)] : null);
  Widget darkCard(Widget child, {double width = 330}) => Container(
      width: width, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF2A2540))),
      child: child);
  Widget caption(String text) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Text(text, key: ValueKey<String>(text),
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900,
              color: context.springInk)));

  @override
  Widget build(BuildContext context) {
    switch (widget.style) {
      case SpringRatingStyle.starBounce:
        const words = ['Awful', 'Bad', 'Okay', 'Good', 'Amazing!'];
        return darkCard(Column(mainAxisSize: MainAxisSize.min, children: [
          Text(v == 0 ? 'Tap to rate' : words[v - 1],
              style: const TextStyle(color: _gold, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            for (var i = 1; i <= 5; i++)
              GestureDetector(onTap: () => pick(i),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey<String>('bounce-$i-${i <= v}-$v'),
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 620 + i * 110),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, child) {
                    final hop = i <= v ? math.sin(t * math.pi) : 0.0;
                    final spin = i == 5 && v == 5 ? (1 - t) * 6.28 : 0.0;
                    return Transform.translate(offset: Offset(0, -16 * hop),
                      child: Transform.rotate(angle: spin,
                        child: Transform.scale(scale: 1 + 0.22 * hop, child: child)));
                  },
                  child: goldStar(i <= v, 42))),
          ]),
        ]));
      case SpringRatingStyle.scorePill:
        // Reel: 0-10 number cells, sliding pill, mood bubble, Not/Very likely.
        final score = v * 2;
        const pillColors = [Color(0xFFEF4444), Color(0xFFF97316), Color(0xFFFACC15), Color(0xFF22C55E), Color(0xFF2EE6A8)];
        return darkCard(LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth; final cell = (w - 40) / 11;
          void setScore(double dx) => pick(((dx / w * 10).round() / 2).ceil().clamp(1, 5).toInt());
          return GestureDetector(
            onTapDown: (d) => setScore(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => setScore(d.localPosition.dx),
            child: SizedBox(height: 96, child: Stack(children: [
              Positioned(right: 0, top: 0, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFF241F3D),
                    borderRadius: BorderRadius.circular(999)),
                child: Text(v == 0 ? 'Rate' : '${_moods[v - 1]}',
                    style: TextStyle(color: v == 0 ? Colors.white70 : pillColors[v - 1],
                        fontSize: 11, fontWeight: FontWeight.w800)))),
              for (var n = 0; n <= 10; n++)
                Positioned(left: n * (cell + 4), top: 34, child: Container(
                  width: cell, height: 30, alignment: Alignment.center,
                  decoration: BoxDecoration(color: const Color(0xFF241F3D),
                      borderRadius: BorderRadius.circular(7)),
                  child: Text('$n', style: const TextStyle(color: Color(0xFFB9B4D6),
                      fontSize: 11, fontWeight: FontWeight.w700)))),
              AnimatedPositioned(duration: const Duration(milliseconds: 560),
                curve: Curves.easeOutBack, top: 31,
                left: (score * (cell + 4) - 3).clamp(0.0, w - cell - 6),
                child: Container(width: cell + 6, height: 36, alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: v == 0 ? const Color(0xFF3A3460) : pillColors[v - 1],
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: [BoxShadow(color: (v == 0 ? Colors.transparent : pillColors[v - 1]).withValues(alpha: 0.55), blurRadius: 16)]),
                  child: Text('$score', style: const TextStyle(color: Color(0xFF10101C),
                      fontSize: 13, fontWeight: FontWeight.w900)))),
              const Positioned(left: 0, bottom: 0, child: Text('Not likely',
                  style: TextStyle(color: Color(0xFF8E8AA8), fontSize: 10))),
              const Positioned(right: 0, bottom: 0, child: Text('Very likely',
                  style: TextStyle(color: Color(0xFF8E8AA8), fontSize: 10))),
            ])));
        }));
      case SpringRatingStyle.moodGauge:
        return darkCard(Row(children: [
          Expanded(child: GestureDetector(
            onTapDown: (d) => pick((d.localPosition.dx / 190 * 5).ceil()),
            onHorizontalDragUpdate: (d) => pick((d.localPosition.dx / 190 * 5).ceil()),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: v / 5), duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) => SizedBox(width: 190, height: 118,
                child: Stack(alignment: Alignment.bottomCenter, children: [
                  SpringDecorative(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          size: const Size(190, 118),
                          painter: _GaugePainter(
                            t,
                            pal,
                            const Color(0xFF241F3D),
                          ),
                        ),
                      ),
                    ),
                  Positioned(bottom: 14, child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    child: _EmojiGlyph(key: ValueKey<int>(v),
                        emoji: _faces[(v - 1).clamp(0, 4)], size: 40, active: v > 0, picked: v > 0))),
                ]))))),
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(v == 0 ? 'Drag' : _moods[v - 1],
                style: const TextStyle(color: _gold, fontSize: 16, fontWeight: FontWeight.w900)),
            const Text('Your mood', style: TextStyle(color: Color(0xFF8E8AA8), fontSize: 11)),
          ]),
        ]));
      case SpringRatingStyle.scoreFly:
        final avg = v == 5 ? '4.3' : '4.2';
        return darkCard(SizedBox(height: 128, child: Stack(children: [
          Positioned(left: 0, right: 0, top: 0, child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: const Color(0xFF201B36),
                borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Container(width: 28, height: 28, alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFF6D5DF6),
                    borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.coffee_rounded, size: 16, color: Colors.white)),
              const SizedBox(width: 8),
              const Text('Ceramic Mug', style: TextStyle(color: Colors.white,
                  fontSize: 13, fontWeight: FontWeight.w800)),
              const Spacer(),
              goldStar(true, 16), const SizedBox(width: 4),
              AnimatedSwitcher(duration: const Duration(milliseconds: 450),
                transitionBuilder: (child, a) => SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0, 0.7), end: Offset.zero).animate(a),
                    child: FadeTransition(opacity: a, child: child)),
                child: Text(avg, key: ValueKey<String>(avg),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900))),
              const SizedBox(width: 6),
              const Text('(129)', style: TextStyle(color: Color(0xFF8E8AA8), fontSize: 11)),
            ]))),
          const Positioned(left: 0, bottom: 18, child: Text('Rate it',
              style: TextStyle(color: Color(0xFFB9B4D6), fontSize: 12))),
          Positioned(right: 0, bottom: 4, child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 1; i <= 5; i++) ...[
              if (i > 1) const SizedBox(width: 8),
              GestureDetector(onTap: () => pick(i), child: goldStar(i <= v, 34)),
            ]],
          )),
          if (v > 0)
            TweenAnimationBuilder<double>(
              key: ValueKey<int>(v), tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 780), curve: Curves.easeOutCubic,
              builder: (context, t, _) {
                final sx = 92.0 + (v - 1) * 42, sy = 88.0;
                final x = sx + (238 - sx) * t;
                final y = sy + (12 - sy) * t - math.sin(t * math.pi) * 30;
                return Positioned(left: x, top: y,
                  child: Opacity(opacity: (1 - t * t).clamp(0.0, 1.0),
                    child: Transform.scale(scale: 1 - 0.6 * t, child: goldStar(true, 30))));
              }),
        ])));
      case SpringRatingStyle.ratingTags:
        const tags = ['Fast', 'Friendly', 'Clean', 'Tasty'];
        return darkCard(Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++) ...[
              if (i > 1) const SizedBox(width: 10),
              GestureDetector(onTap: () => pick(i), child: goldStar(i <= v, 32)),
            ]],
          ),
          const SizedBox(height: 10),
          const Text('What went well?', style: TextStyle(color: Color(0xFFB9B4D6), fontSize: 12)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
            for (var i = 0; i < tags.length; i++)
              TweenAnimationBuilder<double>(
                key: ValueKey<String>('tag-$v-$i'), tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 420 + i * 80), curve: Curves.easeOutBack,
                builder: (context, t, child) => Transform.scale(
                    scale: t.clamp(0.0, 1.0), child: Opacity(opacity: t.clamp(0.0, 1.0), child: child)),
                child: GestureDetector(
                  onTap: () => setState(() =>
                      _tags.contains(tags[i]) ? _tags.remove(tags[i]) : _tags.add(tags[i])),
                  child: AnimatedContainer(duration: const Duration(milliseconds: 280),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(999),
                      gradient: _tags.contains(tags[i])
                          ? const LinearGradient(colors: [Color(0xFF38BDF8), Color(0xFF2563EB)]) : null,
                      color: _tags.contains(tags[i]) ? null : const Color(0xFF241F3D),
                      border: Border.all(color: const Color(0xFF3A3460))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (_tags.contains(tags[i])) ...[
                        const Icon(Icons.check_rounded, size: 14, color: Colors.white),
                        const SizedBox(width: 4)],
                      Text(tags[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800,
                          color: _tags.contains(tags[i]) ? Colors.white : const Color(0xFFB9B4D6))),
                    ])))),
          ]),
        ]));
      case SpringRatingStyle.scoreWheel:
        final score = v == 0 ? 3 : (v == 5 ? 9 : v * 2 - 1);
        final word = score <= 3 ? 'Poor' : score <= 5 ? 'Okay' : score <= 7 ? 'Good' : 'Great!';
        return darkCard(GestureDetector(
          onVerticalDragUpdate: (d) {
            if (d.delta.dy < -4) pick(v + 1);
            if (d.delta.dy > 4) pick(v - 1);
          },
          child: Row(children: [
            SizedBox(width: 130, height: 150, child: Stack(alignment: Alignment.center, children: [
              Container(width: 96, height: 46,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
                    color: const Color(0xFF201B36),
                    border: Border.all(color: const Color(0xFF2EE6A8), width: 1.4))),
              Column(mainAxisSize: MainAxisSize.min, children: [
                for (var d = -2; d <= 2; d++)
                  Transform(
                    transform: Matrix4.identity()..setEntry(3, 2, 0.004)..rotateX(d * 0.5),
                    alignment: Alignment.center,
                    child: Opacity(opacity: d == 0 ? 1 : 0.4 - d.abs() * 0.12,
                      child: Text('${(score + d).clamp(0, 10)}',
                          style: TextStyle(fontSize: d == 0 ? 30 : 20,
                              fontWeight: FontWeight.w900, height: 1.25,
                              color: d == 0 ? Colors.white : const Color(0xFF8E8AA8))))),
              ]),
            ])),
            const SizedBox(width: 18),
            Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(word, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900,
                  color: score <= 3 ? const Color(0xFFF472B6) : const Color(0xFF2EE6A8))),
              const Text('out of 10', style: TextStyle(color: Color(0xFF8E8AA8), fontSize: 11)),
            ]),
          ])));
      case SpringRatingStyle.halfStars:
        return Column(mainAxisSize: MainAxisSize.min, children: [
          LayoutBuilder(builder: (context, c) {
            final w = math.min(c.maxWidth, 300.0);
            void setHalf(double dx) {
              final n = ((dx / w * 5) * 2).ceil() / 2;
              setState(() => _half = n.clamp(0.5, 5.0));
              pick(n.ceil());
            }
            return GestureDetector(
              onTapDown: (d) => setHalf(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => setHalf(d.localPosition.dx),
              child: SizedBox(width: w, height: 56, child: Row(children: [
                for (var i = 1; i <= 5; i++)
                  Expanded(child: Stack(alignment: Alignment.center, children: [
                    Icon(Icons.star_outline_rounded, size: 44,
                        color: context.springSubInk.withValues(alpha: 0.38)),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: (_half - (i - 1)).clamp(0.0, 1.0)),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => SizedBox(
                        width: 44, height: 44,
                        child: ClipRect(
                          clipper: _LeftFractionClipper(t),
                          child: ShaderMask(
                            shaderCallback: (b) => pal.flood.createShader(b),
                            child: const Icon(Icons.star_rounded, size: 44,
                                color: Colors.white))))),
                  ])),
              ])));
          }),
          caption('${_half.toStringAsFixed(1)} / 5'),
        ]);
      case SpringRatingStyle.moodSlider:
        return LayoutBuilder(builder: (context, c) {
          final w = math.min(c.maxWidth, 320.0);
          return Column(mainAxisSize: MainAxisSize.min, children: [
            GestureDetector(
              onTapDown: (d) => pick((d.localPosition.dx / w * 5).ceil()),
              onHorizontalDragUpdate: (d) => pick((d.localPosition.dx / w * 5).ceil()),
              child: SizedBox(width: w, height: 72, child: Stack(children: [
                Positioned(top: 30, left: 0, right: 0, child: Container(height: 12,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(colors: [
                      const Color(0xFFE5484D), const Color(0xFFF59E0B), pal.primary])))),
                AnimatedPositioned(duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutBack,
                  left: (w * (v == 0 ? 0.5 : v - 0.5) / 5 - 28).clamp(0.0, w - 56),
                  top: 8,
                  child: Container(width: 56, height: 56,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                      color: context.springCard,
                      border: Border.all(color: pal.primary, width: 1.6)),
                    child: Center(child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 480),
                      transitionBuilder: (child, animation) =>
                          FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.3, end: 1)
                              .animate(CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutBack)),
                          child: RotationTransition(
                            turns: Tween<double>(begin: 0.14, end: 0)
                                .animate(animation),
                            child: child))),
                      child: _EmojiGlyph(
                          key: ValueKey<int>(v),
                          emoji: _faces[(v - 1).clamp(0, 4)], size: 32,
                          active: v > 0, picked: v > 0))))),
              ]))),
            caption(v == 0 ? 'Slide your mood' : _moods[v - 1]),
          ]);
        });
      case SpringRatingStyle.reviewBars:
        const dist = [0.72, 0.18, 0.06, 0.03, 0.01];
        return SizedBox(width: 320, child: Row(children: [
          Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
              key: ValueKey<int>(v), tween: Tween(begin: 0, end: 3.6 + v * 0.24),
              duration: const Duration(milliseconds: 800), curve: Curves.easeOutCubic,
              builder: (context, t, _) => Text(t.toStringAsFixed(1),
                style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900,
                    color: context.springInk))),
            starsRow(size: 18, gap: 3),
          ]),
          const SizedBox(width: 18),
          Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < 5; i++) ...[
              if (i > 0) const SizedBox(height: 7),
              Row(children: [
                Text('${5 - i}', style: TextStyle(fontWeight: FontWeight.w800,
                    color: context.springSubInk)),
                const SizedBox(width: 8),
                Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(999),
                  child: Stack(children: [
                    Container(height: 10, color: context.springSurface),
                    TweenAnimationBuilder<double>(
                      key: ValueKey<String>('bar-$v-$i'),
                      tween: Tween(begin: 0, end: dist[i] * (0.55 + v * 0.11)),
                      duration: Duration(milliseconds: 700 + i * 90),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => FractionallySizedBox(
                        widthFactor: t.clamp(0.0, 1.0),
                        child: Container(height: 10,
                          decoration: BoxDecoration(gradient: pal.flood,
                            borderRadius: BorderRadius.circular(999))))),
                  ]))),
              ]),
            ],
          ])),
        ]));
      case SpringRatingStyle.thanksMorph:
        final done = v == 5;
        return SizedBox(width: 320, height: 104, child: Stack(
            alignment: Alignment.center, children: [
          for (var i = 1; i <= 5; i++)
            AnimatedPositioned(duration: const Duration(milliseconds: 650),
              curve: Curves.easeInOutCubic,
              left: done ? 136 : (i - 1) * 56.0 + 28, top: done ? 28 : 8,
              child: GestureDetector(onTap: () => pick(i),
                child: AnimatedScale(duration: const Duration(milliseconds: 650),
                  scale: done ? 0.25 : 1,
                  child: AnimatedOpacity(duration: const Duration(milliseconds: 450),
                    opacity: done ? 0 : 1, child: starIcon(i <= v, 42))))),
          AnimatedScale(duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutBack, scale: done ? 1 : 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(999),
                gradient: pal.flood),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.check_circle_rounded, color: Colors.white),
                SizedBox(width: 8),
                Text('Thanks!', style: TextStyle(color: Colors.white,
                    fontSize: 17, fontWeight: FontWeight.w900)),
              ]))),
          if (!done)
            Positioned(bottom: 0, child: caption(
                v == 0 ? 'Tap 5 stars' : 'Tap the 5th star')),
        ]));
      default:
        return starsRow();
    }
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter(this.t, this.palette, this.track);
  final double t;
  final SpringPalette palette;
  final Color track;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(14, 14, size.width - 28, (size.width - 28));
    final paint = Paint()..style = PaintingStyle.stroke
      ..strokeWidth = 16..strokeCap = StrokeCap.round..color = track;
    canvas.drawArc(rect, math.pi, math.pi, false, paint);
    paint.shader = palette.flood.createShader(rect);
    canvas.drawArc(rect, math.pi, math.pi * t, false, paint);
    for (var i = 0; i <= 10; i++) {
      final a = math.pi + math.pi * i / 10;
      final c = rect.center;
      final r1 = rect.width / 2 + 4, r2 = r1 + (i % 5 == 0 ? 10 : 6);
      canvas.drawLine(
        Offset(c.dx + math.cos(a) * r1, c.dy + math.sin(a) * r1),
        Offset(c.dx + math.cos(a) * r2, c.dy + math.sin(a) * r2),
        Paint()..color = palette.primary.withValues(alpha: 0.55)..strokeWidth = 2);
    }
    final a = math.pi + math.pi * t;
    final c = rect.center;
    canvas.drawLine(c,
      Offset(c.dx + math.cos(a) * (rect.width / 2 - 22),
             c.dy + math.sin(a) * (rect.width / 2 - 22)),
      Paint()..color = palette.deep..strokeWidth = 5..strokeCap = StrokeCap.round);
    canvas.drawCircle(c, 9, Paint()..color = palette.primary);
    canvas.drawCircle(c, 4, Paint()..color = Colors.white);
  }
  @override
  bool shouldRepaint(_GaugePainter old) => old.t != t;
}

