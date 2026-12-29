import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../buttons/buttons.dart';
import '../core/glass.dart';
import '../core/spring_accessibility.dart';
import '../core/spring_haptics.dart';
import '../core/spring_motion.dart';
import '../effects/effects.dart';
import '../theme/spring_colors.dart';
import '../theme/spring_palettes.dart';

// ---------------------------------------------------------------------------
// Accessibility + quality helpers (private; public APIs unchanged).
//
// [_springA11y] gives a tappable surface a button role, label, selected /
// toggled / disabled state and keyboard activation: [SpringFocusable]
// supplies the labelled button node, focus ring and Enter/Space handling,
// and the outer [Semantics] merges selected / toggled / value into that
// node. [touchTarget] enforces the 48px minimum through
// [SpringTouchTarget] without resizing the painted control.
// [_SpringAdjustable] is the slider-style variant for scrubbers, ratings
// and steppers: arrow keys adjust, and the semantics carry value /
// increased / decreased values.
// ---------------------------------------------------------------------------
bool _isLite(BuildContext context) =>
    context.springQuality == SpringMotionQuality.lite;

Widget _springA11y({
  required String label,
  required Widget child,
  VoidCallback? onActivate,
  bool? selected,
  bool? toggled,
  bool enabled = true,
  String? value,
  bool touchTarget = false,
}) {
  return Semantics(
    selected: selected,
    toggled: toggled,
    value: value,
    child: SpringFocusable(
      label: label,
      enabled: enabled,
      onActivate: enabled ? onActivate : null,
      child: touchTarget ? SpringTouchTarget(child: child) : child,
    ),
  );
}

class _SpringAdjustable extends StatelessWidget {
  const _SpringAdjustable({
    required this.label,
    required this.value,
    required this.increasedValue,
    required this.decreasedValue,
    required this.onIncrease,
    required this.onDecrease,
    required this.child,
    this.enabled = true,
  });

  final String label;
  final String value;
  final String increasedValue;
  final String decreasedValue;
  final VoidCallback? onIncrease;
  final VoidCallback? onDecrease;
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final active =
        enabled && (onIncrease != null || onDecrease != null);
    return Semantics(
      slider: true,
      value: value,
      increasedValue: increasedValue,
      decreasedValue: decreasedValue,
      child: SpringFocusable(
        label: label,
        enabled: active,
        onActivate: active ? onIncrease : null,
        onIncrease: active ? onIncrease : null,
        onDecrease: active ? onDecrease : null,
        child: child,
      ),
    );
  }
}

/// Deep pill surface for toasts / call / offline / bell / tooltip.
///
/// Always a dark palette shade (never [BuildContext.springSubInk], which
/// turns near-white in dark theme and would hide the white text on it),
/// so white copy stays readable in both themes and follows the palette.
Color _feedbackPill(BuildContext context) =>
    context.springPalette.shades[1];

/// Two-stop diagonal gradient; decorations in this file always carry a
/// gradient (flat states use two equal stops) so animated decorations
/// lerp gradient-to-gradient, never gradient-to-colour.
LinearGradient _feedbackGradient(Color start, Color end) => LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [start, end],
    );

// ===========================================================================
// ===========================================================================
/// An expanding live-status pill with ETA countdown and trip detail.
class LiveIsland extends StatefulWidget {
  const LiveIsland({super.key, this.etaMinutes = 6, this.onTap});

  final int etaMinutes;
  final VoidCallback? onTap;

  @override
  State<LiveIsland> createState() => _LiveIslandState();
}

