part of 'inputs.dart';

// ===========================================================================
// 35) VELOCITY TILT + DETENT SCRUBBER
// ===========================================================================
/// A slider whose value bubble tilts with drag velocity.
class VelocityTiltSlider extends StatefulWidget {
  const VelocityTiltSlider({super.key});

  @override
  State<VelocityTiltSlider> createState() => _VelocityTiltSliderState();
}

class _VelocityTiltSliderState extends State<VelocityTiltSlider> {
  double _value = 0.55;
  double _tilt = 0;

  @override
  Widget build(BuildContext context) {
    return _SpringAdjustable(
      label: 'Volume',
      value: '${(_value * 100).round()}%',
      increasedValue:
          '${((_value + 0.05).clamp(0.0, 1.0) * 100).round()}%',
      decreasedValue:
          '${((_value - 0.05).clamp(0.0, 1.0) * 100).round()}%',
      onIncrease: _value < 1
          ? () => setState(
                () => _value = (_value + 0.05).clamp(0.0, 1.0),
              )
          : null,
      onDecrease: _value > 0
          ? () => setState(
                () => _value = (_value - 0.05).clamp(0.0, 1.0),
              )
          : null,
      touchTarget: true,
      child: LayoutBuilder(
      builder: (context, c) {
        final x = 14 + (c.maxWidth - 28) * _value;
        return SizedBox(
          height: 104,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: (x - 38).clamp(0.0, c.maxWidth - 76),
                top: 0,
                child: AnimatedRotation(
                  turns: _reduceMotion(context) ? 0 : _tilt / 360,
                  duration: _motionDuration(
                    context,
                    const Duration(milliseconds: 240),
                  ),
                  curve: Curves.easeOutBack,
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: 76,
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      gradient: context.springFlood,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: context.springPrimary.withValues(alpha: 0.45),
                          blurRadius: 16,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text('${(_value * 100).round()}%',
                            style: const TextStyle(color: Colors.white,
                                fontWeight: FontWeight.w900, fontSize: 17)),
                        const Text('VOLUME',
                            style: TextStyle(color: Colors.white70,
                                fontSize: 9,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 72,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (d) {
                    setState(() {
                      _value = (_value + d.delta.dx / (c.maxWidth - 28))
                          .clamp(0.0, 1.0);
                      _tilt = (d.delta.dx * 1.6).clamp(-16.0, 16.0);
                    });
                  },
                  onHorizontalDragEnd: (_) => setState(() => _tilt = 0),
                  child: SizedBox(
                    height: 32,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: context.springSurface,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: _value,
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(
                              gradient: context.springFlood,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        Positioned(
                          left: x - 14,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                  color: context.springPrimary, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 10,
                                    offset: Offset(0, 4)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      ),
    );
  }
}

/// A scrubber that snaps to chapters with haptic detents.
class DetentScrubber extends StatefulWidget {
  const DetentScrubber({super.key});

  @override
  State<DetentScrubber> createState() => _DetentScrubberState();
}

class _DetentScrubberState extends State<DetentScrubber> {
  double _value = 0.33;
  int _chapter = 1;
  bool _dragging = false;
  bool _nearStop = false;
  static const _chapters = ['Intro', 'Hook', 'Demo', 'Outro'];
  static const _stops = [0.0, 0.33, 0.66, 1.0];

  void _goToChapter(int index) {
    final next = index.clamp(0, _chapters.length - 1);
    if (next == _chapter) return;
    SpringHaptics.selection();
    setState(() {
      _chapter = next;
      _value = _stops[next];
      _nearStop = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _SpringAdjustable(
      label: 'Chapter scrubber',
      value: 'Chapter ${_chapter + 1} of ${_chapters.length}, '
          '${_chapters[_chapter]}',
      increasedValue:
          'Chapter ${(_chapter + 2).clamp(1, _chapters.length)} of '
          '${_chapters.length}, '
          '${_chapters[(_chapter + 1).clamp(0, _chapters.length - 1)]}',
      decreasedValue:
          'Chapter ${_chapter.clamp(1, _chapters.length)} of '
          '${_chapters.length}, '
          '${_chapters[(_chapter - 1).clamp(0, _chapters.length - 1)]}',
      onIncrease:
          _chapter < _chapters.length - 1 ? () => _goToChapter(_chapter + 1) : null,
      onDecrease: _chapter > 0 ? () => _goToChapter(_chapter - 1) : null,
      touchTarget: true,
      child: GlassBox(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      child: Column(
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: _nearStop ? context.springFlood : null,
                  color: _nearStop
                      ? null
                      : context.springPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                              begin: const Offset(0, 0.35), end: Offset.zero)
                          .animate(anim),
                      child: child,
                    ),
                  ),
                  child: Text(
                      'Ch. ${_chapter + 1} · ${_chapters[_chapter]}',
                      key: ValueKey(_chapter),
                      style: TextStyle(
                          color:
                              _nearStop ? Colors.white : context.springDeep,
                          fontWeight: FontWeight.w900,
                          fontSize: 12)),
                ),
              ),
              const Spacer(),
              Text('2:${(58 - (_value * 40).round()).toString().padLeft(2, '0')}',
                  style: const TextStyle(fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, c) {
              final trackW = c.maxWidth - 36;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (d) {
                  setState(() => _dragging = true);
                },
                onHorizontalDragUpdate: (d) {
                  var v = (_value + d.delta.dx / trackW).clamp(0.0, 1.0);
                  var near = false;
                  for (var i = 0; i < _stops.length; i++) {
                    final dist = (v - _stops[i]).abs();
                    if (dist < 0.09) {
                      near = true;
                      // Magnetic pull: ease toward the stop instead of
                      // jumping straight onto it, so motion stays smooth.
                      final pull = 1 - dist / 0.09;
                      v = v + (_stops[i] - v) * pull * 0.55;
                      if (dist < 0.03) {
                        if (_chapter != i) SpringHaptics.selection();
                        _chapter = i;
                      }
                    }
                  }
                  setState(() {
                    _value = v;
                    _nearStop = near;
                  });
                },
                onHorizontalDragEnd: (_) {
                  // Glide onto the nearest chapter when released close to it.
                  var best = _stops.first;
                  var bestDist = 1.0;
                  for (var i = 0; i < _stops.length; i++) {
                    final dist = (_value - _stops[i]).abs();
                    if (dist < bestDist) {
                      bestDist = dist;
                      best = _stops[i];
                      _chapter = i;
                    }
                  }
                  setState(() {
                    _dragging = false;
                    if (bestDist < 0.14) _value = best;
                    _nearStop = bestDist < 0.14;
                  });
                },
                onHorizontalDragCancel: () =>
                    setState(() => _dragging = false),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: _value),
                  duration: _motionDuration(
                  context,
                  Duration(milliseconds: _dragging ? 90 : 420),
                ),
                  curve: Curves.easeOutCubic,
                  builder: (context, shown, _) {
                    final x = trackW * shown;
                    final thumb = _dragging ? 36.0 : 30.0;
                    return SizedBox(
                      height: 44,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.centerLeft,
                        children: [
                          Positioned(
                            left: 18,
                            right: 18,
                            child: Container(
                              height: 8,
                              decoration: BoxDecoration(
                                color: context.springSurface,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 18,
                            width: trackW * shown,
                            child: Container(
                              height: 8,
                              decoration: BoxDecoration(
                                gradient: context.springFlood,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          for (var i = 0; i < _stops.length; i++)
                            Positioned(
                              left: 18 + trackW * _stops[i] - 2,
                              child: AnimatedContainer(
                                duration:
                                    const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                width: 4,
                                height: _chapter == i && _nearStop ? 20 : 14,
                                decoration: BoxDecoration(
                                  color: _chapter == i
                                      ? context.springPrimary
                                      : context.springSubInk
                                          .withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          Positioned(
                            left: 18 + x - thumb / 2,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              width: thumb,
                              height: thumb,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: context.springFlood,
                                border: Border.all(
                                    color: Colors.white, width: 3),
                              ),
                              child: Center(
                                child: AnimatedScale(
                                  scale: _nearStop ? 1.25 : 1,
                                  duration:
                                      const Duration(milliseconds: 220),
                                  curve: Curves.easeOutBack,
                                  child: Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Intro', style: TextStyle(fontSize: 11, color: context.springSubInk)),
              Text('Hook', style: TextStyle(fontSize: 11, color: context.springSubInk)),
              Text('Demo', style: TextStyle(fontSize: 11, color: context.springSubInk)),
              Text('Outro', style: TextStyle(fontSize: 11, color: context.springSubInk)),
            ],
          ),
        ],
      ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A spending-limit slider that gets heavier near the limit.
class HeavyLimitCard extends StatefulWidget {
  const HeavyLimitCard({super.key});

  @override
  State<HeavyLimitCard> createState() => _HeavyLimitCardState();
}

class _HeavyLimitCardState extends State<HeavyLimitCard> {
  double _limit = 0.5; // \$10,000 .. \$50,000
  bool _set = false;

  int get _amount => 10000 + (_limit * 40000).round();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.springCard,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: SpringColors.primaryColor.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: SpringColors.shadeColorTwo.withValues(alpha: 0.10),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How heavy can today get?',
              style: TextStyle(color: context.springSubInk, fontSize: 12)),
          Text('\$${_amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}',
              style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedContainer(
                duration: Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                width: 54 + _limit * 34,
                height: 54 + _limit * 34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: context.springFlood,
                ),
                child: const Icon(Icons.directions_bus_rounded,
                    color: Colors.white, size: 34),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _limit < 0.4
                          ? 'Light and easy — no worries'
                          : (_limit < 0.75
                              ? 'Shop till it gets heavy.'
                              : 'Very heavy! Close to your limit'),
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                    Text('The closer to the limit, the harder it pushes back',
                        style: TextStyle(
                            color: context.springSubInk, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 18),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 9,
              activeTrackColor: SpringColors.accentYellow,
              inactiveTrackColor: context.springSurface,
              thumbColor: Colors.white,
              overlayColor: SpringColors.accentYellow.withValues(alpha: 0.2),
            ),
            child: Slider(
              value: _limit,
              semanticFormatterCallback: (v) =>
                  'Limit \$${10000 + (v * 40000).round()}',
              onChanged: (v) => setState(() {
                _limit = v;
                _set = false;
              }),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF3E7D7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _shelfItem('🧺', '60 days'),
                _shelfItem('🍚', '8 days'),
                _shelfItem('🫙', '35 days'),
                _shelfItem('🍾', '3 nearly gone'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _springA11y(
            label: 'Set my limit',
            selected: _set,
            value: '\$$_amount',
            onActivate: () {
              SpringHaptics.medium();
              setState(() => _set = true);
            },
            touchTarget: true,
            child: PressScale(
            onTap: () {
              SpringHaptics.medium();
              setState(() => _set = true);
            },
            child: AnimatedContainer(
              duration: _motionDuration(
                context,
                const Duration(milliseconds: 420),
              ),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: _set ? SpringColors.successGreen : SpringColors.accentYellow,
              ),
              child: Text(
                _set ? '✓ Limit set' : 'Slide to set my limit →',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  // Fixed dark ink: the yellow surface is the same
                  // in both themes, theme sub-ink is not.
                  color: _set ? Colors.white : const Color(0xFF3A2E1F),
                ),
              ),
            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shelfItem(String emoji, String label) {
    return Column(
      children: [
        SpringDecorative(
          child: Text(emoji, style: const TextStyle(fontSize: 27)),
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              // Cream shelf + white pill in both themes, so the
              // ink must stay dark in both themes too.
              color: Color(0xFF3A2E1F),
            ),
          ),
        ),
      ],
    );
  }
}


