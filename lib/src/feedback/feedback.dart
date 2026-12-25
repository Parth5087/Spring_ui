import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../buttons/buttons.dart';
import '../core/glass.dart';
import '../effects/effects.dart';
import '../theme/spring_colors.dart';
import '../theme/spring_palettes.dart';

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
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsLeft > 0 && mounted) setState(() => _secondsLeft--);
    });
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
    return PressScale(
      onTap: () {
        setState(() => _open = !_open);
        widget.onTap?.call();
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(34),
          gradient: context.springFlood,
          boxShadow: [
            BoxShadow(
              color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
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
                    Text(_etaText,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900)),
                    const Text('MIN · LIVE',
                        style: TextStyle(
                            color: SpringColors.accentYellow,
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
                                    left: 6,
                                    top: 5,
                                    child: _islandDot(Icons.home_rounded),
                                  ),
                                  Positioned(
                                    right: 6,
                                    top: 5,
                                    child: _islandDot(Icons.school_rounded),
                                  ),
                                  Positioned(
                                    left: x - 9,
                                    top: 4,
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: SpringColors.accentYellow,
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
    );
  }

  Widget _islandDot(IconData icon) {
    return Container(
      width: 16,
      height: 16,
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: Icon(icon, size: 10, color: SpringColors.shadeColorTwo),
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
            Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 10)),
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

  void _pickAt(double dx, double width) {
    final slot = width / _emojis.length;
    final i = (dx / slot).floor().clamp(0, _emojis.length - 1);
    if (i != _selected) {
      HapticFeedback.selectionClick();
      setState(() => _selected = i);
      widget.onChanged?.call(_emojis[i]);
    }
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
                        left: slot * _selected + slot / 2 - 34,
                        top: 0,
                        child: Container(
                          width: 68,
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          decoration: BoxDecoration(
                            color: context.springSubInk,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: SpringColors.shadeColorTwo
                                    .withValues(alpha: 0.30),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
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
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.85),
                                    Colors.white.withValues(alpha: 0.40),
                                  ],
                                ),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.95)),
                                boxShadow: [
                                  BoxShadow(
                                    color: SpringColors.primaryColor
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
                    for (var i = 0; i < 14; i++)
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
  )..repeat();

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
                        for (var i = 0; i < 12; i++)
                          Container(
                            width: 9,
                            height: 9,
                            margin: EdgeInsets.only(top: (i % 2) * 10.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: SpringColors.accentYellow.withValues(
                                alpha: 0.45 +
                                    0.55 *
                                        math
                                            .sin((_fall.value * 4 + i * 0.7) *
                                                math.pi)
                                            .abs(),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: SpringColors.accentYellow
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
                if (_mode != 0)
                  AnimatedBuilder(
                    animation: _fall,
                    builder: (context, _) => Stack(
                      children: [
                        for (var i = 0; i < 42; i++) _particle(i),
                      ],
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
        PressScale(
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
                      color: SpringColors.successGreen,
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
                          color: SpringColors.accentYellow.withValues(alpha: 0.7),
                          width: 1.6),
                    ),
                    child: Column(
                      children: [
                        Text('🎁 Gift card',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w900)),
                        Text('Tap to reveal',
                            style: TextStyle(color: context.springSubInk)),
                      ],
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
      child: PressScale(
        onTap: () => setState(() => _mode = mode),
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
                color: active ? SpringColors.shadeColorTwo : Colors.white,
              )),
        ),
      ),
    );
  }

  Widget _particle(int i) {
    final seed = i * 37.0;
    final xFrac = (math.sin(seed) * 0.5 + 0.5);
    final speed = 0.55 + (i % 5) * 0.14;
    final t = (_fall.value * speed + (i % 7) / 7) % 1.0;
    final sway = math.sin(t * 8 + seed) * 14;
    final isSnow = _mode == 1;
    final colors = [
      SpringColors.accentYellow,
      Colors.white,
      const Color(0xFFFF8FA3),
      const Color(0xFF7EE2B8),
    ];
    return Positioned(
      left: xFrac * 340 + sway,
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
  final List<(String, String)> _toasts = [
    ('Deploy succeeded', 'Production live across 34 regions'),
    ('Edge cache warmed', '99.4% hit ratio · 12ms median'),
    ('Preferences saved', 'Motion values updated'),
  ];

  @override
  Widget build(BuildContext context) {
    if (_toasts.isEmpty) {
      return PressScale(
        onTap: () => setState(() {
          _toasts.addAll([
            ('Deploy succeeded', 'Production live across 34 regions'),
            ('Edge cache warmed', '99.4% hit ratio · 12ms median'),
            ('Preferences saved', 'Motion values updated'),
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
    return SizedBox(
      height: 118,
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
                onDismissed: (_) => setState(() => _toasts.removeAt(i)),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                  decoration: BoxDecoration(
                    color: context.springSubInk,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: context.springSubInk.withValues(alpha: 0.35),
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
                        child: const Icon(Icons.bolt_rounded,
                            color: SpringColors.accentYellow),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_toasts[i].$1,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900)),
                            Text(_toasts[i].$2,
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
        ],
      ),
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
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_seconds > 0 && mounted) setState(() => _seconds--);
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
            color: context.springSubInk,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: context.springSubInk.withValues(alpha: 0.35),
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
                    CircularProgressIndicator(
                      value: _undone ? 1 : _seconds / 5,
                      strokeWidth: 4,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      valueColor: AlwaysStoppedAnimation<Color>(
                          _undone
                              ? SpringColors.successGreen
                              : SpringColors.accentYellow),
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
                    Text(_undone ? 'Trip restored' : 'Trip deleted',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900)),
                    const Text('Saturday extra trip moved to trash',
                        style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ),
              PressScale(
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
                    color: SpringColors.accentYellow,
                  ),
                  child: Text(_undone ? 'View again' : 'Undo',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: context.springSubInk)),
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
        HapticFeedback.mediumImpact();
        setState(() => _stage = 2);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PressScale(
        onTap: _start,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 480),
          curve: Curves.easeOutCubic,
          width: _stage == 2 ? 230 : 132,
          height: _stage == 2 ? 64 : 132,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_stage == 2 ? 999 : 38),
            gradient: _stage == 2 ? null : context.springFlood,
            color: _stage == 2 ? SpringColors.successGreen : null,
            boxShadow: [
              BoxShadow(
                color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
                blurRadius: 26,
                offset: const Offset(0, 13),
              ),
            ],
          ),
          child: _stage == 2
              ? const Row(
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
              : Stack(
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
                              color: SpringColors.accentYellow,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color: SpringColors.accentYellow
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
        Text(_connected ? 'Alex · Connected' : 'Call ended',
            style: const TextStyle(
                color: SpringColors.successGreen, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              width: _connected ? 250 : 120,
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: context.springSubInk,
                boxShadow: [
                  BoxShadow(
                    color: context.springSubInk.withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: _connected
                  ? Row(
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
                              for (var i = 0; i < 9; i++)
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
                      child: Text('Ended',
                          style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w800)),
                    ),
            ),
            const SizedBox(width: 14),
            PressScale(
              onTap: () => setState(() {
                _connected = !_connected;
                if (_connected) _seconds = 0;
              }),
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _connected
                      ? SpringColors.dangerRed
                      : SpringColors.successGreen,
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
                child: Icon(
                  _connected ? Icons.call_end_rounded : Icons.call_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          ],
        ),
      ],
    );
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
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Container(
                key: ValueKey<bool>(_error),
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (_error
                          ? SpringColors.dangerRed
                          : SpringColors.primaryColor)
                      .withValues(alpha: 0.13),
                ),
                child: Icon(
                  _error
                      ? Icons.wifi_off_rounded
                      : Icons.directions_bus_rounded,
                  size: 44,
                  color: _error
                      ? SpringColors.dangerRed
                      : SpringColors.shadeColorTwo,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(_error ? 'No connection' : 'No trips today',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          SizedBox(height: 7),
          Text(
            _error
                ? 'Check your connection and try again'
                : 'It is a day off — your ride returns tomorrow at 7:40 AM',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.springSubInk, height: 1.45),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 210,
            child: AppButton(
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
        AnimatedSlide(
          offset: Offset(0, _online ? -0.4 : 0),
          duration: const Duration(milliseconds: 480),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _online ? 0 : 1,
            duration: Duration(milliseconds: 350),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: context.springSubInk,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.wifi_off_rounded, color: SpringColors.accentYellow),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('You are offline — showing the latest saved information',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        AppButton(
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
                  for (var i = 0; i < 18; i++)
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
                                SpringColors.primaryColor,
                                SpringColors.accentYellow,
                                SpringColors.successGreen,
                                const Color(0xFFFF8FA3),
                              ][i % 4],
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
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
                          child: CustomPaint(
                            painter: _ScallopPainter(),
                            child: const Center(
                              child: Icon(Icons.check_rounded,
                                  color: Colors.white, size: 52),
                            ),
                          ),
                        ),
                        SizedBox(height: 13),
                        Text('Pass renewed!',
                            style: TextStyle(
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
                color: context.springSubInk,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: context.springSubInk.withValues(alpha: 0.4),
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
                child: const Icon(Icons.notifications_rounded,
                    color: SpringColors.accentYellow, size: 46),
              ),
            ),
            Positioned(
              top: -9,
              right: -9,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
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
    return PressScale(
      onTap: () => setState(() => _state = (_state + 1) % 3),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final breath = Curves.easeInOut.transform(_c.value);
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
                            color: SpringColors.primaryColor
                                .withValues(alpha: 0.34 - i * 0.1),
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
                            SpringColors.primaryColor,
                            SpringColors.shadeColorTwo,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: SpringColors.primaryColor
                                .withValues(alpha: 0.55),
                            blurRadius: 38 + breath * 22,
                          ),
                        ],
                      ),
                      child: Icon(
                        _state == 0
                            ? Icons.mic_rounded
                            : (_state == 1
                                ? Icons.psychology_rounded
                                : Icons.graphic_eq_rounded),
                        color: Colors.white,
                        size: 42,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: Duration(milliseconds: 320),
            child: Text(_labels[_state],
                key: ValueKey<int>(_state),
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w900)),
          ),
          Text('Tap to change state',
              style: TextStyle(color: context.springSubInk, fontSize: 12)),
        ],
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
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              size: const Size(double.infinity, 235),
              painter: _ConfettiPainter(_c.value),
            ),
          ),
          AppButton(
            label: '🎉 Celebrate',
            onTap: () {
              HapticFeedback.mediumImpact();
              _c.forward(from: 0);
            },
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0) return;
    final colours = [
      SpringColors.primaryColor,
      SpringColors.accentYellow,
      SpringColors.successGreen,
      const Color(0xFFFF8FA3),
      const Color(0xFF7C5CFF),
    ];
    for (var i = 0; i < 80; i++) {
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
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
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
    return GlassBox(
      radius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Transform.rotate(
              angle: _c.value * math.pi * 2,
              child: const Icon(Icons.auto_awesome_rounded,
                  color: SpringColors.accentYellow, size: 30),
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
                    SpringColors.shadeColorTwo,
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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragUpdate: (d) {
        if (!_refreshing) {
          setState(() => _pull = (_pull + d.delta.dy * 0.55).clamp(0.0, 92.0));
        }
      },
      onVerticalDragEnd: (_) {
        if (_pull > 58) {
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
              });
            }
          });
        } else {
          setState(() => _pull = 0);
        }
      },
      child: Container(
        height: 215,
        decoration: BoxDecoration(
          color: context.springCard,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: SpringColors.primaryColor.withValues(alpha: 0.15)),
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
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: _pull > 58 || _refreshing ? context.springFlood : null,
                      color: _pull > 58 || _refreshing
                          ? null
                          : context.springSurface,
                    ),
                    child: Icon(Icons.refresh_rounded,
                        color: _pull > 58 || _refreshing
                            ? Colors.white
                            : context.springSubInk),
                  ),
                ),
              ),
            ),
            Divider(height: 1),
            Expanded(
              child: Center(
                child: Text('Pull down to refresh',
                    style: TextStyle(
                        color: context.springSubInk,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ],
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
  bool _toggledThisDrag = false;
  bool _dragging = false;

  static const double _threshold = 36;

  @override
  void dispose() {
    _spring.dispose();
    super.dispose();
  }

  void _maybeToggle() {
    if (!_toggledThisDrag && _drag.distance > _threshold) {
      _toggledThisDrag = true;
      HapticFeedback.mediumImpact();
      widget.onToggle();
    }
  }

  void _release(Offset velocity) {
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
    HapticFeedback.mediumImpact();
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      onPanStart: (_) {
        _spring.stop();
        setState(() {
          _dragging = true;
          _toggledThisDrag = false;
          _drag = Offset.zero;
        });
      },
      onPanUpdate: (details) {
        setState(() {
          // Follow the finger freely in any direction, with soft
          // resistance past a generous range.
          var next = _drag + details.delta;
          next = Offset(
            next.dx.clamp(-90.0, 90.0),
            next.dy.clamp(-30.0, 110.0),
          );
          _drag = next;
        });
        _maybeToggle();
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
            final angle = (offset.dx / 140).clamp(-0.55, 0.55);
            const anchor = Offset(42, 0);
            final bulbCentre = Offset(42, 96) + offset;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Cord: a line from the top anchor to the bulb, so it
                // stretches and angles wherever the bulb is pulled.
                Positioned.fill(
                  child: CustomPaint(
                    painter: _CordPainter(
                      anchor: anchor,
                      end: bulbCentre - const Offset(0, 30),
                      color: context.springSubInk.withValues(alpha: 0.6),
                    ),
                  ),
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
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 8,
                  child: Text(
                    lit ? 'Pull for night' : 'Pull for day',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: context.springSubInk,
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
