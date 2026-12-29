part of 'inputs.dart';

// ---------------------------------------------------------------------------
// Quantity variants (dial / swipe / split / ticker)
// ---------------------------------------------------------------------------

/// Round +/- button shared by the premium quantity styles.
Widget _qtyRoundButton(BuildContext context, SpringPalette palette,
    IconData icon, VoidCallback? onTap) {
  return PressScale(
    onTap: onTap,
    child: Opacity(
      opacity: onTap == null ? 0.3 : 1,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: palette.flood,
          boxShadow: [
            BoxShadow(
                color: palette.deep.withValues(alpha: 0.30),
                blurRadius: 12,
                offset: const Offset(0, 5)),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    ),
  );
}

/// [QuantityStepperStyle.dial]: arc gauge around the value.
class _QuantityDial extends StatelessWidget {
  const _QuantityDial({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onMinus,
    required this.onPlus,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    final rawFraction =
        max == min ? 0.0 : ((value - min) / (max - min)).clamp(0.0, 1.0);
    // Square-root scale keeps the ring lively even with a large max (99):
    // early steps sweep visibly instead of barely moving.
    final fraction = math.sqrt(rawFraction);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _qtyRoundButton(context, palette, Icons.remove_rounded, onMinus),
        const SizedBox(width: 10),
        Container(
          width: 78,
          height: 78,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.springOpaqueCard,
            border: Border.all(
                color: palette.primary.withValues(alpha: 0.22)),
            boxShadow: [
              BoxShadow(
                color: palette.deep.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: fraction),
            duration: _motionDuration(
              context,
              const Duration(milliseconds: 460),
            ),
            curve: Curves.easeOutCubic,
            builder: (context, f, _) => SpringDecorative(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _DialArcPainter(
                    f,
                    palette.primary,
                    palette.accent,
                    context.springSurface,
                  ),
                  child: Center(
                    child: RollingNumber(
                      value: value,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: context.springInk,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        _qtyRoundButton(context, palette, Icons.add_rounded, onPlus),
      ],
    );
  }
}

/// Arc gauge painter for [QuantityStepperStyle.dial]: tick ring, glowing
/// gradient arc and a bright cap dot at the arc tip.
class _DialArcPainter extends CustomPainter {
  _DialArcPainter(this.fraction, this.primary, this.accent, this.track);

  final double fraction;
  final Color primary;
  final Color accent;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 7;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const start = math.pi * 0.75;
    const sweep = math.pi * 1.5;

    // Tick ring: 25 fine ticks around the gauge, lit up to the fraction.
    for (var i = 0; i <= 24; i++) {
      final angle = start + sweep * i / 24;
      final lit = i / 24 <= fraction;
      final inner = center +
          Offset(math.cos(angle), math.sin(angle)) * (radius - 9);
      final outer = center +
          Offset(math.cos(angle), math.sin(angle)) * (radius - 4);
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = lit
              ? Color.lerp(primary, accent, i / 24)!.withValues(alpha: 0.9)
              : track.withValues(alpha: 0.55)
          ..strokeWidth = i % 6 == 0 ? 2.2 : 1.4
          ..strokeCap = StrokeCap.round,
      );
    }

    // Track arc.
    canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = track.withValues(alpha: 0.65)
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke);

    if (fraction > 0) {
      final shader = SweepGradient(
        startAngle: start,
        endAngle: start + sweep,
        colors: [primary, accent],
      ).createShader(rect);
      // Soft glow under the arc.
      canvas.drawArc(
          rect,
          start,
          sweep * fraction,
          false,
          Paint()
            ..shader = shader
            ..strokeWidth = 11
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      // Crisp gradient arc.
      canvas.drawArc(
          rect,
          start,
          sweep * fraction,
          false,
          Paint()
            ..shader = shader
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke);
      // Bright cap dot at the tip.
      final tipAngle = start + sweep * fraction;
      final tip = center +
          Offset(math.cos(tipAngle), math.sin(tipAngle)) * radius;
      canvas.drawCircle(tip, 6.5, Paint()..color = accent);
      canvas.drawCircle(tip, 3, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_DialArcPainter old) =>
      old.fraction != fraction ||
      old.primary != primary ||
      old.accent != accent ||
      old.track != track;
}

/// [QuantityStepperStyle.swipe]: drag across the pill to step.
class _QuantitySwipe extends StatefulWidget {
  const _QuantitySwipe({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantitySwipe> createState() => _QuantitySwipeState();
}

class _QuantitySwipeState extends State<_QuantitySwipe> {
  double _accumulated = 0;
  double _lean = 0;

  void _onDrag(double dx) {
    _accumulated += dx;
    setState(() => _lean = (dx * 0.6).clamp(-7.0, 7.0));
    while (_accumulated >= 26) {
      _accumulated -= 26;
      if (widget.value < widget.max) {
        SpringHaptics.selection();
        widget.onChanged(widget.value + 1);
      }
    }
    while (_accumulated <= -26) {
      _accumulated += 26;
      if (widget.value > widget.min) {
        SpringHaptics.selection();
        widget.onChanged(widget.value - 1);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final fraction = widget.max == widget.min
        ? 0.0
        : ((widget.value - widget.min) / (widget.max - widget.min))
            .clamp(0.0, 1.0);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) => _onDrag(d.delta.dx),
      onHorizontalDragEnd: (_) => setState(() {
        _accumulated = 0;
        _lean = 0;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(_lean, 0, 0),
        width: 196,
        height: 56,
        decoration: _inputCard(context, palette, radius: 999),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 6,
              right: 6,
              bottom: 7,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 4,
                  backgroundColor: context.springSurface,
                  valueColor: AlwaysStoppedAnimation<Color>(palette.primary),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: Icon(Icons.chevron_left_rounded,
                      color: context.springSubInk.withValues(alpha: 0.6)),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RollingNumber(
                      value: widget.value,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white),
                    ),
                    Text('SWIPE',
                        style: TextStyle(
                            fontSize: 8,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w800,
                            color:
                                context.springSubInk.withValues(alpha: 0.6))),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Icon(Icons.chevron_right_rounded,
                      color: context.springSubInk.withValues(alpha: 0.6)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// [QuantityStepperStyle.split]: split halves, overlapping badge.
class _QuantitySplit extends StatelessWidget {
  const _QuantitySplit({
    required this.value,
    required this.color,
    required this.onMinus,
    required this.onPlus,
  });

  final int value;
  final Color? color;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    Widget half(IconData icon, VoidCallback? onTap, bool left) {
      return Expanded(
        child: PressScale(
          onTap: onTap,
          child: Opacity(
            opacity: onTap == null ? 0.35 : 1,
            child: SizedBox(
              height: 54,
              child: Icon(icon,
                  color: left ? context.springInk : palette.deep, size: 24),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: 156,
      height: 54,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // One continuous track behind the badge — no gap or seam, so
          // the centre circle sits flush and integrated in the track.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.springSurface,
                    palette.primary.withValues(alpha: 0.14),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          Row(
            children: [
              half(Icons.remove_rounded, onMinus, true),
              half(Icons.add_rounded, onPlus, false),
            ],
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: palette.flood,
            ),
            child: Center(
              child: RollingNumber(
                value: value,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [QuantityStepperStyle.ticker]: big value, stacked chevrons, unit.
class _QuantityTicker extends StatelessWidget {
  const _QuantityTicker({
    required this.value,
    required this.unit,
    required this.color,
    required this.onMinus,
    required this.onPlus,
  });

  final int value;
  final String? unit;
  final Color? color;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    Widget chevron(IconData icon, VoidCallback? onTap) {
      return PressScale(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.3 : 1,
          child: Container(
            width: 40,
            height: 27,
            decoration: BoxDecoration(
              color: palette.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: palette.deep, size: 20),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: _inputCard(context, palette),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RollingNumber(
            value: value,
            style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color: context.springInk),
          ),
          if (unit != null) ...[
            const SizedBox(width: 5),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(unit!,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: context.springSubInk)),
            ),
          ],
          const SizedBox(width: 14),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              chevron(Icons.keyboard_arrow_up_rounded, onPlus),
              const SizedBox(height: 5),
              chevron(Icons.keyboard_arrow_down_rounded, onMinus),
            ],
          ),
        ],
      ),
    );
  }
}



/// [QuantityStepperStyle.elasticMercury]: the pill stretches toward the
/// tapped end like mercury and pops a +1 / -1 droplet off its rim.
class _QuantityElasticMercury extends StatefulWidget {
  const _QuantityElasticMercury({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityElasticMercury> createState() =>
      _QuantityElasticMercuryState();
}

class _QuantityElasticMercuryState extends State<_QuantityElasticMercury> {
  int _dir = 1;
  int _pulse = 0;

  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next == widget.value) return;
    setState(() {
      _dir = delta;
      _pulse++;
    });
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return SizedBox(
      width: 200,
      height: 66,
      child: TweenAnimationBuilder<double>(
        key: ValueKey<int>(_pulse),
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 540),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          final stretch = _pulse == 0 ? 0.0 : math.sin(t * math.pi);
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Transform.translate(
                offset: Offset(_dir * 7 * stretch, 0),
                child: Container(
                  width: 166 + 18 * stretch,
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: context.springOpaqueCard,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: palette.primary.withValues(alpha: 0.28)),
                    boxShadow: [
                      BoxShadow(
                        color: palette.deep.withValues(alpha: 0.22),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _qtyRoundButton(
                          context,
                          palette,
                          Icons.remove_rounded,
                          widget.value > widget.min ? () => _bump(-1) : null),
                      RollingNumber(
                        value: widget.value,
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: context.springInk),
                      ),
                      _qtyRoundButton(
                          context,
                          palette,
                          Icons.add_rounded,
                          widget.value < widget.max ? () => _bump(1) : null),
                    ],
                  ),
                ),
              ),
              if (_pulse > 0)
                Positioned(
                  left: _dir > 0 ? 158 : 16,
                  top: 12 - 12 * t,
                  child: Opacity(
                    opacity: stretch.clamp(0.0, 1.0),
                    child: Container(
                      width: 27,
                      height: 27,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [palette.accent, palette.primary],
                        ),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.75),
                            width: 1.4),
                      ),
                      child: Center(
                        child: Text(
                          _dir > 0 ? '+1' : '-1',
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// [QuantityStepperStyle.coinStack]: every step drops a gold coin onto a
/// stack above the pill, so the quantity is visible as a pile.
class _QuantityCoinStack extends StatelessWidget {
  const _QuantityCoinStack({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  void _bump(int delta) {
    final next = (value + delta).clamp(min, max);
    if (next != value) onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    final coins = value.clamp(0, 8);
    final stackHeight = coins == 0 ? 0.0 : 18.0 + coins * 7;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: 182,
            height: stackHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < coins; i++)
                  Positioned(
                    left: 68 + (i.isEven ? -3 : 3),
                    bottom: i * 7.0,
                    child: i == coins - 1
                        ? TweenAnimationBuilder<double>(
                            key: ValueKey<int>(value),
                            tween: Tween<double>(begin: 0.55, end: 1),
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutBack,
                            builder: (context, s, child) =>
                                Transform.scale(scale: s, child: child),
                            child: _coin(palette),
                          )
                        : _coin(palette),
                  ),
              ],
            ),
          ),
        ),
        Container(
          width: 182,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: context.springOpaqueCard,
            borderRadius: BorderRadius.circular(999),
            border:
                Border.all(color: palette.primary.withValues(alpha: 0.24)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _qtyRoundButton(context, palette, Icons.remove_rounded,
                  value > min ? () => _bump(-1) : null),
              RollingNumber(
                value: value,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: context.springInk),
              ),
              _qtyRoundButton(context, palette, Icons.add_rounded,
                  value < max ? () => _bump(1) : null),
            ],
          ),
        ),
      ],
    );
  }

  Widget _coin(SpringPalette palette) {
    return Container(
      width: 46,
      height: 15,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(palette.accent, Colors.white, 0.35)!,
            palette.accent,
            const Color(0xFFB97A0E),
          ],
        ),
        border: Border.all(color: const Color(0xFF8A5A08), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 16,
          height: 5,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.65), width: 0.8),
          ),
        ),
      ),
    );
  }
}

/// [QuantityStepperStyle.stretchDrag]: drag the grip across the track to
/// scrub the value; the fill springs behind it and the grip tilts with
/// the drag, snapping back on release.
class _QuantityStretchDrag extends StatefulWidget {
  const _QuantityStretchDrag({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityStretchDrag> createState() => _QuantityStretchDragState();
}

class _QuantityStretchDragState extends State<_QuantityStretchDrag> {
  double _accumulated = 0;
  double _lean = 0;

  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }

  void _onDrag(double dx) {
    _accumulated += dx;
    var next = widget.value;
    while (_accumulated >= 22) {
      _accumulated -= 22;
      if (next < widget.max) next++;
    }
    while (_accumulated <= -22) {
      _accumulated += 22;
      if (next > widget.min) next--;
    }
    setState(() => _lean = (_lean + dx * 0.35).clamp(-14.0, 14.0));
    if (next != widget.value) {
      SpringHaptics.selection();
      widget.onChanged(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final raw = widget.max == widget.min
        ? 0.0
        : ((widget.value - widget.min) / (widget.max - widget.min))
            .clamp(0.0, 1.0);
    final fraction = math.sqrt(raw);
    const width = 228.0;
    final thumbLeft = 40 + (width - 128) * fraction;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) => _onDrag(d.delta.dx),
      onHorizontalDragEnd: (_) => setState(() {
        _accumulated = 0;
        _lean = 0;
      }),
      onHorizontalDragCancel: () => setState(() {
        _accumulated = 0;
        _lean = 0;
      }),
      child: SizedBox(
        width: width,
        height: 60,
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: context.springOpaqueCard,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color: palette.primary.withValues(alpha: 0.26)),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              left: 4,
              top: 4,
              bottom: 4,
              width: thumbLeft + 20,
              child: Container(
                decoration: BoxDecoration(
                  gradient: palette.flood,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Positioned(
              left: 4,
              top: 11,
              child: PressScale(
                onTap: widget.value > widget.min ? () => _bump(-1) : null,
                child: SizedBox(
                  width: 34,
                  height: 38,
                  child: Icon(Icons.remove_rounded,
                      color: Colors.white.withValues(
                          alpha: widget.value > widget.min ? 0.95 : 0.4),
                      size: 20),
                ),
              ),
            ),
            Positioned(
              right: 4,
              top: 11,
              child: PressScale(
                onTap: widget.value < widget.max ? () => _bump(1) : null,
                child: SizedBox(
                  width: 34,
                  height: 38,
                  child: Icon(Icons.add_rounded,
                      color: context.springInk.withValues(
                          alpha: widget.value < widget.max ? 0.85 : 0.3),
                      size: 20),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              left: thumbLeft,
              top: 6,
              child: Transform.rotate(
                angle: _lean * 0.012,
                child: Transform.scale(
                  scaleX: 1 + _lean.abs() / 130,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                          color: palette.primary.withValues(alpha: 0.35),
                          width: 1.6),
                      boxShadow: [
                        BoxShadow(
                          color: palette.deep.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: RollingNumber(
                        value: widget.value,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: palette.deep),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [QuantityStepperStyle.blurRoll]: the value rolls in soft and blurred,
/// then sharpens as it lands, in the direction of the change.
class _QuantityBlurRoll extends StatefulWidget {
  const _QuantityBlurRoll({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityBlurRoll> createState() => _QuantityBlurRollState();
}

class _QuantityBlurRollState extends State<_QuantityBlurRoll> {
  int _dir = 1;

  @override
  void didUpdateWidget(_QuantityBlurRoll oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value > oldWidget.value) _dir = 1;
    if (widget.value < oldWidget.value) _dir = -1;
  }

  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    Widget ghost(IconData icon, VoidCallback? onTap) {
      return PressScale(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.3 : 1,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.primary.withValues(alpha: 0.14),
            ),
            child: Icon(icon, color: context.springInk, size: 20),
          ),
        ),
      );
    }

    return Container(
      width: 188,
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.primary.withValues(alpha: 0.26)),
        boxShadow: [
          BoxShadow(
            color: palette.deep.withValues(alpha: 0.20),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ghost(Icons.remove_rounded,
              widget.value > widget.min ? () => _bump(-1) : null),
          SizedBox(
            width: 68,
            height: 44,
            child: SizedBox(
              child: AnimatedSwitcher(
                duration: _motionDuration(
                  context,
                  const Duration(milliseconds: 440),
                ),
                transitionBuilder: (child, animation) {
                  return AnimatedBuilder(
                    animation: animation,
                    builder: (context, inner) {
                      final a = animation.value.clamp(0.0, 1.0);
                      return Transform.translate(
                        offset: Offset(0, (1 - a) * 10 * _dir),
                        child: Opacity(
                          opacity: 0.25 + 0.75 * a,
                          child: ImageFiltered(
                            // Lite quality keeps the roll, softens
                            // the per-frame blur.
                            imageFilter: ui.ImageFilter.blur(
                              sigmaX: (1 - a) * (_isLite(context) ? 2 : 6),
                              sigmaY: (1 - a) * (_isLite(context) ? 2 : 6),
                            ),
                            child: inner,
                          ),
                        ),
                      );
                    },
                    child: child,
                  );
                },
                child: Center(
                  key: ValueKey<int>(widget.value),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${widget.value}',
                      style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          color: context.springInk),
                    ),
                  ),
                ),
              ),
            ),
          ),
          ghost(Icons.add_rounded,
              widget.value < widget.max ? () => _bump(1) : null),
        ],
      ),
    );
  }
}

/// [QuantityStepperStyle.liquidFillStepper]: a liquid wave rises inside
/// the pill as the quantity grows, with bubbles in the fill.
class _QuantityLiquidFill extends StatelessWidget {
  const _QuantityLiquidFill({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  void _bump(int delta) {
    final next = (value + delta).clamp(min, max);
    if (next != value) onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    final raw = max == min
        ? 0.0
        : ((value - min) / (max - min)).clamp(0.0, 1.0);
    final fraction = math.sqrt(raw);
    return Container(
      width: 206,
      height: 60,
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.primary.withValues(alpha: 0.30)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Stack(
          children: [
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: fraction),
                duration: _motionDuration(
                  context,
                  const Duration(milliseconds: 560),
                ),
                curve: Curves.easeOutCubic,
                builder: (context, f, _) => SpringDecorative(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _LiquidFillPainter(
                        f,
                        palette.primary,
                        palette.deep,
                        palette.accent,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 11),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _qtyRoundButton(context, palette, Icons.remove_rounded,
                      value > min ? () => _bump(-1) : null),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 300),
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: fraction > 0.55
                          ? Colors.white
                          : context.springInk,
                    ),
                    child: RollingNumber(
                      value: value,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: fraction > 0.55
                            ? Colors.white
                            : context.springInk,
                      ),
                    ),
                  ),
                  _qtyRoundButton(context, palette, Icons.add_rounded,
                      value < max ? () => _bump(1) : null),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wave fill painter for [QuantityStepperStyle.liquidFillStepper].
class _LiquidFillPainter extends CustomPainter {
  _LiquidFillPainter(this.fraction, this.primary, this.deep, this.accent);

  final double fraction;
  final Color primary;
  final Color deep;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (fraction <= 0) return;
    final level = size.height * (1 - 0.06 - fraction * 0.88);
    final amp = 3.2 * math.sin(fraction.clamp(0.0, 1.0) * math.pi);
    double waveY(double x) =>
        level +
        math.sin(x / size.width * math.pi * 3 + fraction * 9) * amp;
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 4) {
      path.lineTo(x, waveY(x).clamp(0.0, size.height));
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [primary.withValues(alpha: 0.88), deep],
    ).createShader(Offset.zero & size);
    canvas.drawPath(path, Paint()..shader = shader);
    // Bright wave crest.
    final crest = Path();
    for (double x = 0; x <= size.width; x += 4) {
      final y = waveY(x).clamp(0.0, size.height);
      if (x == 0) {
        crest.moveTo(x, y);
      } else {
        crest.lineTo(x, y);
      }
    }
    canvas.drawPath(
      crest,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // Bubbles rising in the fill.
    for (var i = 0; i < 7; i++) {
      final bx = size.width * (0.14 + i * 0.12);
      final by = level + 10 + (i % 3) * 11;
      if (by < size.height - 4) {
        canvas.drawCircle(
          Offset(bx, by),
          2.2 + (i % 3),
          Paint()..color = Colors.white.withValues(alpha: 0.28),
        );
      }
    }
    // Accent glint on the crest.
    canvas.drawCircle(
      Offset(size.width * 0.72, waveY(size.width * 0.72)),
      2.6,
      Paint()..color = accent.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(_LiquidFillPainter old) =>
      old.fraction != fraction ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent;
}

/// [QuantityStepperStyle.orbitStepper]: minus and plus buttons orbit the
/// value disc on a dashed elliptical ring, stepping around it per tap.
class _QuantityOrbit extends StatelessWidget {
  const _QuantityOrbit({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  void _bump(int delta) {
    final next = (value + delta).clamp(min, max);
    if (next != value) onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    const width = 196.0;
    const height = 84.0;
    const cx = width / 2;
    const cy = height / 2;
    return SizedBox(
      width: width,
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: value * 0.7),
        duration: const Duration(milliseconds: 560),
        curve: Curves.easeOutCubic,
        builder: (context, angle, _) {
          Offset orbit(double a) =>
              Offset(cx + math.cos(a) * 72, cy + math.sin(a) * 30);
          // Buttons stay fixed at the ring ends so they never cover
          // the value; only the satellite dot travels the orbit.
          final plusAt = orbit(0);
          final minusAt = orbit(math.pi);
          final dotAt = orbit(-math.pi / 2 + angle);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: SpringDecorative(
                  child: CustomPaint(
                    painter: _OrbitRingPainter(
                      palette.primary.withValues(alpha: 0.45),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: dotAt.dx - 3,
                top: dotAt.dy - 3,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: palette.accent),
                ),
              ),
              Center(
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: palette.flood,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 1.6),
                    boxShadow: [
                      BoxShadow(
                        color: palette.deep.withValues(alpha: 0.28),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Center(
                    child: RollingNumber(
                      value: value,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: minusAt.dx - 19,
                top: minusAt.dy - 19,
                child: _qtyRoundButton(context, palette,
                    Icons.remove_rounded, value > min ? () => _bump(-1) : null),
              ),
              Positioned(
                left: plusAt.dx - 19,
                top: plusAt.dy - 19,
                child: _qtyRoundButton(context, palette, Icons.add_rounded,
                    value < max ? () => _bump(1) : null),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Dashed elliptical ring painter for [QuantityStepperStyle.orbitStepper].
class _OrbitRingPainter extends CustomPainter {
  _OrbitRingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: 144,
      height: 60,
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const dashes = 36;
    for (var i = 0; i < dashes; i += 2) {
      canvas.drawArc(
          rect, i / dashes * math.pi * 2, math.pi * 2 / dashes * 0.55,
          false, paint);
    }
  }

  @override
  bool shouldRepaint(_OrbitRingPainter old) => old.color != color;
}


/// [QuantityStepperStyle.holdRepeat]: tap to step once, press and hold
/// to keep stepping — the repeat rate accelerates the longer you hold,
/// and the speed bar under the value fills as it gets faster.
class _QuantityHoldRepeat extends StatefulWidget {
  const _QuantityHoldRepeat({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityHoldRepeat> createState() => _QuantityHoldRepeatState();
}

class _QuantityHoldRepeatState extends State<_QuantityHoldRepeat> {
  Timer? _delay;
  Timer? _repeat;
  int _local = 0;
  int _held = 0; // -1 minus held, 0 none, 1 plus held
  int _ticks = 0;

  @override
  void initState() {
    super.initState();
    _local = widget.value;
  }

  @override
  void didUpdateWidget(_QuantityHoldRepeat old) {
    super.didUpdateWidget(old);
    if (_held == 0) _local = widget.value;
  }

  @override
  void dispose() {
    _delay?.cancel();
    _repeat?.cancel();
    super.dispose();
  }

  bool _step(int delta) {
    final next = (_local + delta).clamp(widget.min, widget.max);
    if (next == _local) return false;
    setState(() => _local = next);
    SpringHaptics.selection();
    widget.onChanged(next);
    return true;
  }

  void _start(int delta) {
    if (!_step(delta)) return;
    setState(() {
      _held = delta;
      _ticks = 0;
    });
    _delay?.cancel();
    _delay = Timer(const Duration(milliseconds: 380), () {
      if (!mounted || _held == 0) return;
      _schedule(delta);
    });
  }

  void _schedule(int delta) {
    // Interval shrinks from 150ms toward 45ms as the hold continues.
    final interval = math.max(45, 150 - _ticks * 9);
    _repeat?.cancel();
    _repeat = Timer(Duration(milliseconds: interval), () {
      if (!mounted || _held == 0) return;
      if (!_step(delta)) {
        _stop();
        return;
      }
      setState(() => _ticks++);
      _schedule(delta);
    });
  }

  void _stop() {
    _delay?.cancel();
    _repeat?.cancel();
    if (mounted && _held != 0) {
      setState(() {
        _held = 0;
        _ticks = 0;
        _local = widget.value;
      });
    }
  }

  Widget _holdButton(
      SpringPalette palette, IconData icon, int delta, bool enabled) {
    final active = _held == delta;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _start(delta) : null,
      onTapUp: enabled ? (_) => _stop() : null,
      onTapCancel: enabled ? _stop : null,
      child: AnimatedScale(
        scale: active ? 0.90 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: Opacity(
          opacity: enabled ? 1 : 0.3,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: palette.flood,
              boxShadow: [
                BoxShadow(
                  color: palette.deep.withValues(alpha: active ? 0.45 : 0.28),
                  blurRadius: active ? 18 : 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final shown = _held == 0 ? widget.value : _local;
    final speed = (_ticks / 12).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(999),
        border:
            Border.all(color: palette.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _holdButton(palette, Icons.remove_rounded, -1, shown > widget.min),
          SizedBox(
            width: 64,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RollingNumber(
                  value: shown,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: context.springInk,
                  ),
                ),
                const SizedBox(height: 4),
                // Speed bar: empty at rest, fills as the hold accelerates.
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.primary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    curve: Curves.easeOutCubic,
                    width: 40 * speed,
                    height: 4,
                    decoration: BoxDecoration(
                      gradient: palette.flood,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _holdButton(palette, Icons.add_rounded, 1, shown < widget.max),
        ],
      ),
    );
  }
}

/// [QuantityStepperStyle.morphAdd]: the gradient Add button itself
/// stretches and morphs into the stepper pill — minus and plus grow
/// out of its ends — and melts back into Add when the value returns
/// to the minimum.
class _QuantityMorphAdd extends StatelessWidget {
  const _QuantityMorphAdd({
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final String label;
  final Color? color;
  final ValueChanged<int> onChanged;

  void _bump(int delta) {
    final next = (value + delta).clamp(min, max);
    if (next != value) onChanged(next);
  }

  Widget _endButton(IconData icon, bool open, VoidCallback? onTap) {
    // The slot itself collapses to zero width when closed, so the
    // Add label keeps the full pill width and never overflows.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      width: open ? 38 : 0,
      height: 38,
      child: ClipRect(
        child: OverflowBox(
          minWidth: 38,
          maxWidth: 38,
          child: AnimatedScale(
      scale: open ? 1 : 0.4,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutBack,
      child: AnimatedOpacity(
        opacity: open ? (onTap == null ? 0.35 : 1) : 0,
        duration: const Duration(milliseconds: 220),
        child: PressScale(
          onTap: open ? onTap : null,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.22),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.45), width: 1.2),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    final open = value > min;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      width: open ? 198 : 118,
      height: 54,
      decoration: BoxDecoration(
        gradient: palette.flood,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: palette.deep.withValues(alpha: 0.32),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Row(
          children: [
            const SizedBox(width: 8),
            _endButton(Icons.remove_rounded, open,
                value > min ? () => _bump(-1) : null),
            Expanded(
              child: PressScale(
                onTap: open
                    ? null
                    : () {
                        SpringHaptics.selection();
                        _bump(1);
                      },
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: open
                        ? RollingNumber(
                            key: const ValueKey<String>('value'),
                            value: value,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            key: const ValueKey<String>('add'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.add_rounded,
                                  color: Colors.white, size: 19),
                              const SizedBox(width: 5),
                              Text(
                                label,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            _endButton(
                Icons.add_rounded, open, value < max ? () => _bump(1) : null),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

/// [QuantityStepperStyle.waveNumber]: every change sends the digits
/// hopping in a staggered wave — up when the value grows, down when
/// it shrinks — over a small wave line that ripples with them.
class _QuantityWaveNumber extends StatefulWidget {
  const _QuantityWaveNumber({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityWaveNumber> createState() => _QuantityWaveNumberState();
}

class _QuantityWaveNumberState extends State<_QuantityWaveNumber>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  )..value = 1;
  int _direction = 1;

  @override
  void didUpdateWidget(_QuantityWaveNumber old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value) {
      _direction = widget.value > old.value ? 1 : -1;
      _wave.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final digits = '${widget.value}'.split('');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(999),
        border:
            Border.all(color: palette.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _qtyRoundButton(context, palette, Icons.remove_rounded,
              widget.value > widget.min ? () => _bump(-1) : null),
          SizedBox(
            width: 72,
            height: 46,
            child: AnimatedBuilder(
              animation: _wave,
              builder: (context, _) {
                final t = _wave.value;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      bottom: 2,
                      child: SpringDecorative(
                        child: CustomPaint(
                          size: const Size(52, 8),
                          painter: _WaveLinePainter(
                            t,
                            _direction,
                            palette.primary,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < digits.length; i++)
                            Transform.translate(
                              offset: Offset(
                                0,
                                -_direction *
                                    9 *
                                    math.sin(
                                        ((t - i * 0.12).clamp(0.0, 1.0)) *
                                            math.pi),
                              ),
                              child: Text(
                                digits[i],
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: context.springInk,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          _qtyRoundButton(context, palette, Icons.add_rounded,
              widget.value < widget.max ? () => _bump(1) : null),
        ],
      ),
    );
  }
}

/// Rippling wave line under [QuantityStepperStyle.waveNumber] digits.
class _WaveLinePainter extends CustomPainter {
  _WaveLinePainter(this.t, this.direction, this.color);

  final double t;
  final int direction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final amp = 2.6 * math.sin(t * math.pi);
    final path = Path();
    for (var i = 0; i <= 40; i++) {
      final x = size.width * i / 40;
      final y = size.height / 2 +
          direction * amp * math.sin(i / 40 * math.pi * 2 - t * math.pi * 2);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.35 + 0.55 * math.sin(t * math.pi))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_WaveLinePainter old) =>
      old.t != t || old.direction != direction || old.color != color;
}

/// [QuantityStepperStyle.glassLens]: the value sits magnified inside
/// a clear glass lens — bright rim, tick marks beneath — and the
/// lens leans toward the tapped side and pops each time the value
/// changes.
class _QuantityGlassLens extends StatefulWidget {
  const _QuantityGlassLens({
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final Color? color;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityGlassLens> createState() => _QuantityGlassLensState();
}

class _QuantityGlassLensState extends State<_QuantityGlassLens>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  )..value = 1;
  int _direction = 1;

  @override
  void didUpdateWidget(_QuantityGlassLens old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value) {
      _direction = widget.value > old.value ? 1 : -1;
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final dark = context.springIsDark;
    return Container(
      width: 216,
      height: 68,
      decoration: BoxDecoration(
        color: context.springOpaqueCard,
        borderRadius: BorderRadius.circular(999),
        border:
            Border.all(color: palette.primary.withValues(alpha: 0.22)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Tick marks the lens glides over.
          Positioned(
            bottom: 7,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 9; i++) ...[
                  Container(
                    width: 2,
                    height: i == 4 ? 8 : 5,
                    decoration: BoxDecoration(
                      color: palette.primary
                          .withValues(alpha: i == 4 ? 0.75 : 0.30),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  if (i < 8) const SizedBox(width: 7),
                ],
              ],
            ),
          ),
          Positioned(
            left: 8,
            child: _qtyRoundButton(context, palette, Icons.remove_rounded,
                widget.value > widget.min ? () => _bump(-1) : null),
          ),
          Positioned(
            right: 8,
            child: _qtyRoundButton(context, palette, Icons.add_rounded,
                widget.value < widget.max ? () => _bump(1) : null),
          ),
          AnimatedBuilder(
            animation: _pop,
            builder: (context, child) {
              final t = Curves.easeOutCubic.transform(_pop.value);
              final lean = _direction * 7 * math.sin(t * math.pi);
              final scale = 1 + 0.10 * math.sin(t * math.pi);
              return Transform.translate(
                offset: Offset(lean, 0),
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: dark ? 0.20 : 0.75),
                    palette.primary.withValues(alpha: dark ? 0.28 : 0.16),
                    palette.deep.withValues(alpha: dark ? 0.18 : 0.08),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? 0.45 : 0.9),
                  width: 1.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.deep.withValues(alpha: 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: RollingNumber(
                value: widget.value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: context.springInk,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


/// [QuantityStepperStyle.scrollPicker]: swipe vertically through a
/// drum of numbers; neighbours shrink and fade like a real wheel.
class _QuantityScrollPicker extends StatefulWidget {
  const _QuantityScrollPicker({required this.value, required this.min,
    required this.max, required this.color, required this.onChanged});
  final int value; final int min; final int max;
  final Color? color; final ValueChanged<int> onChanged;
  @override State<_QuantityScrollPicker> createState() =>
      _QuantityScrollPickerState();
}

class _QuantityScrollPickerState extends State<_QuantityScrollPicker> {
  double _drag = 0;
  void _set(int v) {
    final next = v.clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }
  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (d) {
        _drag += d.delta.dy;
        while (_drag <= -26) { _drag += 26; _set(widget.value + 1); }
        while (_drag >= 26) { _drag -= 26; _set(widget.value - 1); }
      },
      onVerticalDragEnd: (_) => setState(() => _drag = 0),
      child: Container(
        width: 150, height: 132,
        decoration: BoxDecoration(
          color: context.springOpaqueCard,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: palette.primary.withValues(alpha: 0.25)),
        ),
        child: Stack(alignment: Alignment.center, children: [
          Container(height: 44, margin: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(gradient: palette.flood,
              borderRadius: BorderRadius.circular(16))),
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final off in const [-2, -1, 0, 1, 2])
              SizedBox(height: 26, child: Center(child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                style: TextStyle(
                  fontSize: off == 0 ? 24 : 16 - off.abs() * 2.0,
                  fontWeight: FontWeight.w900,
                  color: off == 0 ? Colors.white
                      : context.springSubInk.withValues(alpha: 0.75 - off.abs() * 0.25)),
                child: Text('${(widget.value + off).clamp(widget.min, widget.max)}'),
              ))),
          ]),
          const Positioned(top: 4, child: Icon(Icons.keyboard_arrow_up_rounded, size: 18)),
          const Positioned(bottom: 4, child: Icon(Icons.keyboard_arrow_down_rounded, size: 18)),
        ]),
      ),
    );
  }
}

/// [QuantityStepperStyle.quickPresets]: pack-size chips with a
/// sliding gradient pill, plus fine +/- stepping.
class _QuantityQuickPresets extends StatelessWidget {
  const _QuantityQuickPresets({required this.value, required this.min,
    required this.max, required this.color, required this.onChanged});
  final int value; final int min; final int max;
  final Color? color; final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    const presets = [1, 3, 6, 12];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (final n in presets) ...[
          PressScale(onTap: () => onChanged(n.clamp(min, max)),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              width: 52, height: 44, alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: value == n ? palette.flood : null,
                color: value == n ? null : context.springOpaqueCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.primary.withValues(alpha: 0.30)),
              ),
              child: Text('$n', style: TextStyle(fontSize: 17,
                fontWeight: FontWeight.w900,
                color: value == n ? Colors.white : context.springInk)),
            )),
          if (n != presets.last) const SizedBox(width: 8),
        ],
      ]),
      const SizedBox(height: 10),
      Row(mainAxisSize: MainAxisSize.min, children: [
        _qtyRoundButton(context, palette, Icons.remove_rounded,
            value > min ? () => onChanged(value - 1) : null),
        SizedBox(width: 64, child: Center(child: RollingNumber(value: value,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
            color: context.springInk)))),
        _qtyRoundButton(context, palette, Icons.add_rounded,
            value < max ? () => onChanged(value + 1) : null),
      ]),
    ]);
  }
}

/// [QuantityStepperStyle.stockSelector]: tap a dot to take that many
/// from stock; filled dots are yours, the rest stays on the shelf.
class _QuantityStock extends StatelessWidget {
  const _QuantityStock({required this.value, required this.min,
    required this.max, required this.color, required this.onChanged});
  final int value; final int min; final int max;
  final Color? color; final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, color);
    const stock = 24;
    final taken = value.clamp(0, stock);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(width: 264, child: Wrap(spacing: 7, runSpacing: 7,
        alignment: WrapAlignment.center, children: [
          for (var i = 1; i <= stock; i++)
            PressScale(onTap: () => onChanged(i == taken ? i - 1 : i),
              child: AnimatedContainer(
                duration: Duration(milliseconds: 200 + i * 12),
                curve: Curves.easeOutBack,
                width: 15, height: 15,
                decoration: BoxDecoration(shape: BoxShape.circle,
                  gradient: i <= taken ? palette.flood : null,
                  color: i <= taken ? null
                      : palette.primary.withValues(alpha: 0.16),
                  border: Border.all(
                    color: palette.primary.withValues(alpha: 0.35))),
              )),
        ])),
      const SizedBox(height: 10),
      Text('$taken taken · ${stock - taken} left in stock',
        style: TextStyle(fontWeight: FontWeight.w800,
          color: context.springSubInk)),
    ]);
  }
}

/// [QuantityStepperStyle.caseUnit]: pieces/cases segmented switch;
/// stepping moves by one piece or a whole case of twelve.
class _QuantityCaseUnit extends StatefulWidget {
  const _QuantityCaseUnit({required this.value, required this.min,
    required this.max, required this.color, required this.onChanged});
  final int value; final int min; final int max;
  final Color? color; final ValueChanged<int> onChanged;
  @override State<_QuantityCaseUnit> createState() => _QuantityCaseUnitState();
}

class _QuantityCaseUnitState extends State<_QuantityCaseUnit> {
  bool _cases = false;
  void _bump(int delta) {
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    if (next != widget.value) widget.onChanged(next);
  }
  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    final step = _cases ? 12 : 1;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 200, height: 42, padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: context.springOpaqueCard,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.primary.withValues(alpha: 0.25))),
        child: Stack(children: [
          AnimatedAlign(duration: const Duration(milliseconds: 340),
            curve: Curves.easeOutCubic,
            alignment: _cases ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(width: 94, height: 34,
              decoration: BoxDecoration(gradient: palette.flood,
                borderRadius: BorderRadius.circular(999)))),
          Row(children: [
            for (final c in const [false, true])
              Expanded(child: PressScale(
                onTap: () => setState(() => _cases = c),
                child: Center(child: Text(c ? 'Cases' : 'Pieces',
                  style: TextStyle(fontWeight: FontWeight.w900,
                    color: _cases == c ? Colors.white : context.springInk))),
              )),
          ]),
        ])),
      const SizedBox(height: 12),
      Row(mainAxisSize: MainAxisSize.min, children: [
        _qtyRoundButton(context, palette, Icons.remove_rounded,
            widget.value > widget.min ? () => _bump(-step) : null),
        SizedBox(width: 110, child: Column(children: [
          RollingNumber(value: widget.value,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900,
              color: context.springInk)),
          Text('${widget.value} pieces · 12 per case',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
              color: context.springSubInk)),
        ])),
        _qtyRoundButton(context, palette, Icons.add_rounded,
            widget.value < widget.max ? () => _bump(step) : null),
      ]),
    ]);
  }
}


/// Wavy ring painter for [SpringRadioStyle.waveRingRadio].
class _WaveRingPainter extends CustomPainter {
  _WaveRingPainter(this.t,this.color);
  final double t; final Color color;
  @override void paint(Canvas canvas, Size size){
    final c=Offset(size.width/2,size.height/2);
    for(var ring=0;ring<2;ring++){
      final path=Path(); final base=11.0+ring*7;
      for(var i=0;i<=72;i++){final a=i/72*math.pi*2; final r=base+math.sin(a*6+t*math.pi*4)*(1+2*t)*(ring==0?1:.6);
          final pt=c+Offset(math.cos(a)*r,math.sin(a)*r); i==0?path.moveTo(pt.dx,pt.dy):path.lineTo(pt.dx,pt.dy);
          }
      path.close();
      canvas.drawPath(path,Paint()..color=color.withValues(alpha:(ring == 0 ? .35 : .85)*t+.28)..style=PaintingStyle.stroke..strokeWidth=2);
    }
  }
  @override bool shouldRepaint(_WaveRingPainter old)=>old.t!=t||old.color!=color;
}