class _LiveIslandState extends State<LiveIsland>
    with SingleTickerProviderStateMixin {
  bool _open = false;
  late int _secondsLeft = widget.etaMinutes * 60;
  Timer? _timer;
  late final AnimationController _routeDot = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsLeft <= 0) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  @override
  void didUpdateWidget(LiveIsland oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.etaMinutes != widget.etaMinutes) {
      _secondsLeft = widget.etaMinutes * 60;
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _routeDot.dispose();
    super.dispose();
  }

  String get _etaText {
    final m = _secondsLeft ~/ 60;
    final s = _secondsLeft % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return _springA11y(
      label: 'Your ride is arriving in $_etaText minutes, '
          'Route 4, ${_open ? 'expanded' : 'collapsed'}',
      toggled: _open,
      onActivate: () {
        setState(() => _open = !_open);
        widget.onTap?.call();
      },
      child: PressScale(
      onTap: () {
        setState(() => _open = !_open);
        widget.onTap?.call();
      },
      child: AnimatedContainer(
        duration: context.springMotion.durationFor(const Duration(milliseconds: 520)),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(34),
          gradient: context.springFlood,
          boxShadow: [
            BoxShadow(
              color: context.springDeep.withValues(alpha: 0.35),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
                  ),
                  child: const Icon(Icons.directions_bus_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your ride is arriving',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                      Text('Route 4 · SPR-2026 · tap to expand',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Per-digit roll: only the digit that changed
                    // slides; the rest of the ETA stays still.
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < _etaText.length; i++)
                          _etaDigit(_etaText[i], i),
                      ],
                    ),
                    Text('MIN · LIVE',
                        style: TextStyle(
                            color: context.springAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2)),
                  ],
                ),
              ],
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 420),
              sizeCurve: Curves.easeOutBack,
              crossFadeState:
                  _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity, height: 0),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  children: [
                    AnimatedBuilder(
                      animation: _routeDot,
                      builder: (context, _) {
                        return LayoutBuilder(
                          builder: (context, c) {
                            final x = 14 + (c.maxWidth - 28) * _routeDot.value;
                            return SizedBox(
                              height: 26,
                              child: Stack(
                                children: [
                                  Positioned(
                                    left: 14,
                                    right: 14,
                                    top: 12,
                                    child: Container(
                                      height: 3,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 14,
                                    top: 12,
                                    child: Container(
                                      width: (c.maxWidth - 28) *
                                          _routeDot.value,
                                      height: 3,
                                      decoration: BoxDecoration(
                                        color: context.springAccent,
                                        borderRadius:
                                            BorderRadius.circular(99),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 6,
                                    top: 5,
                                    child: _islandDot(
                                        context, Icons.home_rounded),
                                  ),
                                  Positioned(
                                    right: 6,
                                    top: 5,
                                    child: _islandDot(
                                        context, Icons.school_rounded),
                                  ),
                                  Positioned(
                                    left: x - 9,
                                    top: 4,
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: context.springAccent,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(Icons.directions_bus_rounded,
                                          size: 11, color: context.springSubInk),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Home', style: TextStyle(color: Colors.white70, fontSize: 11)),
                        Text('2 stops away',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                        Text('School', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _islandChip('Alex', 'Driver · 4.9 ★'),
                        const SizedBox(width: 10),
                        _islandChip('Seat 3', 'Emma · protected seat'),
                        const SizedBox(width: 10),
                        _islandChip(_etaText, 'ETA countdown'),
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

  Widget _etaDigit(String char, int index) {
    return SizedBox(
      width: char == ':' ? 7 : 13,
      child: AnimatedSwitcher(
        duration: context.springMotion.durationFor(const Duration(milliseconds: 320)),
        layoutBuilder: (current, previous) =>
            current ?? const SizedBox.shrink(),
        transitionBuilder: (child, animation) => ClipRect(
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.7),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              ),
            ),
            child: FadeTransition(opacity: animation, child: child),
          ),
        ),
        child: Text(
          char,
          key: ValueKey<String>('$index-$char'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }

  Widget _islandDot(BuildContext context, IconData icon) {
    return Container(
      width: 16,
      height: 16,
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: Icon(icon, size: 10, color: context.springDeep),
    );
  }

  Widget _islandChip(String title, String sub) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
            Text(sub,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// An emoji reaction dock with magnification and a floating burst.
class ReactionDock extends StatefulWidget {
  const ReactionDock({super.key, this.onChanged});

  final ValueChanged<String>? onChanged;

  @override
  State<ReactionDock> createState() => _ReactionDockState();
}

class _ReactionDockState extends State<ReactionDock>
    with SingleTickerProviderStateMixin {
  static const _emojis = ['😍', '🔥', '👏', '😂', '🎉', '❤️'];
  static const _names = ['Love', 'Fire', 'Clap', 'Laugh', 'Party', 'Heart'];
  int _selected = 0;
  double? _hoverX;

  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );
  String _burstEmoji = _emojis[0];
  int _burstSeed = 0;

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  void _spawnBurst() {
    setState(() {
      _burstEmoji = _emojis[_selected];
      _burstSeed++;
    });
    _burst.forward(from: 0);
  }

  void _pickIndex(int i) {
    final next = i.clamp(0, _emojis.length - 1);
    if (next != _selected) {
      SpringHaptics.selection();
      setState(() => _selected = next);
      widget.onChanged?.call(_emojis[next]);
    }
  }

  void _pickAt(double dx, double width) {
    if (width <= 0) return;
    final slot = width / _emojis.length;
    _pickIndex((dx / slot).floor());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final slot = c.maxWidth / _emojis.length;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              children: [
                SizedBox(
                  height: 32,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        // Clamped so the first / last label never
                        // spills past the dock edges.
                        left: (slot * _selected + slot / 2 - 34)
                            .clamp(0.0, math.max(c.maxWidth - 68, 0.0)),
                        top: 0,
                        child: Container(
                          width: 68,
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          decoration: BoxDecoration(
                            color: _feedbackPill(context),
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: context.springDeep
                                    .withValues(alpha: 0.30),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: context.springMotion.durationFor(
                                const Duration(milliseconds: 200)),
                            layoutBuilder: (current, previous) =>
                                current ?? const SizedBox.shrink(),
                            child: Text(
                              _names[_selected],
                              key: ValueKey<int>(_selected),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                GlassBox(
                  radius: 999,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  child: _SpringAdjustable(
                    label: 'Reaction',
                    value: _names[_selected],
                    increasedValue:
                        _names[(_selected + 1).clamp(0, _names.length - 1)],
                    decreasedValue:
                        _names[(_selected - 1).clamp(0, _names.length - 1)],
                    onIncrease: () {
                      _pickIndex(_selected + 1);
                      _spawnBurst();
                    },
                    onDecrease: () {
                      _pickIndex(_selected - 1);
                      _spawnBurst();
                    },
                    child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) {
                      setState(() => _hoverX = d.localPosition.dx);
                      _pickAt(d.localPosition.dx, c.maxWidth - 16);
                    },
                    onTapUp: (_) {
                      setState(() => _hoverX = null);
                      _spawnBurst();
                    },
                    onHorizontalDragUpdate: (d) {
                      setState(() => _hoverX = d.localPosition.dx);
                      _pickAt(d.localPosition.dx, c.maxWidth - 16);
                    },
                    onHorizontalDragEnd: (_) {
                      setState(() => _hoverX = null);
                      _spawnBurst();
                    },
                    onHorizontalDragCancel: () =>
                        setState(() => _hoverX = null),
                    child: SizedBox(
                      height: 58,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutCubic,
                            left: (c.maxWidth - 16) / _emojis.length *
                                    _selected +
                                4,
                            top: 2,
                            bottom: 2,
                            width: (c.maxWidth - 16) / _emojis.length - 8,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                // Clean glass lens: bright in light
                                // theme, smoked with a light rim in dark.
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: context.springIsDark
                                      ? [
                                          Colors.white
                                              .withValues(alpha: 0.26),
                                          Colors.white
                                              .withValues(alpha: 0.10),
                                        ]
                                      : [
                                          Colors.white
                                              .withValues(alpha: 0.85),
                                          Colors.white
                                              .withValues(alpha: 0.40),
                                        ],
                                ),
                                border: Border.all(
                                    color: Colors.white.withValues(
                                        alpha:
                                            context.springIsDark ? 0.38 : 0.95)),
                                boxShadow: [
                                  BoxShadow(
                                    color: context.springPrimary
                                        .withValues(alpha: 0.25),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              for (var i = 0; i < _emojis.length; i++)
                                Expanded(
                                  child: Builder(
                                    builder: (context) {
                                      final innerSlot =
                                          (c.maxWidth - 16) / _emojis.length;
                                      final centre =
                                          innerSlot * i + innerSlot / 2;
                                      final dist = _hoverX == null
                                          ? 999.0
                                          : (_hoverX! - centre).abs();
                                      final magnify = (1.6 -
                                              (dist / innerSlot) * 0.5)
                                          .clamp(1.0, 1.6);
                                      final scale = _hoverX != null
                                          ? magnify
                                          : (i == _selected ? 1.35 : 1.0);
                                      final lift = _hoverX != null
                                          ? (scale - 1) * -14
                                          : (i == _selected ? -5.0 : 0.0);
                                      return Center(
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                              milliseconds: 220),
                                          curve: Curves.easeOutBack,
                                          transform: Matrix4.translationValues(
                                              0, lift, 0),
                                          child: AnimatedScale(
                                            scale: scale,
                                            duration: const Duration(
                                                milliseconds: 220),
                                            curve: Curves.easeOutBack,
                                            child: Text(_emojis[i],
                                                style: const TextStyle(
                                                    fontSize: 27)),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    ),
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Send a reaction · ${_emojis[_selected]}',
                  style: TextStyle(
                      color: context.springSubInk,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
            AnimatedBuilder(
              animation: _burst,
              builder: (context, _) {
                if (_burst.value == 0 || _burst.value >= 1) {
                  return const SizedBox.shrink();
                }
                final baseX = slot * _selected + slot / 2;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var i = 0; i < (_isLite(context) ? 7 : 14); i++)
                      _particle(i, baseX),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _particle(int i, double baseX) {
    final seed = _burstSeed * 17 + i * 31;
    final drift = math.sin(seed * 1.7) * 90;
    final speed = 0.75 + (math.cos(seed * 2.3).abs() * 0.55);
    final delay = (i % 5) * 0.07;
    final t = ((_burst.value - delay) / (1 - delay)).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(t);
    final x = baseX + drift * eased + math.sin(t * 9 + seed) * 12;
    final y = 70 + eased * 210 * speed;
    final size = 17 + (i % 4) * 5.0;
    return Positioned(
      left: x - size / 2,
      bottom: y,
      child: Opacity(
        opacity: (1 - t).clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: math.sin(seed.toDouble()) * 0.6 * t,
          child: Text(_burstEmoji, style: TextStyle(fontSize: size)),
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A festive card with snow/confetti particles and a gift reveal.
class ParticleGiftCard extends StatefulWidget {
  const ParticleGiftCard({super.key});

  @override
  State<ParticleGiftCard> createState() => _ParticleGiftCardState();
}

class _ParticleGiftCardState extends State<ParticleGiftCard>
    with SingleTickerProviderStateMixin {
  int _mode = 0;
  bool _giftOpen = false;
  late final AnimationController _fall = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Container(
            height: 190,
            width: double.infinity,
            decoration: BoxDecoration(gradient: context.springFlood),
            child: Stack(
              children: [
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: AnimatedBuilder(
                    animation: _fall,
                    builder: (context, _) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < (_isLite(context) ? 6 : 12); i++)
                          Container(
                            width: 9,
                            height: 9,
                            margin: EdgeInsets.only(top: (i % 2) * 10.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.springAccent.withValues(
                                alpha: 0.45 +
                                    0.55 *
                                        math
                                            .sin((_fall.value * 4 + i * 0.7) *
                                                math.pi)
                                            .abs(),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: context.springAccent
                                      .withValues(alpha: 0.8),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                // Particles fade in/out with the mode instead of
                // popping into existence.
                AnimatedOpacity(
                  opacity: _mode == 0 ? 0 : 1,
                  duration: context.springMotion
                      .durationFor(const Duration(milliseconds: 520)),
                  curve: Curves.easeOutCubic,
                  child: RepaintBoundary(
                    child: SpringDecorative(
                      child: LayoutBuilder(
                        builder: (context, constraints) =>
                            AnimatedBuilder(
                          animation: _fall,
                          builder: (context, _) => Stack(
                            children: [
                              for (var i = 0;
                                  i < (_isLite(context) ? 18 : 42);
                                  i++)
                                _particle(i, constraints.maxWidth),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Festive Mode',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900)),
                      const Text('Snow in winter, confetti when you win',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _modeChip(0, 'Off'),
                          _modeChip(1, 'Snow ❄'),
                          _modeChip(2, 'Confetti 🎉'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _springA11y(
          label: _giftOpen
              ? 'Gift card, 5 trips free added to your pass'
              : 'Gift card, tap to reveal',
          toggled: _giftOpen,
          onActivate: () => setState(() => _giftOpen = !_giftOpen),
          child: PressScale(
          onTap: () => setState(() => _giftOpen = !_giftOpen),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 560),
            transitionBuilder: (child, animation) {
              final rotate = Tween<double>(begin: math.pi / 2, end: 0)
                  .animate(CurvedAnimation(
                      parent: animation, curve: Curves.easeOutCubic));
              return AnimatedBuilder(
                animation: rotate,
                builder: (context, _) => Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(rotate.value),
                  child: child,
                ),
              );
            },
            child: _giftOpen
                ? Container(
                    key: const ValueKey('open'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 26),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: _feedbackGradient(
                          _feedbackLighten(SpringColors.successGreen),
                          SpringColors.successGreen),
                    ),
                    child: const Column(
                      children: [
                        Text('🎁 5 trips FREE',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900)),
                        Text('Added to your pass',
                            style: TextStyle(color: Colors.white70)),
                      ],
                    ),
                  )
                : Container(
                    key: ValueKey('closed'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 26),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      color: context.springSurface,
                      border: Border.all(
                          color: context.springAccent.withValues(alpha: 0.7),
                          width: 1.6),
                    ),
                    child: Column(
                      children: [
                        Text('🎁 Gift card',
                            style: TextStyle(
                                color: context.springInk,
                                fontSize: 20, fontWeight: FontWeight.w900)),
                        Text('Tap to reveal',
                            style: TextStyle(color: context.springSubInk)),
                      ],
                    ),
                  ),
          ),
        ),
        ),
      ],
    );
  }

  Widget _modeChip(int mode, String label) {
    final active = _mode == mode;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: _springA11y(
        label: 'Festive mode $label',
        selected: active,
        touchTarget: true,
        onActivate: () {
          setState(() => _mode = mode);
          if (mode == 0) {
            _fall.stop();
          } else if (!_fall.isAnimating) {
            _fall.repeat();
          }
        },
        child: PressScale(
        onTap: () {
          setState(() => _mode = mode);
          // The falling-particle controller only runs while a mode
          // is on; off means no per-frame rebuilds behind opacity 0.
          if (mode == 0) {
            _fall.stop();
          } else if (!_fall.isAnimating) {
            _fall.repeat();
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active ? Colors.white : Colors.white.withValues(alpha: 0.22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
          ),
          child: Text(label,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12,
                color: active ? context.springDeep : Colors.white,
              )),
        ),
        ),
      ),
    );
  }

  Widget _particle(int i, double width) {
    final seed = i * 37.0;
    final xFrac = (math.sin(seed) * 0.5 + 0.5);
    final speed = 0.55 + (i % 5) * 0.14;
    final t = (_fall.value * speed + (i % 7) / 7) % 1.0;
    final sway = math.sin(t * 8 + seed) * 14;
    final isSnow = _mode == 1;
    final colors = [
      context.springAccent,
      Colors.white,
      const Color(0xFFFF8FA3),
      const Color(0xFF7EE2B8),
    ];
    return Positioned(
      left: xFrac * math.max(width - 12, 0) + sway,
      top: -12 + t * 205,
      child: Transform.rotate(
        angle: t * 6 + seed,
        child: Container(
          width: isSnow ? 6 : 8,
          height: isSnow ? 6 : 5,
          decoration: BoxDecoration(
            shape: isSnow ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isSnow ? null : BorderRadius.circular(2),
            color: isSnow
                ? Colors.white.withValues(alpha: 0.9)
                : colors[i % colors.length],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Stacked toasts you can swipe away, with restore.
class ToastStack extends StatefulWidget {
  const ToastStack({super.key});

  @override
  State<ToastStack> createState() => _ToastStackState();
}

class _ToastStackState extends State<ToastStack> {
  final List<(String, String, IconData)> _toasts = [
    ('Deploy succeeded', 'Production live across 34 regions',
        Icons.rocket_launch_rounded),
    ('Edge cache warmed', '99.4% hit ratio · 12ms median',
        Icons.cloud_done_rounded),
    ('Preferences saved', 'Motion values updated', Icons.tune_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    if (_toasts.isEmpty) {
      return PressScale(
        onTap: () => setState(() {
          _toasts.addAll([
            ('Deploy succeeded', 'Production live across 34 regions',
                Icons.rocket_launch_rounded),
            ('Edge cache warmed', '99.4% hit ratio · 12ms median',
                Icons.cloud_done_rounded),
            ('Preferences saved', 'Motion values updated',
                Icons.tune_rounded),
          ]);
        }),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: context.springFlood,
          ),
          child: const Text('Show toasts again',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        ),
      );
    }
    // Height hugs the visible stack (one toast + 13px peek per extra
    // card) and animates as cards are swiped away: no reserved space.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeOutCubic,
      // Height grows with the text scale so large text is not
      // clipped by the fixed stack height.
      height: 72 *
              MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5) +
          (_toasts.length - 1) * 13.0,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          for (var i = _toasts.length - 1; i >= 0; i--)
            Positioned(
              top: i * 13.0,
              left: i * 14.0,
              right: i * 14.0,
              child: Dismissible(
                key: ValueKey<String>(_toasts[i].$1),
                direction: i == 0
                    ? DismissDirection.horizontal
                    : DismissDirection.none,
                onDismissed: (_) {
                  if (i < _toasts.length) {
                    setState(() => _toasts.removeAt(i));
                  }
                },
                background: _toastSwipeBackground(context, Alignment.centerLeft),
                secondaryBackground:
                    _toastSwipeBackground(context, Alignment.centerRight),
                child: Semantics(
                  label: '${_toasts[i].$1}. ${_toasts[i].$2}'
                      '${i == 0 ? '. Swipe to dismiss' : ''}',
                  onDismiss: i == 0
                      ? () => setState(() => _toasts.removeAt(0))
                      : null,
                  excludeSemantics: true,
                  child: TweenAnimationBuilder<double>(
                  key: ValueKey<String>('in-${_toasts[i].$1}'),
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: Duration(milliseconds: 560 + i * 90),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, child) => Opacity(
                    opacity: t.clamp(0.0, 1.0),
                    child: Transform.translate(
                        offset: Offset(0, (1 - t) * 18), child: child),
                  ),
                  child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                  decoration: BoxDecoration(
                    color: _feedbackPill(context),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: _feedbackPill(context).withValues(alpha: 0.35),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(_toasts[i].$3,
                            color: context.springAccent),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_toasts[i].$1,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900)),
                            Text(_toasts[i].$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ),
                      const Text('now',
                          style: TextStyle(color: Colors.white54, fontSize: 11)),
                    ],
                  ),
                  ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _toastSwipeBackground(BuildContext context, Alignment alignment) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: BoxDecoration(
        gradient: _feedbackGradient(_feedbackLighten(SpringColors.dangerRed),
            SpringColors.dangerRed),
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A snackbar with a countdown ring for undo.
class UndoCountdown extends StatefulWidget {
  const UndoCountdown({super.key});

  @override
  State<UndoCountdown> createState() => _UndoCountdownState();
}

class _UndoCountdownState extends State<UndoCountdown> {
  int _seconds = 5;
  bool _undone = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    setState(() {
      _seconds = 5;
      _undone = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_seconds <= 0) {
        timer.cancel();
        return;
      }
      setState(() => _seconds--);
      if (_seconds <= 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          decoration: BoxDecoration(
            color: _feedbackPill(context),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: _feedbackPill(context).withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Ring sweeps smoothly between seconds instead of
                    // jumping once per tick.
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                          begin: 1, end: _undone ? 1 : _seconds / 5),
                      duration: const Duration(milliseconds: 950),
                      curve: Curves.linear,
                      builder: (context, value, _) =>
                          CircularProgressIndicator(
                        value: value,
                        strokeWidth: 4,
                        strokeCap: StrokeCap.round,
                        backgroundColor:
                            Colors.white.withValues(alpha: 0.18),
                        valueColor: AlwaysStoppedAnimation<Color>(_undone
                            ? SpringColors.successGreen
                            : context.springAccent),
                      ),
                    ),
                    Text(_undone ? '✓' : '$_seconds',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 340),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                                  begin: const Offset(0, 0.4),
                                  end: Offset.zero)
                              .animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                          _undone ? 'Trip restored' : 'Trip deleted',
                          key: ValueKey<bool>(_undone),
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900)),
                    ),
                    const Text('Saturday extra trip moved to trash',
                        style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ),
              _springA11y(
                label: _undone
                    ? 'View again'
                    : 'Undo, $_seconds seconds remaining',
                touchTarget: true,
                onActivate: _undone
                    ? _start
                    : () {
                        _timer?.cancel();
                        setState(() => _undone = true);
                      },
                child: PressScale(
                onTap: _undone
                    ? _start
                    : () {
                        _timer?.cancel();
                        setState(() => _undone = true);
                      },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: context.springAccent,
                  ),
                  child: Text(_undone ? 'View again' : 'Undo',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _feedbackPill(context))),
                ),
              ),
              ),
            ],
          ),
        ),
        SizedBox(height: 10),
        Text('UNDO WINDOW · ${(_seconds / 5 * 100).round()}% REMAINING',
            style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.1,
                color: context.springSubInk,
                fontWeight: FontWeight.w800)),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A Face ID style scan that unlocks with a green pill.
class FaceIdUnlock extends StatefulWidget {
  const FaceIdUnlock({super.key});

  @override
  State<FaceIdUnlock> createState() => _FaceIdUnlockState();
}

class _FaceIdUnlockState extends State<FaceIdUnlock>
    with SingleTickerProviderStateMixin {
  int _stage = 0; // 0 ready, 1 scanning, 2 unlocked
  late final AnimationController _scan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void dispose() {
    _scan.dispose();
    super.dispose();
  }

  void _start() {
    if (_stage == 1) return;
    if (_stage == 2) {
      setState(() => _stage = 0);
      return;
    }
    setState(() => _stage = 1);
    _scan.forward(from: 0).whenComplete(() {
      if (mounted) {
        SpringHaptics.success();
        setState(() => _stage = 2);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _springA11y(
        label: switch (_stage) {
          1 => 'Scanning face',
          2 => 'Unlocked, tap to lock again',
          _ => 'Face ID, tap to unlock',
        },
        enabled: _stage != 1,
        toggled: _stage == 2,
        onActivate: _stage == 1 ? null : _start,
        child: PressScale(
        onTap: _start,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 480),
          curve: Curves.easeOutCubic,
          width: _stage == 2 ? 230 : 132,
          height: _stage == 2 ? 64 : 132,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_stage == 2 ? 999 : 38),
            // Gradient in both states so the morph lerps
            // gradient-to-gradient, never gradient-to-colour.
            gradient: _stage == 2
                ? _feedbackGradient(
                    _feedbackLighten(SpringColors.successGreen),
                    SpringColors.successGreen)
                : context.springFlood,
            boxShadow: [
              BoxShadow(
                color: (_stage == 2
                        ? SpringColors.successGreen
                        : context.springDeep)
                    .withValues(alpha: 0.35),
                blurRadius: 26,
                offset: const Offset(0, 13),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: animation, child: child),
            ),
            child: _stage == 2
              ? const Row(
                  key: ValueKey<String>('unlocked'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_rounded, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Unlocked',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w900)),
                  ],
                )
              : SizedBox(
                  key: const ValueKey<String>('face'),
                  width: 132,
                  height: 132,
                  child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(Icons.face_rounded,
                        color: Colors.white, size: 62),
                    if (_stage == 1)
                      AnimatedBuilder(
                        animation: _scan,
                        builder: (context, _) => Positioned(
                          top: 14 + _scan.value * 96,
                          left: 16,
                          right: 16,
                          child: Container(
                            height: 3.5,
                            decoration: BoxDecoration(
                              color: context.springAccent,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color: context.springAccent
                                      .withValues(alpha: 0.9),
                                  blurRadius: 14,
                                ),
                              ],
                            ),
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

/// A live call pill with waveform, timer and end control.
class DynamicCall extends StatefulWidget {
  const DynamicCall({super.key});

  @override
  State<DynamicCall> createState() => _DynamicCallState();
}

class _DynamicCallState extends State<DynamicCall>
    with SingleTickerProviderStateMixin {
  bool _connected = true;
  int _seconds = 1;
  Timer? _timer;
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_connected && mounted) setState(() => _seconds++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time =
        '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';
    return Column(
      children: [
        AnimatedSwitcher(
          duration: context.springMotion.durationFor(const Duration(milliseconds: 320)),
          layoutBuilder: (current, previous) =>
              current ?? const SizedBox.shrink(),
          child: Text(_connected ? 'Alex · Connected' : 'Call ended',
              key: ValueKey<bool>(_connected),
              style: TextStyle(
                  color: _connected
                      ? SpringColors.successGreen
                      : context.springMutedIcon,
                  fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              // Never wider than the row allows beside the call
              // button, so narrow screens do not overflow.
              width: _connected
                  ? (MediaQuery.sizeOf(context).width - 140)
                      .clamp(150.0, 250.0)
                  : 120,
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: _feedbackPill(context),
                boxShadow: [
                  BoxShadow(
                    color: _feedbackPill(context).withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation, child: child),
                child: _connected
                  ? Row(
                      key: const ValueKey<String>('live'),
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: SpringColors.successGreen,
                          ),
                        ),
                        const SizedBox(width: 14),
                        AnimatedBuilder(
                          animation: _wave,
                          builder: (context, _) => Row(
                            children: [
                              for (var i = 0; i < (_isLite(context) ? 5 : 9); i++)
                                Container(
                                  width: 4,
                                  height: 8 +
                                      20 *
                                          math
                                              .sin((_wave.value + i * 0.14) *
                                                  math.pi)
                                              .abs(),
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  decoration: BoxDecoration(
                                    color: SpringColors.successGreen,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(time,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900)),
                      ],
                    )
                  : const Center(
                      key: ValueKey<String>('ended'),
                      child: Text('Ended',
                          style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w800)),
                    ),
              ),
            ),
            const SizedBox(width: 14),
            _springA11y(
              label: _connected ? 'End call' : 'Call Alex again',
              toggled: _connected,
              onActivate: _toggleCall,
              child: PressScale(
              onTap: _toggleCall,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 440),
                curve: Curves.easeOutCubic,
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _feedbackGradient(
                      _feedbackLighten(_connected
                          ? SpringColors.dangerRed
                          : SpringColors.successGreen),
                      _connected
                          ? SpringColors.dangerRed
                          : SpringColors.successGreen),
                  boxShadow: [
                    BoxShadow(
                      color: (_connected
                              ? SpringColors.dangerRed
                              : SpringColors.successGreen)
                          .withValues(alpha: 0.40),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 380),
                  transitionBuilder: (child, animation) => RotationTransition(
                    turns: Tween<double>(begin: -0.18, end: 0)
                        .animate(CurvedAnimation(
                            parent: animation, curve: Curves.easeOutBack)),
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Icon(
                    _connected
                        ? Icons.call_end_rounded
                        : Icons.call_rounded,
                    key: ValueKey<bool>(_connected),
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
            ),
          ],
        ),
      ],
    );
  }

  void _toggleCall() {
    setState(() {
      _connected = !_connected;
      if (_connected) _seconds = 0;
    });
    // Waveform only animates during a live call.
    if (_connected) {
      _wave.repeat(reverse: true);
    } else {
      _wave.stop();
    }
  }
}

// 57) EMPTY + ERROR STATE
/// An empty / error state with floating icon and call to action.
class EmptyErrorState extends StatefulWidget {
  const EmptyErrorState({super.key});

  @override
  State<EmptyErrorState> createState() => _EmptyErrorStateState();
}

class _EmptyErrorStateState extends State<EmptyErrorState>
    with SingleTickerProviderStateMixin {
  bool _error = false;
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 30,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _float,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, -7 * _float.value),
              child: child,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                      scale: CurvedAnimation(
                          parent: animation, curve: Curves.easeOutBack),
                      child: child)),
              child: Container(
                key: ValueKey<bool>(_error),
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (_error
                          ? SpringColors.dangerRed
                          : context.springPrimary)
                      .withValues(alpha: 0.13),
                  border: Border.all(
                      color: (_error
                              ? SpringColors.dangerRed
                              : context.springPrimary)
                          .withValues(alpha: 0.30)),
                ),
                child: Icon(
                  _error
                      ? Icons.wifi_off_rounded
                      : Icons.directions_bus_rounded,
                  size: 44,
                  color: _error
                      ? SpringColors.dangerRed
                      : context.springDeep,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 360),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                        begin: const Offset(0, 0.35), end: Offset.zero)
                    .animate(animation),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey<bool>(_error),
              children: [
                Text(_error ? 'No connection' : 'No trips today',
                    style: TextStyle(
                        color: context.springInk,
                        fontSize: 19,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                Text(
                  _error
                      ? 'Check your connection and try again'
                      : 'It is a day off — your ride returns tomorrow at 7:40 AM',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: context.springSubInk, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 210,
            child: SpringActionButton(
              label: _error ? 'Try again' : 'View schedule',
              icon: _error ? Icons.refresh_rounded : Icons.calendar_month_rounded,
              onTap: () => setState(() => _error = !_error),
            ),
          ),
        ],
      ),
    );
  }
}

/// An offline banner that slides in and out.
class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key});

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  bool _online = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Banner slides/fades away while its height collapses, so no
        // empty slot is left behind when back online.
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 1, end: _online ? 0 : 1),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: t.clamp(0.0, 1.0),
              child: Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.translate(
                    offset: Offset(0, -16 * (1 - t)), child: child),
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: _feedbackPill(context),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: _feedbackPill(context).withValues(alpha: 0.30),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(Icons.wifi_off_rounded, color: context.springAccent),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                        'You are offline — showing the latest saved information',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
        ),
        SpringActionButton(
          label: _online ? 'Go offline' : 'Go online',
          onTap: () => setState(() => _online = !_online),
        ),
      ],
    );
  }
}

// 60) SUCCESS BADGE
/// A scalloped success badge with a confetti burst.
class SuccessBadge extends StatefulWidget {
  const SuccessBadge({super.key});

  @override
  State<SuccessBadge> createState() => _SuccessBadgeState();
}

class _SuccessBadgeState extends State<SuccessBadge>
    with SingleTickerProviderStateMixin {
  int _burst = 0;
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    _pop.forward();
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _springA11y(
        label: 'Pass renewed, December, 40 trips. Tap to replay',
        onActivate: () {
          setState(() => _burst++);
          _pop.forward(from: 0);
        },
        child: PressScale(
        onTap: () {
          setState(() => _burst++);
          _pop.forward(from: 0);
        },
        child: SizedBox(
          width: 230,
          height: 190,
          child: AnimatedBuilder(
            animation: _pop,
            builder: (context, _) {
              final t = Curves.easeOutBack.transform(
                  _pop.value.clamp(0.0, 0.55) / 0.55);
              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  for (var i = 0; i < (_isLite(context) ? 9 : 18); i++)
                    Positioned(
                      left: 115 +
                          math.cos(i * 2.4 + _burst) *
                              96 *
                              Curves.easeOutCubic.transform(_pop.value),
                      top: 72 +
                          math.sin(i * 2.4 + _burst) *
                              66 *
                              Curves.easeOutCubic.transform(_pop.value) +
                          _pop.value * _pop.value * 46,
                      child: Opacity(
                        opacity: (1 - _pop.value).clamp(0.0, 1.0),
                        child: Transform.rotate(
                          angle: _pop.value * 5 + i,
                          child: Container(
                            width: 8,
                            height: 13,
                            decoration: BoxDecoration(
                              color: [
                                context.springPrimary,
                                context.springAccent,
                                SpringColors.successGreen,
                                const Color(0xFFFF8FA3),
                              ][i % 4],
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Expanding success ring behind the badge.
                  Opacity(
                    opacity: (1 - _pop.value).clamp(0.0, 1.0) * 0.55,
                    child: Container(
                      width: 104 +
                          84 * Curves.easeOutCubic.transform(_pop.value),
                      height: 104 +
                          84 * Curves.easeOutCubic.transform(_pop.value),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: SpringColors.successGreen, width: 2.4),
                      ),
                    ),
                  ),
                  Transform.scale(
                    scale: t,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 104,
                          height: 104,
                          child: RepaintBoundary(child: CustomPaint(
                            painter: _ScallopPainter(),
                            child: const Center(
                              child: Icon(Icons.check_rounded,
                                  color: Colors.white, size: 52),
                            ),
                          )),
                        ),
                        SizedBox(height: 13),
                        Text('Pass renewed!',
                            style: TextStyle(
                                color: context.springInk,
                                fontSize: 17, fontWeight: FontWeight.w900)),
                        Text('December · 40 trips',
                            style: TextStyle(color: context.springSubInk)),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
      ),
    );
  }
}

class _ScallopPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final path = Path();
    const points = 36;
    for (var i = 0; i <= points; i++) {
      final angle = i / points * math.pi * 2;
      final radius = size.width / 2 - (i.isEven ? 0 : 6);
      final point =
          centre + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
    }
    path.close();
    canvas.drawShadow(path, SpringColors.successGreen.withValues(alpha: 0.5), 14, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF2ECC71), SpringColors.successGreen],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_ScallopPainter old) => false;
}

/// A notification bell with pendulum swing and badge pop.
class BellRing extends StatefulWidget {
  const BellRing({super.key});

  @override
  State<BellRing> createState() => _BellRingState();
}

class _BellRingState extends State<BellRing>
    with SingleTickerProviderStateMixin {
  int _count = 3;
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _springA11y(
        label: 'Notifications, $_count unread. Tap to ring',
        value: '$_count unread',
        onActivate: () {
          _ring.forward(from: 0);
          setState(() => _count++);
        },
        child: PressScale(
        onTap: () {
          _ring.forward(from: 0);
          setState(() => _count++);
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: _feedbackPill(context),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: _feedbackPill(context).withValues(alpha: 0.4),
                    blurRadius: 26,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: AnimatedBuilder(
                animation: _ring,
                builder: (context, child) => Transform.rotate(
                  angle: math.sin(_ring.value * math.pi * 6) *
                      0.42 *
                      (1 - _ring.value),
                  alignment: Alignment.topCenter,
                  child: child,
                ),
                child: Icon(Icons.notifications_rounded,
                    color: context.springAccent, size: 46),
              ),
            ),
            Positioned(
              top: -9,
              right: -9,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                transitionBuilder: (child, animation) => ScaleTransition(
                    scale: CurvedAnimation(
                        parent: animation, curve: Curves.easeOutBack),
                    child: child),
                child: Container(
                  key: ValueKey<int>(_count),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: SpringColors.dangerRed,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 2.4),
                  ),
                  child: Text('$_count',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w900)),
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

// 85) BREATHING AI ORB
/// A breathing AI orb cycling Listening / Thinking / Speaking.
class BreathingOrb extends StatefulWidget {
  const BreathingOrb({super.key});

  @override
  State<BreathingOrb> createState() => _BreathingOrbState();
}

class _BreathingOrbState extends State<BreathingOrb>
    with SingleTickerProviderStateMixin {
  int _state = 0;
  static const _labels = ['Listening...', 'Thinking...', 'Speaking...'];
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Each state owns a colour: palette primary listening, palette
    // accent thinking, success green speaking.
    final stateColor = [
      context.springPrimary,
      context.springAccent,
      SpringColors.successGreen,
    ][_state];
    return _springA11y(
      label: 'AI orb, ${_labels[_state]} Tap to change state',
      value: _labels[_state],
      onActivate: () => setState(() => _state = (_state + 1) % 3),
      child: PressScale(
      onTap: () => setState(() => _state = (_state + 1) % 3),
      child: Column(
        children: [
          TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: stateColor),
            duration: const Duration(milliseconds: 560),
            curve: Curves.easeOutCubic,
            builder: (context, orbColor, _) => AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final breath = Curves.easeInOut.transform(_c.value);
              final glow = orbColor ?? stateColor;
              return SizedBox(
                width: 205,
                height: 205,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Container(
                        width: 112 + i * 34 + breath * (16 + i * 9),
                        height: 112 + i * 34 + breath * (16 + i * 9),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: glow.withValues(alpha: 0.34 - i * 0.1),
                            width: 1.7,
                          ),
                        ),
                      ),
                    Container(
                      width: 104 + breath * 15,
                      height: 104 + breath * 15,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: const Alignment(-0.35, -0.4),
                          colors: [
                            Colors.white,
                            glow,
                            _feedbackDeepen(glow, 0.18),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: glow.withValues(alpha: 0.55),
                            blurRadius: _isLite(context)
                                ? 18 + breath * 8
                                : 38 + breath * 22,
                          ),
                        ],
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 380),
                        transitionBuilder: (child, animation) =>
                            FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                              scale: CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutBack),
                              child: child),
                        ),
                        child: Icon(
                          _state == 0
                              ? Icons.mic_rounded
                              : (_state == 1
                                  ? Icons.psychology_rounded
                                  : Icons.graphic_eq_rounded),
                          key: ValueKey<int>(_state),
                          color: Colors.white,
                          size: 42,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: Duration(milliseconds: 320),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                        begin: const Offset(0, 0.4), end: Offset.zero)
                    .animate(animation),
                child: child,
              ),
            ),
            child: Text(_labels[_state],
                key: ValueKey<int>(_state),
                style: TextStyle(
                    color: context.springInk,
                    fontSize: 17, fontWeight: FontWeight.w900)),
          ),
          Text('Tap to change state',
              style: TextStyle(color: context.springSubInk, fontSize: 12)),
        ],
      ),
      ),
    );
  }
}

/// Confetti fired from both bottom corners.
class ConfettiCannon extends StatefulWidget {
  const ConfettiCannon({super.key});

  @override
  State<ConfettiCannon> createState() => _ConfettiCannonState();
}

class _ConfettiCannonState extends State<ConfettiCannon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 235,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          // Faint stage so the cannon area reads as a deliberate canvas
          // in both themes, not empty reserved space.
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: context.springSubInk.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                    color: context.springSubInk.withValues(alpha: 0.09)),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => RepaintBoundary(child: SpringDecorative(child: CustomPaint(
              size: const Size(double.infinity, 235),
              painter: _ConfettiPainter(_c.value, _isLite(context) ? 36 : 80, [
                context.springPrimary,
                context.springAccent,
                SpringColors.successGreen,
                const Color(0xFFFF8FA3),
                context.springDeep,
              ]),
            ))),
          ),
          SpringActionButton(
            label: '🎉 Celebrate',
            onTap: () {
              SpringHaptics.impact();
              _c.forward(from: 0);
            },
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.count, this.colours);

  final double t;
  final int count;
  final List<Color> colours;

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0) return;
    for (var i = 0; i < count; i++) {
      final leftSide = i.isEven;
      final seed = i * 29.7;
      final angle = -math.pi / 2 + ((seed % 70) - 35) * math.pi / 180 +
          (leftSide ? -0.45 : 0.45);
      final speed = 190 + seed % 150;
      final start = Offset(leftSide ? 8 : size.width - 8, size.height - 58);
      final point = start +
          Offset(
            math.cos(angle) * speed * t,
            math.sin(angle) * speed * t + 310 * t * t,
          );
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(t * 9 + seed);
      // Paper flip: pieces narrow as they tumble.
      canvas.scale(math.sin(t * 11 + seed).abs() * 0.72 + 0.28, 1);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-4, -7, 8, 14),
          const Radius.circular(2.5),
        ),
        Paint()
          ..color = colours[i % colours.length]
              .withValues(alpha: (1 - t * 0.75).clamp(0.0, 1.0)),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) =>
      old.t != t || old.count != count || old.colours != colours;
}

/// An AI thinking indicator with shimmering text.
class AiThinking extends StatefulWidget {
  const AiThinking({super.key});

  @override
  State<AiThinking> createState() => _AiThinkingState();
}

class _AiThinkingState extends State<AiThinking>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'AI is thinking',
      liveRegion: true,
      excludeSemantics: true,
      child: GlassBox(
      radius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _c,
            // Gentle sway + pulse instead of a full spin.
            builder: (context, _) => Transform.rotate(
              angle: math.sin(_c.value * math.pi * 2) * 0.32,
              child: Transform.scale(
                scale: 1 + math.sin(_c.value * math.pi * 2).abs() * 0.14,
                child: Icon(Icons.auto_awesome_rounded,
                    color: context.springAccent, size: 30),
              ),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  begin: Alignment(-1 + _c.value * 2.6, 0),
                  end: Alignment(-0.2 + _c.value * 2.6, 0),
                  colors: [
                    context.springSubInk.withValues(alpha: 0.45),
                    context.springIsDark
                        ? context.springPalette.shades[4]
                        : context.springDeep,
                    context.springSubInk.withValues(alpha: 0.45),
                  ],
                ).createShader(bounds),
                child: const Text('AI is thinking…',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900)),
              ),
            ),
          ),
          const TypingDots(),
        ],
      ),
      ),
    );
  }
}

/// A pull-to-refresh orb that stretches and spins.
class PullRefreshOrb extends StatefulWidget {
  const PullRefreshOrb({super.key});

  @override
  State<PullRefreshOrb> createState() => _PullRefreshOrbState();
}

class _PullRefreshOrbState extends State<PullRefreshOrb>
    with SingleTickerProviderStateMixin {
  double _pull = 0;
  bool _refreshing = false;
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  bool _wasArmed = false;

  void _refresh() {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _pull = 58;
    });
    _spin.repeat();
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        _spin.stop();
        setState(() {
          _refreshing = false;
          _pull = 0;
          _wasArmed = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final armed = _pull > 58 || _refreshing;
    return _springA11y(
      label: _refreshing
          ? 'Refreshing'
          : 'Pull down to refresh, or activate to refresh now',
      enabled: !_refreshing,
      onActivate: _refreshing ? null : _refresh,
      child: GestureDetector(
      onVerticalDragUpdate: (d) {
        if (!_refreshing) {
          setState(() => _pull = (_pull + d.delta.dy * 0.55).clamp(0.0, 92.0));
          // One tick the moment the pull arms, not on every update.
          final nowArmed = _pull > 58;
          if (nowArmed && !_wasArmed) SpringHaptics.selection();
          _wasArmed = nowArmed;
        }
      },
      onVerticalDragEnd: (_) {
        if (_pull > 58) {
          _refresh();
        } else {
          setState(() {
            _pull = 0;
            _wasArmed = false;
          });
        }
      },
      onVerticalDragCancel: () {
        if (!_refreshing) {
          setState(() {
            _pull = 0;
            _wasArmed = false;
          });
        }
      },
      child: Container(
        height: 215,
        decoration: BoxDecoration(
          color: context.springCard,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: context.springPrimary.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            AnimatedContainer(
              duration: _pull == 0 || _refreshing
                  ? const Duration(milliseconds: 520)
                  : Duration.zero,
              curve: Curves.easeOutBack,
              height: 34 + _pull,
              child: Center(
                child: AnimatedBuilder(
                  animation: _spin,
                  builder: (context, child) => Transform.rotate(
                    angle: _refreshing
                        ? _spin.value * math.pi * 2
                        : _pull / 92 * math.pi * 1.6,
                    child: child,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 360),
                    curve: Curves.easeOutCubic,
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      // Gradient in both states (flat surface = two
                      // equal stops): no gradient-to-colour lerp.
                      gradient: armed
                          ? context.springFlood
                          : _feedbackGradient(context.springSurface,
                              context.springSurface),
                      border: Border.all(
                          color: context.springPrimary
                              .withValues(alpha: armed ? 0 : 0.22)),
                      boxShadow: armed
                          ? [
                              BoxShadow(
                                color: context.springPrimary
                                    .withValues(alpha: 0.40),
                                blurRadius: 16,
                                offset: const Offset(0, 7),
                              ),
                            ]
                          : null,
                    ),
                    child: TweenAnimationBuilder<Color?>(
                      tween: ColorTween(
                          end: armed ? Colors.white : context.springSubInk),
                      duration: const Duration(milliseconds: 300),
                      builder: (context, colour, _) =>
                          Icon(Icons.refresh_rounded, color: colour),
                    ),
                  ),
                ),
              ),
            ),
            Divider(
                height: 1,
                color: context.springSubInk.withValues(alpha: 0.10)),
            Expanded(
              child: Center(
                child: AnimatedSwitcher(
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
                  child: Text(
                      _refreshing
                          ? 'Refreshing…'
                          : (_pull > 58
                              ? 'Release to refresh'
                              : 'Pull down to refresh'),
                      key: ValueKey<String>(_refreshing
                          ? 'busy'
                          : (_pull > 58 ? 'armed' : 'idle')),
                      style: TextStyle(
                          color: armed
                              ? context.springPrimary
                              : context.springSubInk,
                          fontWeight: FontWeight.w800)),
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
// Pull-cord bulb theme switch
// ===========================================================================

/// A hanging light bulb with a pull cord that toggles dark/light theme.
///
/// Pull the cord down (or tap the bulb): the cord stretches, the bulb
/// swings, and [onToggle] fires. The bulb glows warm in light mode and
/// sits dim in dark mode. Place it at the top-right of a screen so the
/// cord hangs from the top edge.
///
/// Real-use API: [isDark] and [onToggle].
class PullCordThemeSwitch extends StatefulWidget {
  const PullCordThemeSwitch({
    super.key,
    required this.isDark,
    required this.onToggle,
  });

  /// Whether dark theme is currently active.
  final bool isDark;

  /// Called when the cord is pulled or the bulb tapped.
  final VoidCallback onToggle;

  @override
  State<PullCordThemeSwitch> createState() => _PullCordThemeSwitchState();
}

class _PullCordThemeSwitchState extends State<PullCordThemeSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  Offset _drag = Offset.zero;
  Offset _releaseFrom = Offset.zero;
  Offset _releaseVelocity = Offset.zero;
  bool _dragging = false;

  static const double _threshold = 36;

  @override
  void dispose() {
    _spring.dispose();
    super.dispose();
  }

  void _release(Offset velocity) {
    // Theme toggles ONLY on release, never while dragging.
    // A pull cord toggles on a downward pull, not a sideways flick.
    if (_drag.dy > _threshold) {
      SpringHaptics.impact();
      widget.onToggle();
    }
    _releaseFrom = _drag;
    // Cap velocity so a flick swings lively but not wild.
    _releaseVelocity = Offset(
      velocity.dx.clamp(-900.0, 900.0),
      velocity.dy.clamp(-900.0, 900.0),
    );
    setState(() {
      _drag = Offset.zero;
      _dragging = false;
    });
    _spring.forward(from: 0);
  }

  void _tap() {
    SpringHaptics.impact();
    widget.onToggle();
    _releaseFrom = const Offset(0, 18);
    _releaseVelocity = Offset.zero;
    _spring.forward(from: 0);
  }

  /// Bulb offset right now: finger position while dragging, otherwise a
  /// damped pendulum swing back to rest.
  Offset get _offset {
    if (_dragging) return _drag;
    final t = _spring.value;
    if (t == 0 || t >= 1) return Offset.zero;
    final decay = math.exp(-3.2 * t);
    final swing = math.cos(t * math.pi * 3.2);
    final from = _releaseFrom + _releaseVelocity * 0.045;
    return from * (decay * swing);
  }

  @override
  Widget build(BuildContext context) {
    final lit = !widget.isDark;
    return _springA11y(
      label: widget.isDark
          ? 'Theme switch, dark. Pull or activate for light'
          : 'Theme switch, light. Pull or activate for dark',
      toggled: widget.isDark,
      onActivate: _tap,
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      onPanStart: (_) {
        _spring.stop();
        setState(() {
          _dragging = true;
          _drag = Offset.zero;
        });
      },
      onPanUpdate: (details) {
        // Follow the finger anywhere on screen: accumulate global
        // deltas with no range limit; the cord stretches to match.
        setState(() => _drag = _drag + details.delta);
      },
      onPanEnd: (details) => _release(details.velocity.pixelsPerSecond),
      onPanCancel: () => _release(Offset.zero),
      child: SizedBox(
        width: 84,
        height: 178,
        child: AnimatedBuilder(
          animation: _spring,
          builder: (context, _) {
            final offset = _offset;
            // Pendulum tilt from sideways displacement.
            final angle = (offset.dx / 220).clamp(-0.9, 0.9);
            const anchor = Offset(42, 0);
            final bulbCentre = Offset(42, 96) + offset;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Cord: a line from the top anchor to the bulb, so it
                // stretches and angles wherever the bulb is pulled.
                Positioned.fill(
                  child: RepaintBoundary(child: SpringDecorative(child: CustomPaint(
                    painter: _CordPainter(
                      anchor: anchor,
                      end: bulbCentre - const Offset(0, 30),
                      color: context.springSubInk.withValues(alpha: 0.6),
                    ),
                  ))),
                ),
                // Socket + bulb, following the finger / swinging.
                Positioned(
                  left: bulbCentre.dx - 23,
                  top: bulbCentre.dy - 37,
                  child: Transform.rotate(
                    angle: angle,
                    alignment: Alignment.topCenter,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 18,
                          height: 14,
                          decoration: BoxDecoration(
                            color: const Color(0xFF3A4152),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 520),
                          curve: Curves.easeOutCubic,
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: lit
                                  ? const [
                                      Color(0xFFFFF3C4),
                                      Color(0xFFFFC94D),
                                    ]
                                  : const [
                                      Color(0xFF2A3247),
                                      Color(0xFF161C2C),
                                    ],
                            ),
                            border: Border.all(
                              color: lit
                                  ? const Color(0xFFFFB020)
                                  : Colors.white.withValues(alpha: 0.25),
                              width: 1.5,
                            ),
                            boxShadow: lit
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFFFFC94D)
                                          .withValues(alpha: 0.65),
                                      blurRadius: 42,
                                      spreadRadius: 6,
                                    ),
                                  ]
                                : [
                                    BoxShadow(
                                      color: SpringColors.primary
                                          .withValues(alpha: 0.25),
                                      blurRadius: 22,
                                    ),
                                  ],
                          ),
                          child: Icon(
                            lit
                                ? Icons.lightbulb_rounded
                                : Icons.lightbulb_outline_rounded,
                            color: lit
                                ? const Color(0xFF8A5A00)
                                : Colors.white.withValues(alpha: 0.75),
                            size: 24,
                          ),
                        ),
                      ],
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
}

/// Paints the pull cord as a slightly sagging line from anchor to bulb.
class _CordPainter extends CustomPainter {
  const _CordPainter({
    required this.anchor,
    required this.end,
    required this.color,
  });

  final Offset anchor;
  final Offset end;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final mid = Offset(
      (anchor.dx + end.dx) / 2,
      (anchor.dy + end.dy) / 2 + 2,
    );
    final path = Path()
      ..moveTo(anchor.dx, anchor.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CordPainter old) =>
      old.anchor != anchor || old.end != end || old.color != color;
}


// ===========================================================================
// SPRING MORPH ICONS — menu / play / heart / volume / sun-moon / plus-minus
// ===========================================================================

/// Shared shell for morph icons: glass disc, press scale, semantics.
Widget _springMorphShell({
  required BuildContext context,
  required String label,
  required VoidCallback? onTap,
  required double size,
  required Widget child,
  bool? toggled,
}) {
  return _springA11y(
    label: label,
    toggled: toggled,
    enabled: onTap != null,
    // A developer may pass a disc smaller than 48px; the touch
    // target still meets the minimum without resizing the disc.
    touchTarget: true,
    onActivate: onTap,
    child: PressScale(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        // Exact package glass disc: blur 24, shine border, glow.
        child: SizedBox(
          width: size,
          height: size,
          child: GlassBox(
            radius: size / 2,
            child: Center(child: child),
          ),
        ),
      ),
    ),
  );
}

/// A hamburger icon whose three lines morph into a close cross.
///
/// Fully controlled: parent owns [isOpen], taps report through
/// [onChanged]. Optional [color] (palette primary by default) and
/// [size] for the surrounding disc.
///
/// ```dart
/// SpringMenuCloseIcon(isOpen: open, onChanged: (v) => setState(() => open = v))
/// ```
class SpringMenuCloseIcon extends StatelessWidget {
  /// Creates a menu/close morph icon.
  const SpringMenuCloseIcon({
    super.key,
    required this.isOpen,
    this.onChanged,
    this.color,
    this.size = 56,
  });

  /// True shows the cross, false shows the hamburger.
  final bool isOpen;

  /// Called with the requested state; null disables the icon.
  final ValueChanged<bool>? onChanged;

  /// Line colour; defaults to the ambient palette primary.
  final Color? color;

  /// Diameter of the surrounding disc.
  final double size;

  @override
  Widget build(BuildContext context) {
    final base = color ?? context.springPrimary;
    return _springMorphShell(
      context: context,
      label: isOpen ? 'Close menu' : 'Open menu',
      toggled: isOpen,
      size: size,
      onTap: onChanged == null
          ? null
          : () => onChanged!.call(!isOpen),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: isOpen ? 1 : 0),
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutBack,
        builder: (context, t, _) => RepaintBoundary(child: SpringDecorative(child: CustomPaint(
          size: Size.square(size * 0.46),
          painter: _MenuClosePainter(progress: t, color: base),
        ))),
      ),
    );
  }
}

class _MenuClosePainter extends CustomPainter {
  const _MenuClosePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.115
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    final topY = h * 0.22 + (h * 0.28) * progress;
    final bottomY = h * 0.78 - (h * 0.28) * progress;
    // Top line rotates down into one diagonal of the cross.
    canvas.drawLine(
      Offset(w * 0.08, topY - progress * h * 0.28),
      Offset(w * 0.92, topY + progress * h * 0.28),
      paint,
    );
    // Middle line shrinks away.
    final midHalf = (w * 0.42) * (1 - progress);
    if (midHalf > 0.5) {
      canvas.drawLine(
        Offset(w / 2 - midHalf, h / 2),
        Offset(w / 2 + midHalf, h / 2),
        paint,
      );
    }
    // Bottom line rotates up into the other diagonal.
    canvas.drawLine(
      Offset(w * 0.08, bottomY + progress * h * 0.28),
      Offset(w * 0.92, bottomY - progress * h * 0.28),
      paint,
    );
  }

  @override
  bool shouldRepaint(_MenuClosePainter old) =>
      old.progress != progress || old.color != color;
}

/// A play triangle that morphs into pause bars and back.
///
/// Fully controlled via [isPlaying] and [onChanged]; optional [color]
/// and disc [size]. The triangle's point splits apart into two bars.
///
/// ```dart
/// SpringPlayPauseIcon(isPlaying: playing,
///     onChanged: (v) => setState(() => playing = v))
/// ```
class SpringPlayPauseIcon extends StatelessWidget {
  /// Creates a play/pause morph icon.
  const SpringPlayPauseIcon({
    super.key,
    required this.isPlaying,
    this.onChanged,
    this.color,
    this.size = 56,
  });

  /// True shows pause bars, false shows the play triangle.
  final bool isPlaying;

  /// Called with the requested state; null disables the icon.
  final ValueChanged<bool>? onChanged;

  /// Glyph colour; defaults to the ambient palette primary.
  final Color? color;

  /// Diameter of the surrounding disc.
  final double size;

  @override
  Widget build(BuildContext context) {
    final base = color ?? context.springPrimary;
    return _springMorphShell(
      context: context,
      label: isPlaying ? 'Pause' : 'Play',
      toggled: isPlaying,
      size: size,
      onTap: onChanged == null
          ? null
          : () => onChanged!.call(!isPlaying),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: isPlaying ? 1 : 0),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutBack,
        builder: (context, t, _) => RepaintBoundary(child: SpringDecorative(child: CustomPaint(
          size: Size.square(size * 0.46),
          painter: _PlayPausePainter(progress: t, color: base),
        ))),
      ),
    );
  }
}

class _PlayPausePainter extends CustomPainter {
  const _PlayPausePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width;
    final h = size.height;
    // Left bar: triangle's left edge widening into a rounded bar.
    final leftBar = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.14, w * (0.14 + 0.08 * progress), h * 0.72),
      Radius.circular(3 + 3 * progress),
    );
    canvas.drawRRect(leftBar, paint);
    // Right shape: triangle point flattening into the second bar.
    final pointX = w * (0.88 - 0.22 * progress);
    final topY = h * (0.5 - 0.36 * progress);
    final bottomY = h * (0.5 + 0.36 * progress);
    final path = Path()
      ..moveTo(w * (0.44 + 0.14 * progress), h * 0.14)
      ..lineTo(pointX, topY)
      ..lineTo(pointX, bottomY)
      ..lineTo(w * (0.44 + 0.14 * progress), h * 0.86)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_PlayPausePainter old) =>
      old.progress != progress || old.color != color;
}

/// A heart that fills with a particle burst when liked.
///
/// Fully controlled via [isLiked] and [onChanged]. Liking pops the
/// heart with an elastic scale and fires eight dots outward; unliking
/// simply drains the fill. Optional [color] and disc [size].
///
/// ```dart
/// SpringHeartBurstIcon(isLiked: liked,
///     onChanged: (v) => setState(() => liked = v))
/// ```
class SpringHeartBurstIcon extends StatefulWidget {
  /// Creates a heart burst icon.
  const SpringHeartBurstIcon({
    super.key,
    required this.isLiked,
    this.onChanged,
    this.color,
    this.size = 56,
  });

  /// True shows the filled heart.
  final bool isLiked;

  /// Called with the requested state; null disables the icon.
  final ValueChanged<bool>? onChanged;

  /// Heart colour; defaults to a warm rose.
  final Color? color;

  /// Diameter of the surrounding disc.
  final double size;

  @override
  State<SpringHeartBurstIcon> createState() => _SpringHeartBurstIconState();
}

class _SpringHeartBurstIconState extends State<SpringHeartBurstIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void didUpdateWidget(SpringHeartBurstIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLiked && !oldWidget.isLiked) {
      _burst.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? const Color(0xFFF43F5E);
    return _springMorphShell(
      context: context,
      label: widget.isLiked ? 'Unlike' : 'Like',
      toggled: widget.isLiked,
      size: widget.size,
      onTap: widget.onChanged == null
          ? null
          : () => widget.onChanged!.call(!widget.isLiked),
      child: AnimatedBuilder(
        animation: _burst,
        builder: (context, _) {
          final t = _burst.value;
          final pop = t == 0 || t >= 1
              ? 1.0
              : 1 + math.sin(t * math.pi) * 0.28;
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              if (t > 0 && t < 1)
                RepaintBoundary(child: SpringDecorative(child: CustomPaint(
                  size: Size.square(widget.size * 0.9),
                  painter: _HeartBurstPainter(progress: t, color: base),
                ))),
              Transform.scale(
                scale: pop,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: CurvedAnimation(
                        parent: animation, curve: Curves.easeOutBack),
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Icon(
                    widget.isLiked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    key: ValueKey<bool>(widget.isLiked),
                    color: widget.isLiked ? base : context.springMutedIcon,
                    size: widget.size * 0.46,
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

class _HeartBurstPainter extends CustomPainter {
  const _HeartBurstPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final eased = Curves.easeOutCubic.transform(progress);
    // Expanding ring under the dots.
    canvas.drawCircle(
      centre,
      size.width * (0.16 + 0.30 * eased),
      Paint()
        ..color = color.withValues(alpha: (1 - progress) * 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 + 0.35;
      final distance = size.width * (0.22 + 0.3 * eased);
      final point =
          centre + Offset(math.cos(angle), math.sin(angle)) * distance;
      canvas.drawCircle(
        point,
        3.2 * (1 - progress) + 0.6,
        Paint()..color = color.withValues(alpha: (1 - progress) * 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(_HeartBurstPainter old) =>
      old.progress != progress || old.color != color;
}

/// A speaker whose sound waves collapse into a mute slash.
///
/// Fully controlled via [isMuted] and [onChanged]; optional [color]
/// and disc [size]. Waves ripple outward while sound is on.
///
/// ```dart
/// SpringVolumeMuteIcon(isMuted: muted,
///     onChanged: (v) => setState(() => muted = v))
/// ```
class SpringVolumeMuteIcon extends StatefulWidget {
  /// Creates a volume/mute morph icon.
  const SpringVolumeMuteIcon({
    super.key,
    required this.isMuted,
    this.onChanged,
    this.color,
    this.size = 56,
  });

  /// True shows the muted slash, false shows sound waves.
  final bool isMuted;

  /// Called with the requested state; null disables the icon.
  final ValueChanged<bool>? onChanged;

  /// Glyph colour; defaults to the ambient palette primary.
  final Color? color;

  /// Diameter of the surrounding disc.
  final double size;

  @override
  State<SpringVolumeMuteIcon> createState() => _SpringVolumeMuteIconState();
}

class _SpringVolumeMuteIconState extends State<SpringVolumeMuteIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (!widget.isMuted) _wave.repeat();
  }

  @override
  void didUpdateWidget(SpringVolumeMuteIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isMuted) {
      _wave.stop();
    } else if (!_wave.isAnimating) {
      _wave.repeat();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? context.springPrimary;
    return _springMorphShell(
      context: context,
      label: widget.isMuted ? 'Unmute' : 'Mute',
      toggled: widget.isMuted,
      size: widget.size,
      onTap: widget.onChanged == null
          ? null
          : () => widget.onChanged!.call(!widget.isMuted),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: widget.isMuted ? 1 : 0),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutBack,
        builder: (context, t, _) => AnimatedBuilder(
          animation: _wave,
          builder: (context, _) => RepaintBoundary(child: SpringDecorative(child: CustomPaint(
            size: Size.square(widget.size * 0.5),
            painter: _VolumePainter(
              muteProgress: t,
              wavePhase: _wave.value,
              color: base,
              mutedColor: SpringColors.danger,
            ),
          ))),
        ),
      ),
    );
  }
}

class _VolumePainter extends CustomPainter {
  const _VolumePainter({
    required this.muteProgress,
    required this.wavePhase,
    required this.color,
    required this.mutedColor,
  });

  final double muteProgress;
  final double wavePhase;
  final Color color;
  final Color mutedColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final speaker = Path()
      ..moveTo(w * 0.06, h * 0.38)
      ..lineTo(w * 0.24, h * 0.38)
      ..lineTo(w * 0.48, h * 0.16)
      ..lineTo(w * 0.48, h * 0.84)
      ..lineTo(w * 0.24, h * 0.62)
      ..lineTo(w * 0.06, h * 0.62)
      ..close();
    canvas.drawPath(speaker, Paint()..color = color);
    // Sound waves fade and shrink as mute takes over.
    if (muteProgress < 1) {
      for (var i = 0; i < 2; i++) {
        final pulse = 0.55 + 0.45 * math.sin((wavePhase + i * 0.28) * math.pi * 2).abs();
        final radius = w * (0.2 + i * 0.16) * (1 - muteProgress * 0.6);
        canvas.drawArc(
          Rect.fromCircle(
              center: Offset(w * 0.5, h / 2), radius: radius),
          -0.85,
          1.7,
          false,
          Paint()
            ..color = color.withValues(
                alpha: ((1 - muteProgress) * pulse).clamp(0.0, 1.0))
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.10
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    // Mute slash draws itself across the speaker.
    if (muteProgress > 0) {
      final start = Offset(w * 0.14, h * 0.86);
      final end = Offset(w * 0.86, h * 0.14);
      final current = Offset.lerp(start, end, muteProgress)!;
      canvas.drawLine(
        start,
        current,
        Paint()
          ..color = mutedColor
          ..strokeWidth = w * 0.12
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_VolumePainter old) =>
      old.muteProgress != muteProgress ||
      old.wavePhase != wavePhase ||
      old.color != color ||
      old.mutedColor != mutedColor;
}

/// A sun whose rays retract as it morphs into a crescent moon.
///
/// Fully controlled via [isDark] and [onChanged]; optional [color]
/// (warm amber by default) and disc [size]. A small star pops in
/// beside the moon.
///
/// ```dart
/// SpringSunMoonIcon(isDark: dark, onChanged: (v) => setState(() => dark = v))
/// ```
class SpringSunMoonIcon extends StatelessWidget {
  /// Creates a sun/moon morph icon.
  const SpringSunMoonIcon({
    super.key,
    required this.isDark,
    this.onChanged,
    this.color,
    this.size = 56,
  });

  /// True shows the moon, false shows the sun.
  final bool isDark;

  /// Called with the requested state; null disables the icon.
  final ValueChanged<bool>? onChanged;

  /// Sun colour; the moon uses the palette primary unless set.
  final Color? color;

  /// Diameter of the surrounding disc.
  final double size;

  @override
  Widget build(BuildContext context) {
    final sun = color ?? context.springAccent;
    final moon = color ?? context.springPrimary;
    return _springMorphShell(
      context: context,
      label: isDark ? 'Switch to light' : 'Switch to dark',
      toggled: isDark,
      size: size,
      onTap: onChanged == null ? null : () => onChanged!.call(!isDark),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: isDark ? 1 : 0),
        duration: const Duration(milliseconds: 640),
        curve: Curves.easeOutBack,
        builder: (context, t, _) => RepaintBoundary(child: SpringDecorative(child: CustomPaint(
          size: Size.square(size * 0.52),
          painter: _SunMoonPainter(
              progress: t, sun: sun, moon: moon, star: context.springAccent),
        ))),
      ),
    );
  }
}

class _SunMoonPainter extends CustomPainter {
  const _SunMoonPainter({
    required this.progress,
    required this.sun,
    required this.moon,
    required this.star,
  });

  final double progress;
  final Color sun;
  final Color moon;
  final Color star;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final bodyRadius = size.width * (0.24 + 0.1 * progress);
    // Rays retract into the body.
    if (progress < 1) {
      final rayPaint = Paint()
        ..color = sun.withValues(alpha: (1 - progress).clamp(0.0, 1.0))
        ..strokeWidth = size.width * 0.10
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4 + progress * 0.7;
        final inner = size.width * 0.32;
        final outer = size.width * (0.32 + 0.15 * (1 - progress));
        canvas.drawLine(
          centre + Offset(math.cos(angle), math.sin(angle)) * inner,
          centre + Offset(math.cos(angle), math.sin(angle)) * outer,
          rayPaint,
        );
      }
    }
    // Body cross-fades sun -> moon while a bite slides in.
    final bodyColor = Color.lerp(sun, moon, progress)!;
    canvas.save();
    final bodyPath = Path()
      ..addOval(Rect.fromCircle(center: centre, radius: bodyRadius));
    if (progress > 0) {
      final biteCentre = centre +
          Offset(size.width * (0.55 - 0.3 * progress), -size.height * 0.14);
      final bite = Path()
        ..addOval(Rect.fromCircle(
            center: biteCentre, radius: bodyRadius * 0.92));
      canvas.clipPath(
          Path.combine(PathOperation.difference, bodyPath, bite));
    }
    canvas.drawPath(bodyPath, Paint()..color = bodyColor);
    canvas.restore();
    // Star pops in beside the moon.
    if (progress > 0.55) {
      final starT = ((progress - 0.55) / 0.45).clamp(0.0, 1.0);
      final starCentre =
          centre + Offset(size.width * 0.34, -size.height * 0.32);
      final r = size.width * 0.11 * Curves.easeOutBack.transform(starT);
      final starPath = Path();
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4 - math.pi / 2;
        final radius = i.isEven ? r : r * 0.38;
        final point =
            starCentre + Offset(math.cos(angle), math.sin(angle)) * radius;
        if (i == 0) {
          starPath.moveTo(point.dx, point.dy);
        } else {
          starPath.lineTo(point.dx, point.dy);
        }
      }
      starPath.close();
      canvas.drawPath(
          starPath, Paint()..color = star.withValues(alpha: starT));
    }
  }

  @override
  bool shouldRepaint(_SunMoonPainter old) =>
      old.progress != progress ||
      old.sun != sun ||
      old.moon != moon ||
      old.star != star;
}

/// A plus that rotates and folds into a minus (expand / collapse).
///
/// Fully controlled via [isExpanded] and [onChanged]; optional [color]
/// and disc [size]. The vertical bar shrinks while the whole glyph
/// turns a quarter rotation.
///
/// ```dart
/// SpringPlusMinusIcon(isExpanded: open,
///     onChanged: (v) => setState(() => open = v))
/// ```
class SpringPlusMinusIcon extends StatelessWidget {
  /// Creates a plus/minus morph icon.
  const SpringPlusMinusIcon({
    super.key,
    required this.isExpanded,
    this.onChanged,
    this.color,
    this.size = 56,
  });

  /// True shows the minus, false shows the plus.
  final bool isExpanded;

  /// Called with the requested state; null disables the icon.
  final ValueChanged<bool>? onChanged;

  /// Glyph colour; defaults to the ambient palette primary.
  final Color? color;

  /// Diameter of the surrounding disc.
  final double size;

  @override
  Widget build(BuildContext context) {
    final base = color ?? context.springPrimary;
    return _springMorphShell(
      context: context,
      label: isExpanded ? 'Collapse' : 'Expand',
      toggled: isExpanded,
      size: size,
      onTap: onChanged == null
          ? null
          : () => onChanged!.call(!isExpanded),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: isExpanded ? 1 : 0),
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutBack,
        builder: (context, t, _) => RepaintBoundary(child: SpringDecorative(child: CustomPaint(
          size: Size.square(size * 0.44),
          painter: _PlusMinusPainter(progress: t, color: base),
        ))),
      ),
    );
  }
}

class _PlusMinusPainter extends CustomPainter {
  const _PlusMinusPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(progress * math.pi / 2);
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.135
      ..strokeCap = StrokeCap.round;
    final half = size.width * 0.4;
    canvas.drawLine(Offset(-half, 0), Offset(half, 0), paint);
    final verticalHalf = half * (1 - progress);
    if (verticalHalf > 0.5) {
      canvas.drawLine(
          Offset(0, -verticalHalf), Offset(0, verticalHalf), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PlusMinusPainter old) =>
      old.progress != progress || old.color != color;
}

// ===========================================================================
// SPRING FEEDBACK — rating / stepper / skeleton / banner / ring / gauge
// ===========================================================================

/// A star rating you can tap or drag across.
///
/// Fully controlled: parent owns [value] (0..[max]) and updates it from
/// [onChanged]. Stars pop in sequence up to the chosen value and a
/// caption names the rating. Optional [color] for filled stars.
///
/// ```dart
/// SpringRatingStars(value: rating,
///     onChanged: (v) => setState(() => rating = v))
/// ```
class SpringRatingStars extends StatelessWidget {
  /// Creates a star rating control.
  const SpringRatingStars({
    super.key,
    required this.value,
    this.onChanged,
    this.max = 5,
    this.color,
    this.showCaption = true,
  });

  /// Current rating, 0 to [max], owned by the parent.
  final int value;

  /// Called with the requested rating; null makes it read-only.
  final ValueChanged<int>? onChanged;

  /// Number of stars.
  final int max;

  /// Filled-star colour; defaults to the active palette.
  final Color? color;

  /// Whether to show the caption under the stars.
  final bool showCaption;

  static const List<String> _captions = [
    'Tap to rate', 'Poor', 'Fair', 'Good', 'Great', 'Excellent',
  ];

  void _pickAt(double dx, double width) {
    if (onChanged == null || width <= 0) return;
    final picked = (dx / width * max).ceil().clamp(1, max);
    if (picked != value) {
      SpringHaptics.selection();
      onChanged!.call(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = color == null
        ? context.springPalette
        : SpringPalette.fromColor(color!);
    final caption = value <= 0
        ? _captions.first
        : (value < _captions.length ? _captions[value] : '$value / $max');
    return Column(mainAxisSize: MainAxisSize.min, children: [
      LayoutBuilder(builder: (context, constraints) {
        final width = constraints.hasBoundedWidth ? constraints.maxWidth : 300.0;
        return _SpringAdjustable(
          label: 'Rating',
          value: value <= 0 ? 'Not rated' : '$value of $max stars',
          increasedValue: '${(value + 1).clamp(1, max)} of $max stars',
          decreasedValue: '${(value - 1).clamp(1, max)} of $max stars',
          enabled: onChanged != null,
          onIncrease: onChanged == null
              ? null
              : () {
                  final next = (value + 1).clamp(1, max);
                  if (next != value) {
                    SpringHaptics.selection();
                    onChanged!.call(next);
                  }
                },
          onDecrease: onChanged == null
              ? null
              : () {
                  final next = (value - 1).clamp(1, max);
                  if (next != value) {
                    SpringHaptics.selection();
                    onChanged!.call(next);
                  }
                },
          child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: onChanged == null ? null : (d) => _pickAt(d.localPosition.dx, width),
          onHorizontalDragUpdate: onChanged == null ? null : (d) => _pickAt(d.localPosition.dx, width),
          child: Container(
            width: width, height: 72,
            decoration: BoxDecoration(
              color: context.springCard,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.primary.withValues(alpha: 0.28)),
              boxShadow: [BoxShadow(color: palette.primary.withValues(alpha: 0.16), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (var i = 1; i <= max; i++)
                TweenAnimationBuilder<double>(
                  key: ValueKey<bool>(i <= value),
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 560 + (i - 1) * 60),
                  curve: Curves.easeOutBack,
                  builder: (context, t, child) {
                    final active = i <= value;
                    return Transform.translate(
                      offset: Offset(0, active ? -6 * math.sin(t * math.pi) - 2 * t : 0),
                      child: Transform.rotate(
                        angle: active ? (1 - t) * 0.35 : 0,
                        child: Transform.scale(
                          scale: active ? 0.78 + 0.22 * t + math.sin(t * math.pi) * 0.05 : 1,
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                    AnimatedContainer(
                      duration: Duration(milliseconds: 380 + (i - 1) * 60),
                      curve: Curves.easeOutCubic,
                      width: 46, height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i <= value ? palette.primary.withValues(alpha: 0.13) : context.springCard,
                        border: Border.all(color: i <= value ? palette.primary.withValues(alpha: 0.45) : context.springSubInk.withValues(alpha: 0.14)),
                        boxShadow: i <= value ? [BoxShadow(color: palette.primary.withValues(alpha: 0.28), blurRadius: 16, offset: const Offset(0, 6))] : null,
                      ),
                    ),
                    if (i <= value)
                      for (var k = 0; k < 6; k++)
                        TweenAnimationBuilder<double>(
                          key: ValueKey<String>('star-$i-$k'),
                          tween: Tween(begin: 0, end: 1),
                          duration: Duration(milliseconds: 640 + (i - 1) * 60),
                          curve: Curves.easeOutCubic,
                          builder: (context, t, _) {
                            final a = k * math.pi / 3 + i * 0.4;
                            return Transform.translate(
                              offset: Offset(math.cos(a) * (14 + 18 * t), math.sin(a) * (14 + 18 * t)),
                              child: Opacity(
                                opacity: (1 - t) * 0.9,
                                child: Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: k.isEven
                                        ? palette.primary
                                        : palette.deep,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: i <= value
                          ? ShaderMask(
                              key: const ValueKey<bool>(true),
                              shaderCallback: (bounds) => palette.flood.createShader(bounds),
                              child: const Icon(Icons.star_rounded, size: 40, color: Colors.white),
                            )
                          : Icon(Icons.star_border_rounded, key: const ValueKey<bool>(false), size: 40, color: context.springMutedIcon),
                    ),
                  ]),
                ),
            ]),
          ),
          ),
        );
      }),
      if (showCaption) ...[
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: context.springMotion.durationFor(const Duration(milliseconds: 380)),
          layoutBuilder: (current, previous) =>
              current ?? const SizedBox.shrink(),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 0.45), end: Offset.zero).animate(animation),
              child: ScaleTransition(scale: animation, child: child),
            ),
          ),
          child: Container(
            key: ValueKey<int>(value),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              // Gradient in both states: no gradient-to-colour swap.
              gradient: value <= 0
                  ? _feedbackGradient(
                      context.springSurface, context.springSurface)
                  : palette.flood,
              borderRadius: BorderRadius.circular(999),
              boxShadow: value <= 0 ? null : [BoxShadow(color: palette.primary.withValues(alpha: 0.32), blurRadius: 16, offset: const Offset(0, 7))],
            ),
            child: Text(
              value <= 0 ? caption : '$caption · $value / $max',
              style: TextStyle(fontWeight: FontWeight.w900, color: value <= 0 ? context.springMutedIcon : Colors.white),
            ),
          ),
        ),
      ],
    ]);
  }
}

/// A step progress track: numbered nodes joined by a filling line.
///
/// Fully controlled via [currentStep] (0-based) and [totalSteps];
/// completed nodes flip to checks, the current node pulses. Tapping a
/// node reports through [onStepTap] when provided. Optional [labels]
/// and [color].
///
/// ```dart
/// SpringStepperProgress(currentStep: 1, totalSteps: 4,
///     labels: const ['Cart', 'Address', 'Payment', 'Done'],
///     onStepTap: (i) {})
/// ```
class SpringStepperProgress extends StatelessWidget {
  /// Creates a step progress track.
  const SpringStepperProgress({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    this.labels,
    this.onStepTap,
    this.color,
  });

  /// Active step index, 0-based, owned by the parent.
  final int currentStep;

  /// Total number of steps.
  final int totalSteps;

  /// Optional caption under each node; extra labels are ignored.
  final List<String>? labels;

  /// Called with the tapped step index; null makes nodes read-only.
  final ValueChanged<int>? onStepTap;

  /// Completed/current colour; defaults to the palette primary.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final base = color ?? context.springPrimary;
    final total = math.max(totalSteps, 1);
    final current = currentStep.clamp(0, total - 1);
    final fraction = total == 1 ? 1.0 : current / (total - 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width =
                constraints.hasBoundedWidth ? constraints.maxWidth : 320.0;
            const node = 38.0;
            final trackWidth = math.max(width - node, 0.0);
            return SizedBox(
              height: 48,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: node / 2,
                    right: node / 2,
                    top: node / 2 - 3,
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: context.springSubInk.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Positioned(
                    left: node / 2,
                    top: node / 2 - 3,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 620),
                      curve: Curves.easeOutCubic,
                      width: trackWidth * fraction,
                      height: 6,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [base, _feedbackDeepen(base)],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: base.withValues(alpha: 0.45),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < total; i++)
                        _stepNode(context, i, current, base, node),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        if (labels != null && labels!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < total; i++)
                Expanded(
                  child: Text(
                    i < labels!.length ? labels![i] : '',
                    textAlign: i == 0
                        ? TextAlign.left
                        : (i == total - 1
                            ? TextAlign.right
                            : TextAlign.center),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          i == current ? FontWeight.w900 : FontWeight.w700,
                      color: i == current
                          ? base
                          : (i < current
                              ? context.springInk
                              : context.springMutedIcon),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _stepNode(
      BuildContext context, int i, int current, Color base, double node) {
    final done = i < current;
    final active = i == current;
    final stepLabel = labels != null && i < labels!.length
        ? labels![i]
        : 'Step ${i + 1}';
    return _springA11y(
      label: '$stepLabel, step ${i + 1} of $totalSteps'
          '${done ? ', completed' : active ? ', current' : ''}',
      selected: active,
      enabled: onStepTap != null,
      touchTarget: true,
      onActivate: onStepTap == null ? null : () => onStepTap!.call(i),
      child: PressScale(
      onTap: onStepTap == null ? null : () => onStepTap!.call(i),
      child: AnimatedScale(
        scale: active ? 1.16 : 1,
        duration: const Duration(milliseconds: 480),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeOutBack,
        width: node,
        height: node,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // Gradient in both states (flat card = two equal stops).
          gradient: done || active
              ? _feedbackGradient(
                  _feedbackLighten(base), _feedbackDeepen(base))
              : _feedbackGradient(context.springCard, context.springCard),
          border: Border.all(
            color: active
                ? Colors.white.withValues(alpha: 0.9)
                : (done
                    ? Colors.transparent
                    : context.springSubInk.withValues(alpha: 0.2)),
            width: active ? 2.4 : 1.4,
          ),
          boxShadow: done || active
              ? [
                  BoxShadow(
                    color: base.withValues(alpha: active ? 0.55 : 0.35),
                    blurRadius: active ? 18 : 12,
                    offset: const Offset(0, 7),
                  ),
                ]
              : null,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) => ScaleTransition(
            scale:
                CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
            child: child,
          ),
          child: done
              ? const Icon(Icons.check_rounded,
                  key: ValueKey<String>('done'),
                  color: Colors.white,
                  size: 20)
              : Text(
                  '${i + 1}',
                  key: ValueKey<int>(i),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: active ? Colors.white : context.springMutedIcon,
                  ),
                ),
        ),
        ),
      ),
      ),
    );
  }
}

/// Darkens [color] for feedback gradients.
Color _feedbackDeepen(Color color, [double amount = 0.16]) {
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
      .toColor();
}

/// Lightens [color] for feedback gradients.
Color _feedbackLighten(Color color, [double amount = 0.14]) {
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
      .toColor();
}

/// A shimmering skeleton placeholder for loading content.
///
/// Shows an avatar disc plus [lines] text bars with a light sweep
/// travelling across them. Purely presentational — swap it out when
/// real content arrives. Optional [color] tints the shimmer.
///
/// ```dart
/// const SpringSkeletonShimmer(lines: 3)
/// ```
class SpringSkeletonShimmer extends StatefulWidget {
  /// Creates a skeleton shimmer placeholder.
  const SpringSkeletonShimmer({
    super.key,
    this.lines = 3,
    this.showAvatar = true,
    this.color,
  });

  /// Number of text bars.
  final int lines;

  /// Whether to show the circular avatar placeholder.
  final bool showAvatar;

  /// Shimmer tint; defaults to the palette primary.
  final Color? color;

  @override
  State<SpringSkeletonShimmer> createState() => _SpringSkeletonShimmerState();
}

class _SpringSkeletonShimmerState extends State<SpringSkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Lite quality: a static skeleton, no travelling shimmer.
    if (_isLite(context)) {
      _sweep.stop();
    } else if (!_sweep.isAnimating) {
      _sweep.repeat();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? context.springPrimary;
    final block = context.springSubInk.withValues(
        alpha: context.springIsDark ? 0.22 : 0.1);
    Widget bar(double widthFactor, double height) {
      return FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: widthFactor,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: block,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      );
    }

    return Semantics(
      label: 'Loading',
      liveRegion: true,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.springCard,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: context.springSubInk.withValues(alpha: 0.1),
          ),
        ),
        child: AnimatedBuilder(
          animation: _sweep,
          builder: (context, child) {
            final t = _sweep.value;
            return ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment(-1.6 + t * 3.2, 0),
                end: Alignment(-0.6 + t * 3.2, 0),
                colors: [
                  Colors.white.withValues(alpha: 0),
                  base.withValues(alpha: context.springIsDark ? 0.35 : 0.22),
                  Colors.white.withValues(alpha: 0),
                ],
              ).createShader(bounds),
              child: child,
            );
          },
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.showAvatar) ...[
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: block,
                    border: Border.all(
                        color: base.withValues(alpha: 0.28), width: 1.6),
                  ),
                ),
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(0.55, 16),
                    const SizedBox(height: 12),
                    for (var i = 0; i < widget.lines; i++) ...[
                      bar(i == widget.lines - 1 ? 0.42 : (0.92 - i * 0.08).clamp(0.3, 0.92), 11),
                      if (i < widget.lines - 1) const SizedBox(height: 9),
                    ],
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

/// Severity of a [SpringStatusBanner].
enum SpringStatusType {
  /// Green confirmation.
  success,

  /// Amber caution.
  warning,

  /// Red failure.
  error,

  /// Blue information.
  info,
}

/// An inline status banner with icon, message and optional dismiss.
///
/// Controlled API: [type], [title], optional [message], [onDismiss]
/// (shows the close button) and [color] to override the type colour.
/// The icon badge pops in; dismissing is the parent's job.
///
/// ```dart
/// SpringStatusBanner(
///   type: SpringStatusType.success,
///   title: 'Saved',
///   message: 'Your changes are live.',
///   onDismiss: () {},
/// )
/// ```
class SpringStatusBanner extends StatelessWidget {
  /// Creates a status banner.
  const SpringStatusBanner({
    super.key,
    required this.title,
    this.type = SpringStatusType.info,
    this.message,
    this.onDismiss,
    this.color,
  });

  /// Banner headline.
  final String title;

  /// Severity, driving icon and default colour.
  final SpringStatusType type;

  /// Optional supporting line under [title].
  final String? message;

  /// Called when the close button is tapped; null hides it.
  final VoidCallback? onDismiss;

  /// Colour override; defaults to the [type] colour.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final base = color ??
        switch (type) {
          SpringStatusType.success => SpringColors.success,
          SpringStatusType.warning => SpringColors.accent,
          SpringStatusType.error => SpringColors.danger,
          SpringStatusType.info => context.springPrimary,
        };
    final icon = switch (type) {
      SpringStatusType.success => Icons.check_circle_rounded,
      SpringStatusType.warning => Icons.warning_amber_rounded,
      SpringStatusType.error => Icons.error_rounded,
      SpringStatusType.info => Icons.info_rounded,
    };
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 560),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, (1 - t) * 14), child: child),
      ),
      child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: base.withValues(alpha: context.springIsDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: base.withValues(alpha: 0.45), width: 1.3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutBack,
            builder: (context, t, child) =>
                Transform.scale(scale: t, child: child),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_feedbackLighten(base), _feedbackDeepen(base)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: base.withValues(alpha: 0.45),
                    blurRadius: 14,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: Icon(icon,
                  // Amber badge needs dark glyph for contrast.
                  color: type == SpringStatusType.warning && color == null
                      ? _feedbackPill(context)
                      : Colors.white,
                  size: 22),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: context.springInk,
                  ),
                ),
                if (message != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    message!,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: context.springSubInk,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onDismiss != null)
            _springA11y(
              label: 'Dismiss',
              touchTarget: true,
              onActivate: onDismiss,
              child: PressScale(
              onTap: onDismiss,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: base.withValues(alpha: 0.14),
                ),
                child: Icon(Icons.close_rounded, color: base, size: 18),
              ),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

/// A large circular progress ring with a rolling percentage.
///
/// Fully controlled via [value] (0..1); the ring and number animate
/// together whenever it changes. Optional [label], [color] and [size].
///
/// ```dart
/// SpringCircularProgress(value: 0.72, label: 'Storage used')
/// ```
class SpringCircularProgress extends StatelessWidget {
  /// Creates a circular progress indicator.
  const SpringCircularProgress({
    super.key,
    required this.value,
    this.label,
    this.color,
    this.size = 132,
  });

  /// Completion from 0 to 1, owned by the parent.
  final double value;

  /// Optional caption under the percentage.
  final String? label;

  /// Ring colour; defaults to the palette primary, green at 100%.
  final Color? color;

  /// Overall diameter in logical pixels.
  final double size;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final done = clamped >= 1;
    final base = done
        ? SpringColors.success
        : (color ?? context.springPrimary);
    return Semantics(
      label: label ?? 'Progress',
      value: '${(clamped * 100).round()} percent',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: clamped),
          duration: context.springMotion.durationFor(const Duration(milliseconds: 750)),
          curve: Curves.easeOutCubic,
          builder: (context, animated, _) {
            // Colour (e.g. green at 100%) cross-fades with the sweep
            // instead of snapping when the value lands.
            return TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: base),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              builder: (context, ringColor, _) {
                final ring = ringColor ?? base;
                return Stack(
              alignment: Alignment.center,
              children: [
                RepaintBoundary(child: SpringDecorative(child: CustomPaint(
                  size: Size.square(size),
                  painter: _CircularProgressPainter(
                    progress: animated,
                    color: ring,
                    deep: _feedbackDeepen(ring),
                    track: context.springSubInk.withValues(alpha: 0.13),
                  ),
                ))),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${(animated * 100).round()}%',
                      style: TextStyle(
                        fontSize: size * 0.24,
                        fontWeight: FontWeight.w900,
                        color: context.springInk,
                      ),
                    ),
                    if (label != null)
                      Text(
                        done ? 'Complete' : label!,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: done
                              ? SpringColors.success
                              : context.springMutedIcon,
                        ),
                      ),
                  ],
                ),
              ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _CircularProgressPainter extends CustomPainter {
  const _CircularProgressPainter({
    required this.progress,
    required this.color,
    required this.deep,
    required this.track,
  });

  final double progress;
  final Color color;
  final Color deep;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.085;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2,
        size.width - stroke, size.height - stroke);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
    // Faint quarter ticks inside the track.
    final tickCentre = Offset(size.width / 2, size.height / 2);
    final tickRadius = (size.width - stroke) / 2 - stroke * 0.95;
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        tickCentre + dir * (tickRadius - 3),
        tickCentre + dir * (tickRadius + 3),
        Paint()
          ..color = track
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
    if (progress <= 0) return;
    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [color, deep, color],
        stops: const [0, 0.7, 1],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
        rect, -math.pi / 2, math.pi * 2 * progress, false, arcPaint);
    final angle = -math.pi / 2 + math.pi * 2 * progress;
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;
    final head = centre + Offset(math.cos(angle), math.sin(angle)) * radius;
    canvas.drawCircle(
      head,
      stroke * 0.62,
      Paint()
        ..color = color.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(head, stroke * 0.42, Paint()..color = Colors.white);
    canvas.drawCircle(
      head,
      stroke * 0.42,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
  }

  @override
  bool shouldRepaint(_CircularProgressPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.deep != deep ||
      old.track != track;
}

/// A semicircular satisfaction gauge with a springy needle.
///
/// Fully controlled via [value] (0..1): the needle sweeps with an
/// elastic settle, the arc fills through red, amber and green, and
/// the caption names the zone. Optional [label] and [color] for the
/// needle hub.
///
/// ```dart
/// SpringSatisfactionGauge(value: 0.82, label: 'Customer satisfaction')
/// ```
class SpringSatisfactionGauge extends StatelessWidget {
  /// Creates a satisfaction gauge.
  const SpringSatisfactionGauge({
    super.key,
    required this.value,
    this.label,
    this.color,
  });

  /// Score from 0 to 1, owned by the parent.
  final double value;

  /// Optional caption under the gauge.
  final String? label;

  /// Needle hub colour; defaults to the palette primary.
  final Color? color;

  String get _zone {
    if (value < 0.34) return 'Needs work';
    if (value < 0.67) return 'Getting there';
    return 'Excellent';
  }

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final hub = color ?? context.springPrimary;
    return Semantics(
      label: label ?? 'Satisfaction',
      value: '${(clamped * 100).round()} percent',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: clamped),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutBack,
            builder: (context, animated, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 240,
                  height: 138,
                  child: RepaintBoundary(child: SpringDecorative(child: CustomPaint(
                    painter: _SatisfactionGaugePainter(
                      // Unclamped: the needle keeps its elastic
                      // overshoot (the arc clamps inside the painter).
                      value: animated,
                      hub: hub,
                      track:
                          context.springSubInk.withValues(alpha: 0.13),
                      tick: context.springMutedIcon,
                    ),
                  ))),
                ),
                Text(
                  '${(animated.clamp(0.0, 1.0) * 100).round()}% · $_zone',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: context.springInk,
                  ),
                ),
              ],
            ),
          ),
          if (label != null) ...[
            const SizedBox(height: 3),
            Text(
              label!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: context.springMutedIcon,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SatisfactionGaugePainter extends CustomPainter {
  const _SatisfactionGaugePainter({
    required this.value,
    required this.hub,
    required this.track,
    required this.tick,
  });

  final double value;
  final Color hub;
  final Color track;
  final Color tick;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 17.0;
    final centre = Offset(size.width / 2, size.height - 14);
    final radius = size.width / 2 - stroke;
    final rect = Rect.fromCircle(center: centre, radius: radius);
    // Track.
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
    // Filled arc through the three zones (clamped; needle may overshoot).
    if (value > 0) {
      canvas.drawArc(
        rect,
        math.pi,
        math.pi * value.clamp(0.0, 1.0),
        false,
        Paint()
          ..shader = const SweepGradient(
            startAngle: math.pi,
            endAngle: math.pi * 2,
            colors: [
              SpringColors.danger,
              SpringColors.accent,
              SpringColors.success,
            ],
            stops: [0, 0.5, 1],
          ).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
    }
    // Ticks at 0 / 25 / 50 / 75 / 100.
    for (var i = 0; i <= 4; i++) {
      final angle = math.pi + math.pi * i / 4;
      final inner = centre +
          Offset(math.cos(angle), math.sin(angle)) * (radius - stroke);
      final outer = centre +
          Offset(math.cos(angle), math.sin(angle)) * (radius - stroke - 9);
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = tick
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
    }
    // Needle.
    final needleAngle = math.pi + math.pi * value;
    final needleEnd = centre +
        Offset(math.cos(needleAngle), math.sin(needleAngle)) *
            (radius - stroke - 16);
    canvas.drawLine(
      centre,
      needleEnd,
      Paint()
        ..color = hub
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(centre, 13, Paint()..color = hub);
    canvas.drawCircle(centre, 5.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_SatisfactionGaugePainter old) =>
      old.value != value ||
      old.hub != hub ||
      old.track != track ||
      old.tick != tick;
}
