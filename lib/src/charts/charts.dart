import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../buttons/buttons.dart';
import '../core/glass.dart';
import '../core/spring_accessibility.dart';
import '../core/spring_haptics.dart';
import '../core/spring_motion.dart';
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

// ---------------------------------------------------------------------------
// Shared polish helpers (private; public APIs unchanged).
//
// [_solidGradient] keeps every animated decoration a gradient in both
// states, so AnimatedContainer never lerps gradient <-> colour through a
// translucent midpoint where the surface looks like it disappears.
// [_fadeFloor] keeps switcher content at least 35% opaque while it moves,
// and [_reveal] grows/clips expanding content instead of cross-fading it
// through invisible. [_accentInk] is the palette accent that stays
// readable as text/icon ink on glass in both themes.
// ---------------------------------------------------------------------------
LinearGradient _solidGradient(Color color) => LinearGradient(
      colors: [color, color],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

Animation<double> _fadeFloor(Animation<double> animation) =>
    Tween<double>(begin: 0.35, end: 1).animate(animation);

Color _accentInk(BuildContext context) => context.springIsDark
    ? context.springPalette.shades[4]
    : context.springDeep;

Widget _reveal({
  required bool open,
  required Widget child,
  Duration duration = const Duration(milliseconds: 460),
}) {
  return Builder(
    builder: (context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(end: open ? 1 : 0),
    duration: context.springMotion.durationFor(duration),
    curve: Curves.easeOutCubic,
    builder: (context, value, child) {
      final v = value.clamp(0.0, 1.0);
      return ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: v,
          child: Opacity(
            opacity: 0.35 + 0.65 * v,
            child: IgnorePointer(ignoring: v < 0.05, child: child),
          ),
        ),
      );
    },
    // Collapsed content must not stay reachable by screen reader
    // or keyboard while it is clipped to zero height.
    child: ExcludeSemantics(
      excluding: !open,
      child: ExcludeFocus(excluding: !open, child: child),
    ),
    ),
  );
}

// Staggered entrance: rises, settles and never starts invisible.
Widget _riseIn({
  Key? key,
  required int index,
  required Widget child,
}) {
  return Builder(
    builder: (context) => TweenAnimationBuilder<double>(
    key: key,
    tween: Tween<double>(begin: 0, end: 1),
    duration: context.springMotion
        .durationFor(Duration(milliseconds: 520 + index * 90)),
    curve: Curves.easeOutBack,
    builder: (context, value, child) {
      final v = value.clamp(0.0, 1.0);
      return Opacity(
        opacity: 0.35 + 0.65 * v,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - v)),
          child: Transform.scale(scale: 0.96 + 0.04 * v, child: child),
        ),
      );
    },
    child: child,
    ),
  );
}

// ===========================================================================
// 9) GUARDIAN PROFILE CARD
// ===========================================================================
/// A profile card that spring-expands from a pill to full detail.
class GuardianProfileCard extends StatefulWidget {
  const GuardianProfileCard({super.key, this.onCallProfile});

  final VoidCallback? onCallProfile;

  @override
  State<GuardianProfileCard> createState() => _GuardianProfileCardState();
}

class _GuardianProfileCardState extends State<GuardianProfileCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 30,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          _springA11y(
            label: 'Jordan Lee, member, 2 seats, Route 4. '
                '${_open ? 'Expanded' : 'Collapsed'}',
            toggled: _open,
            onActivate: () => setState(() => _open = !_open),
            child: PressScale(
            onTap: () => setState(() => _open = !_open),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: context.springFlood,
                  ),
                  child: const Center(
                    child: Text('P',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jordan Lee',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: context.springInk,
                              fontSize: 17,
                              fontWeight: FontWeight.w900)),
                      Text('Member · 2 seats · Route 4',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: context.springSubInk, fontSize: 12)),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  child: Icon(Icons.keyboard_arrow_down_rounded,
                      color: context.springSubInk),
                ),
              ],
            ),
            ),
          ),
          _reveal(
            open: _open,
            child: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      _stat('128', 'Trips'),
                      _stat('4.9 ★', 'Rating'),
                      _stat('2', 'Seats'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _springA11y(
                    label: 'Call driver',
                    enabled: widget.onCallProfile != null,
                    onActivate: widget.onCallProfile,
                    child: PressScale(
                    // Null callback means disabled, not a dead tap
                    // that still presses and ticks.
                    onTap: widget.onCallProfile,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: context.springFlood,
                        boxShadow: [
                          BoxShadow(
                            color: context.springDeep.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.call_rounded, color: Colors.white, size: 19),
                          SizedBox(width: 8),
                          Text('Call driver',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: context.springSurface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: _accentInk(context))),
            Text(label,
                style: TextStyle(
                    color: context.springSubInk, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A download button with progress ring and saved state.
class LiveDownloadButton extends StatefulWidget {
  const LiveDownloadButton({super.key, this.onSaved});

  final VoidCallback? onSaved;

  @override
  State<LiveDownloadButton> createState() => _LiveDownloadButtonState();
}

class _LiveDownloadButtonState extends State<LiveDownloadButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  void _start() {
    if (_progress.isAnimating) return;
    if (_progress.value >= 1) {
      _progress.reset();
      return;
    }
    _progress.forward().whenComplete(() {
      if (mounted) {
        SpringHaptics.success();
        widget.onSaved?.call();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, child) => _springA11y(
        label: _progress.value >= 1
            ? 'Download saved, tap to reset'
            : _progress.isAnimating
                ? 'Downloading, ${(_progress.value * 100).round()} percent'
                : 'Download pass',
        value: '${(_progress.value * 10).round() * 10} percent',
        enabled: !_progress.isAnimating,
        onActivate: _progress.isAnimating ? null : _start,
        child: child!,
      ),
      child: PressScale(
      onTap: _start,
      child: GlassBox(
        radius: 26,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            AnimatedBuilder(
              animation: _progress,
              builder: (context, _) {
                final done = _progress.value >= 1;
                return SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: _progress.value,
                        strokeWidth: 5,
                        backgroundColor:
                            context.springPrimary.withValues(alpha: 0.15),
                        valueColor: AlwaysStoppedAnimation<Color>(
                            context.springPrimary),
                      ),
                      AnimatedScale(
                        scale: done ? 1.18 : 1,
                        duration: const Duration(milliseconds: 460),
                        curve: Curves.elasticOut,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          transitionBuilder: (child, anim) =>
                              ScaleTransition(
                            scale: Tween<double>(begin: 0.5, end: 1)
                                .animate(anim),
                            child: FadeTransition(
                                opacity: _fadeFloor(anim), child: child),
                          ),
                          child: Icon(
                            done
                                ? Icons.check_rounded
                                : Icons.download_rounded,
                            key: ValueKey<bool>(done),
                            color: done
                                ? SpringColors.success
                                : _accentInk(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(width: 16),
            Expanded(
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, _) {
                  final done = _progress.value >= 1;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        done ? 'Saved ✓' : 'Download your pass',
                        style: TextStyle(
                            color: context.springInk,
                            fontSize: 16,
                            fontWeight: FontWeight.w900),
                      ),
                      Text(
                        done
                            ? 'December pass saved to your device'
                            : _progress.value > 0
                                ? '${(_progress.value * 100).round()}% · December pass · PDF'
                                : 'December pass · PDF · 240 KB',
                        style: TextStyle(
                            color: context.springSubInk, fontSize: 12),
                      ),
                    ],
                  );
                },
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.springSubInk),
          ],
        ),
      ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// An avatar stack that fans out on tap.
class StudentAvatarStack extends StatefulWidget {
  const StudentAvatarStack({super.key});

  @override
  State<StudentAvatarStack> createState() => _StudentAvatarStackState();
}

class _StudentAvatarStackState extends State<StudentAvatarStack> {
  bool _open = false;
  static const _names = ['Emma', 'Liam', 'Noah', 'Sara', 'Mia', 'Ava', 'Lucas'];

  @override
  Widget build(BuildContext context) {
    final shades = [
      context.springPrimary,
      context.springDeep,
      context.springAccent,
      context.springPalette.shades[2],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _springA11y(
          label: 'Route 4 members, 7 members, everyone on board. '
              '${_open ? 'Expanded' : 'Collapsed'}',
          toggled: _open,
          onActivate: () => setState(() => _open = !_open),
          child: PressScale(
          onTap: () => setState(() => _open = !_open),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Fan-out spacing shrinks on narrow widths instead of
              // pushing the last avatar off the card.
              final openStep = constraints.hasBoundedWidth
                  ? ((constraints.maxWidth - 52) / 4).clamp(34.0, 62.0)
                  : 62.0;
              return SizedBox(
            height: 56,
            child: Stack(
              children: [
                for (var i = 0; i < 4; i++)
                  AnimatedPositioned(
                    duration: context.springMotion.durationFor(
                        Duration(milliseconds: 420 + i * 70)),
                    curve: Curves.easeOutBack,
                    left: _open ? i * openStep : i * 34.0,
                    child: _avatar(_names[i][0], shades[i]),
                  ),
                AnimatedPositioned(
                  duration:
                      context.springMotion.durationFor(const Duration(milliseconds: 700)),
                  curve: Curves.easeOutBack,
                  left: _open ? 4 * openStep : 4 * 34.0,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.springSurface,
                      border: Border.all(color: context.springOpaqueCard, width: 3),
                    ),
                    child: Center(
                      child: Text('+3',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: _accentInk(context))),
                    ),
                  ),
                ),
              ],
            ),
              );
            },
          ),
          ),
        ),
        SizedBox(height: 12),
        Text('Route 4 members',
            style: TextStyle(
                color: context.springInk,
                fontWeight: FontWeight.w900,
                fontSize: 15)),
        Text('7 members · everyone is on board',
            style: TextStyle(color: context.springSubInk, fontSize: 12)),
        _reveal(
          open: _open,
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _names.length; i++)
                  _riseIn(
                    key: ValueKey<String>('chip-$_open-$i'),
                    index: i,
                    child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: context.springPrimary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(_names[i],
                        style: TextStyle(
                            color: _accentInk(context),
                            fontWeight: FontWeight.w800,
                            fontSize: 12)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _avatar(String letter, Color color) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: context.springOpaqueCard, width: 3),
        boxShadow: [
          BoxShadow(
            color: context.springDeep.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Center(
        child: Text(letter,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900)),
      ),
    );
  }
}

// ===========================================================================
// 16) BOOKING STEPPER
// ===========================================================================
/// A multi-step booking flow: plan, pay, done.
class BookingStepper extends StatefulWidget {
  const BookingStepper({super.key, this.onBooked});

  final VoidCallback? onBooked;

  @override
  State<BookingStepper> createState() => _BookingStepperState();
}

class _BookingStepperState extends State<BookingStepper> {
  int _step = 0; // 0 Plan, 1 Pay, 2 Done
  static const _labels = ['Plan', 'Pay', 'Done'];

  void _advance() {
    if (_step < 2) {
      setState(() => _step++);
      if (_step == 2) {
        SpringHaptics.success();
        widget.onBooked?.call();
      }
    } else {
      setState(() => _step = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) => Stack(
          children: [
            Positioned(
              left: 26,
              right: 26,
              top: 24,
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: context.springPrimary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Positioned(
              left: 26,
              top: 24,
              child: AnimatedContainer(
                duration: context.springMotion.durationFor(const Duration(milliseconds: 560)),
                curve: Curves.easeOutCubic,
                height: 5,
                // Fill follows the widget width, not the screen, so
                // it lands exactly on the last node in any card.
                width: constraints.hasBoundedWidth
                    ? (constraints.maxWidth - 52) * (_step / 2)
                    : 0,
                decoration: BoxDecoration(
                  gradient: context.springFlood,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 3; i++)
                  Column(
                    children: [
                      AnimatedScale(
                        scale: i == _step ? 1.18 : 1,
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutBack,
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 380),
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: i <= _step
                                ? context.springFlood
                                : _solidGradient(context.springOpaqueCard),
                            border: Border.all(
                              color: i <= _step
                                  ? Colors.white
                                  : context.springPrimary.withValues(alpha: 0.3),
                              width: 2,
                            ),
                            boxShadow: i <= _step
                                ? [
                                    BoxShadow(
                                      color: context.springDeep
                                          .withValues(alpha: 0.35),
                                      blurRadius: 16,
                                      offset: const Offset(0, 7),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 340),
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(
                                scale: Tween<double>(begin: 0.5, end: 1)
                                    .animate(CurvedAnimation(
                                        parent: anim,
                                        curve: Curves.easeOutBack)),
                                child: FadeTransition(
                                    opacity: _fadeFloor(anim), child: child),
                              ),
                              child: i < _step || _step == 2
                                  ? const Icon(Icons.check_rounded,
                                      key: ValueKey<String>('check'),
                                      color: Colors.white)
                                  : Text('${i + 1}',
                                      key: ValueKey<String>('num-$i'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 17,
                                      color: i <= _step
                                          ? Colors.white
                                          : context.springSubInk,
                                    )),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(_labels[i],
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: i <= _step
                                ? _accentInk(context)
                                : context.springSubInk.withValues(alpha: 0.6),
                          )),
                    ],
                  ),
              ],
            ),
          ],
          ),
        ),
        const SizedBox(height: 20),
        _springA11y(
          label: switch (_step) {
            0 => 'Choose a plan, step 1 of 3',
            1 => 'Continue to pay, step 2 of 3',
            _ => 'Booked, view again',
          },
          value: 'Step ${_step + 1} of 3, ${_labels[_step]}',
          onActivate: _advance,
          child: PressScale(
          onTap: _advance,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: _step == 2
                  ? _solidGradient(SpringColors.success)
                  : context.springFlood,
              boxShadow: [
                BoxShadow(
                  color: context.springDeep.withValues(alpha: 0.3),
                  blurRadius: 18,
                  offset: const Offset(0, 9),
                ),
              ],
            ),
            child: Text(
              switch (_step) {
                0 => 'Choose a plan →',
                1 => 'Continue to pay →',
                _ => 'Booked ✓ · View again',
              },
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900),
            ),
          ),
        ),
        ),
      ],
    );
  }
}

// ===========================================================================
// 17) SKELETON → TRIP CARD
// ===========================================================================
/// A shimmering skeleton that morphs into a content card.
class SkeletonTripCard extends StatefulWidget {
  const SkeletonTripCard({super.key});

  @override
  State<SkeletonTripCard> createState() => _SkeletonTripCardState();
}

class _SkeletonTripCardState extends State<SkeletonTripCard>
    with SingleTickerProviderStateMixin {
  bool _loaded = false;
  Timer? _timer;
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _timer?.cancel();
    setState(() => _loaded = false);
    if (!_shimmer.isAnimating) _shimmer.repeat();
    _timer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) {
        // Stop shimmering once content replaces the skeleton.
        _shimmer.stop();
        setState(() => _loaded = true);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isLite(context)) _shimmer.stop();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _shimmer.dispose();
    super.dispose();
  }

  Widget _bone(double width, double height, {double radius = 10}) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, _) {
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment(-1 + _shimmer.value * 2, 0),
              end: Alignment(0 + _shimmer.value * 2, 0),
              colors: context.springIsDark
                  ? [
                      Colors.white.withValues(alpha: 0.08),
                      Colors.white.withValues(alpha: 0.20),
                      Colors.white.withValues(alpha: 0.08),
                    ]
                  : [
                      context.springPrimary.withValues(alpha: 0.10),
                      context.springPrimary.withValues(alpha: 0.22),
                      context.springPrimary.withValues(alpha: 0.10),
                    ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 520),
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: _fadeFloor(animation),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
              child: child,
            ),
          ),
          child: _loaded
              ? GlassBox(
                  key: const ValueKey('trip'),
                  radius: 28,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: context.springFlood,
                            ),
                            child: const Center(
                              child: Text('A',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900)),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Emma · Route 4',
                                    style: TextStyle(
                                        color: context.springInk,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900)),
                                Text('School to home · Seat 3 reserved',
                                    style: TextStyle(
                                        color: context.springSubInk,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: SpringColors.successGreen.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.circle,
                                    size: 8, color: SpringColors.successGreen),
                                SizedBox(width: 5),
                                Text('Live',
                                    style: TextStyle(
                                        color: SpringColors.successGreen,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 14),
                      Text(
                        'Your ride has left the school gate. Alex is driving; your stop is two stops away.',
                        style: TextStyle(
                            color: context.springSubInk, height: 1.45),
                      ),
                    ],
                  ),
                )
              : Container(
                  key: ValueKey('skeleton'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: context.springCard,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                        color: context.springPrimary.withValues(alpha: 0.10)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _bone(50, 50, radius: 999),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _bone(150, 16),
                              const SizedBox(height: 8),
                              _bone(200, 12),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _bone(double.infinity, 13),
                      const SizedBox(height: 8),
                      _bone(230, 13),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 12),
        PressScale(
          onTap: _load,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.refresh_rounded,
                  size: 17, color: _accentInk(context)),
              SizedBox(width: 6),
              Text('Replay loading',
                  style: TextStyle(
                      color: _accentInk(context),
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A bento-style summary grid with an expandable hero card.
class BentoTripSummary extends StatefulWidget {
  const BentoTripSummary({super.key});

  @override
  State<BentoTripSummary> createState() => _BentoTripSummaryState();
}

class _BentoTripSummaryState extends State<BentoTripSummary> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: _springA11y(
                label: 'Next pickup tomorrow morning 7:40 AM at your gate, Route 4. '
                    '${_open ? 'Expanded' : 'Collapsed'}',
                toggled: _open,
                onActivate: () => setState(() => _open = !_open),
                child: PressScale(
                onTap: () => setState(() => _open = !_open),
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 460),
                  curve: Curves.easeOutBack,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: context.springFlood,
                    boxShadow: [
                      BoxShadow(
                        color: context.springDeep.withValues(alpha: 0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Next pickup',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      const Text('Tomorrow morning',
                          style: TextStyle(color: Colors.white, fontSize: 14)),
                      const Text('7:40 AM',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w900)),
                      const Text('At your gate · Route 4',
                          style: TextStyle(color: Colors.white, fontSize: 13)),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topLeft,
                        child: _open
                            ? const SizedBox(width: double.infinity)
                            : Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text('Tap for more detail',
                                    style: TextStyle(
                                        color: context.springAccent,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800)),
                              ),
                      ),
                      _reveal(
                        open: _open,
                        child: const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'The van departs at 7:32 and reaches your gate at 7:40. Seat 3 stays reserved, with Alex driving.',
                            style: TextStyle(color: Colors.white, height: 1.45),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  _tile('Profile', 'Alex', '4.9 ★ · 12 years of experience', index: 1),
                  const SizedBox(height: 12),
                  _tile('Seats', '2 protected', 'Emma · Liam', index: 2),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
                child: _tile('Van', 'SPR-2026', 'White / blue · Live GPS',
                    index: 3)),
            const SizedBox(width: 12),
            Expanded(
                child: _tile('December pass', 'Active ✓', '26 trips remaining',
                    index: 4)),
          ],
        ),
      ],
    );
  }

  Widget _tile(String label, String value, String sub, {int index = 0}) {
    return _riseIn(
      index: index,
      child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.springSurface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  color: context.springSubInk,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6)),
          SizedBox(height: 5),
          Text(value,
              style: TextStyle(
                  color: context.springInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w900)),
          Text(sub,
              style:
                  TextStyle(color: context.springSubInk, fontSize: 11)),
        ],
      ),
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// Two stacked cards with a rotating swap button between them.
class SwapRouteCard extends StatefulWidget {
  const SwapRouteCard({super.key, this.onSwapped});

  final ValueChanged<bool>? onSwapped;

  @override
  State<SwapRouteCard> createState() => _SwapRouteCardState();
}

class _SwapRouteCardState extends State<SwapRouteCard> {
  bool _swapped = false;

  @override
  Widget build(BuildContext context) {
    final top = _swapped
        ? ('School', 'Sunrise School · Gate 2', Icons.school_rounded)
        : ('Home', 'Home gate · 7:40 AM', Icons.home_rounded);
    final bottom = _swapped
        ? ('Home', 'Home gate · 3:15 PM', Icons.home_rounded)
        : ('School', 'Sunrise School · Gate 2', Icons.school_rounded);
    return Stack(
      alignment: Alignment.centerRight,
      children: [
        Column(
          children: [
            _place(top.$1, top.$2, top.$3, 'Pickup'),
            const SizedBox(height: 12),
            _place(bottom.$1, bottom.$2, bottom.$3, 'Drop'),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(right: 18),
          child: _springA11y(
            label: 'Swap pickup and drop',
            toggled: _swapped,
            onActivate: () {
              setState(() => _swapped = !_swapped);
              widget.onSwapped?.call(_swapped);
            },
            child: PressScale(
            onTap: () {
              setState(() => _swapped = !_swapped);
              widget.onSwapped?.call(_swapped);
            },
            child: AnimatedRotation(
              turns: _swapped ? 0.5 : 0,
              duration: Duration(milliseconds: 480),
              curve: Curves.easeOutBack,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: context.springFlood,
                  border: Border.all(color: context.springOpaqueCard, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: context.springDeep.withValues(alpha: 0.40),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.swap_vert_rounded, color: Colors.white),
              ),
            ),
          )),
        ),
      ],
    );
  }

  Widget _place(String title, String sub, IconData icon, String tag) {
    return GlassBox(
      radius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: context.springPrimary.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: _accentInk(context)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: _fadeFloor(animation),
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(0, _swapped ? -0.25 : 0.25),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: Column(
                key: ValueKey<String>(title + tag),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: context.springInk,
                          fontSize: 16,
                          fontWeight: FontWeight.w900)),
                  Text(sub,
                      style: TextStyle(
                          color: context.springSubInk, fontSize: 12)),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: context.springSurface,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(tag,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: _accentInk(context))),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A stat tile with an animated sparkline chart.
class SparklineTile extends StatefulWidget {
  const SparklineTile({
    super.key,
    required this.title,
    required this.value,
    required this.change,
    required this.points,
  });

  final String title;
  final String value;
  final String change;
  final List<double> points;

  @override
  State<SparklineTile> createState() => _SparklineTileState();
}

class _SparklineTileState extends State<SparklineTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final positive = widget.change.startsWith('+');
    return _springA11y(
      label: '${widget.title}, ${widget.value}, ${widget.change}. '
          'Tap to replay chart',
      onActivate: () => _draw.forward(from: 0),
      child: PressScale(
      onTap: () => _draw.forward(from: 0),
      child: GlassBox(
      radius: 26,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(widget.title,
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.springSubInk,
                        fontSize: 12)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (positive ? SpringColors.successGreen : SpringColors.dangerRed)
                      .withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(widget.change,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: positive
                            ? SpringColors.successGreen
                            : SpringColors.dangerRed)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(widget.value,
              style: TextStyle(
                  color: context.springInk,
                  fontSize: 26,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          AnimatedBuilder(
            animation: _draw,
            builder: (context, _) => RepaintBoundary(child: SpringDecorative(child: CustomPaint(
              size: const Size(double.infinity, 52),
              painter: _SparklinePainter(
                widget.points,
                Curves.easeOutCubic.transform(_draw.value),
                primary: context.springPrimary,
                deep: context.springDeep,
                dot: context.springOpaqueCard,
              ),
            ))),
          ),
        ],
      ),
      ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter(
    this.points,
    this.progress, {
    required this.primary,
    required this.deep,
    required this.dot,
  });

  final List<double> points;
  final double progress;
  final Color primary;
  final Color deep;
  final Color dot;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final maxV = points.reduce(math.max);
    final minV = points.reduce(math.min);
    final range = (maxV - minV) == 0 ? 1.0 : maxV - minV;
    Offset at(int i) => Offset(
          size.width * i / (points.length - 1),
          size.height - 6 - (points[i] - minV) / range * (size.height - 14),
        );
    // Fractional head position so the line draws continuously instead of
    // jumping point to point; at least the first segment is always shown.
    final head = 1 + (points.length - 2) * progress.clamp(0.0, 1.0);
    final whole = head.floor().clamp(1, points.length - 1);
    final frac = head - whole;
    final headPoint = whole >= points.length - 1
        ? at(points.length - 1)
        : Offset.lerp(at(whole), at(whole + 1), frac)!;
    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i <= whole; i++) {
      final prev = at(i - 1);
      final point = i == whole && frac > 0 ? headPoint : at(i);
      final midX = (prev.dx + point.dx) / 2;
      line.cubicTo(midX, prev.dy, midX, point.dy, point.dx, point.dy);
      if (point == headPoint && frac > 0) break;
    }
    final area = Path.from(line)
      ..lineTo(headPoint.dx, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            primary.withValues(alpha: 0.30),
            primary.withValues(alpha: 0.03),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..shader = LinearGradient(colors: [primary, deep])
            .createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i <= whole; i++) {
      if (i == whole && frac > 0) break;
      canvas.drawCircle(at(i), 3.2, Paint()..color = dot);
      canvas.drawCircle(
          at(i),
          3.2,
          Paint()
            ..color = deep
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
    // Glowing head dot rides the drawing tip.
    canvas.drawCircle(
        headPoint, 8, Paint()..color = primary.withValues(alpha: 0.30));
    canvas.drawCircle(headPoint, 4, Paint()..color = deep);
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.progress != progress ||
      old.points != points ||
      old.primary != primary ||
      old.deep != deep ||
      old.dot != dot;
}

// ===========================================================================
// 24) PASS BALANCE + FAMILY SPLIT
// ===========================================================================
/// A balance card with contributors and a receipt breakdown.
class PassBalanceSplit extends StatefulWidget {
  const PassBalanceSplit({super.key});

  @override
  State<PassBalanceSplit> createState() => _PassBalanceSplitState();
}

class _PassBalanceSplitState extends State<PassBalanceSplit> {
  int _tripsLeft = 26;
  final List<(String, int)> _paid = [('Dad', 1500), ('Mom', 1000)];

  int get _total => _paid.fold(0, (sum, e) => sum + e.$2);

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 30,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('December pass',
              style: TextStyle(
                  color: context.springSubInk, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              RollingNumber(
                value: _tripsLeft,
                style: TextStyle(
                    color: context.springInk,
                    fontSize: 46,
                    fontWeight: FontWeight.w900),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: 9, left: 6),
                child: Text('trips remaining',
                    style: TextStyle(
                        color: context.springSubInk,
                        fontWeight: FontWeight.w700)),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: SpringColors.successGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text('Active ✓',
                    style: TextStyle(
                        color: SpringColors.successGreen,
                        fontWeight: FontWeight.w900,
                        fontSize: 12)),
              ),
            ],
          ),
          SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              children: [
                Container(height: 10, color: context.springSurface),
                AnimatedFractionallySizedBox(
                  duration: Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  widthFactor: (_tripsLeft / 40).clamp(0.0, 1.0),
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      gradient: context.springFlood,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < _paid.length; i++)
            _riseIn(
              index: i,
              child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: context.springFlood,
                    ),
                    child: Center(
                      child: Text(_paid[i].$1[0],
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('${_paid[i].$1} contributed',
                        style: TextStyle(
                            color: context.springInk,
                            fontWeight: FontWeight.w700)),
                  ),
                  Text('+\$${_paid[i].$2}',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _accentInk(context))),
                ],
              ),
              ),
            ),
          Divider(
              height: 22,
              color: context.springSubInk.withValues(alpha: 0.25)),
          Row(
            children: [
              Icon(Icons.receipt_long_rounded,
                  size: 18, color: context.springSubInk),
              SizedBox(width: 8),
              Expanded(
                child: Text('Named on the receipt · Total \$$_total',
                    style: TextStyle(
                        color: context.springSubInk, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _springA11y(
            label: 'Top up together, add 10 trips',
            value: '$_tripsLeft trips remaining',
            onActivate: () => setState(() => _tripsLeft += 10),
            child: PressScale(
            onTap: () => setState(() => _tripsLeft += 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: context.springFlood,
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 9),
                  ),
                ],
              ),
              child: const Text('Top up together · +10 trips',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w900)),
            ),
          )),
        ],
      ),
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A circular countdown ring with time in the centre.
class CountdownRing extends StatefulWidget {
  const CountdownRing({super.key, this.minutes = 6});

  final int minutes;

  @override
  State<CountdownRing> createState() => _CountdownRingState();
}

class _CountdownRingState extends State<CountdownRing> {
  late int _left = widget.minutes * 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_left <= 0) {
        timer.cancel();
        return;
      }
      setState(() => _left--);
      if (_left <= 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.minutes * 60;
    final text = '${_left ~/ 60}:${(_left % 60).toString().padLeft(2, '0')}';
    return Row(
      children: [
        SizedBox(
          width: 104,
          height: 104,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                      end: total == 0 ? 0 : _left / total),
                  duration: const Duration(milliseconds: 950),
                  curve: Curves.linear,
                  builder: (context, v, _) => CircularProgressIndicator(
                  value: v,
                  strokeWidth: 9,
                  strokeCap: StrokeCap.round,
                  backgroundColor: context.springPrimary.withValues(alpha: 0.14),
                  valueColor:
                      AlwaysStoppedAnimation<Color>(context.springPrimary),
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Per-digit roll: only the changed digit slides.
                  Semantics(
                    label: '$text minutes until pickup',
                    excludeSemantics: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < text.length; i++)
                          SizedBox(
                            width: text[i] == ':' ? 8 : 15,
                            child: AnimatedSwitcher(
                              duration: context.springMotion.durationFor(
                                  const Duration(milliseconds: 340)),
                              layoutBuilder: (current, previous) =>
                                  current ?? const SizedBox.shrink(),
                              transitionBuilder: (child, anim) =>
                                  ClipRect(
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0, 0.45),
                                    end: Offset.zero,
                                  ).animate(CurvedAnimation(
                                    parent: anim,
                                    curve: Curves.easeOutBack,
                                  )),
                                  child: FadeTransition(
                                    opacity: _fadeFloor(anim),
                                    child: child,
                                  ),
                                ),
                              ),
                              child: Text(
                                text[i],
                                key: ValueKey<String>('$i-${text[i]}'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: context.springInk,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w900,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text('MIN',
                      style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.4,
                          color: context.springSubInk,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Time until pickup',
                  style: TextStyle(
                      color: context.springInk,
                      fontSize: 16,
                      fontWeight: FontWeight.w900)),
              Text('On Route 4 — your stop is two stops away',
                  style: TextStyle(color: context.springSubInk, fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }
}

// 54) LIVE ROUTE TIMELINE
/// A live route timeline with a moving marker and ETA.
class LiveRouteTimeline extends StatefulWidget {
  const LiveRouteTimeline({super.key});

  @override
  State<LiveRouteTimeline> createState() => _LiveRouteTimelineState();
}

class _LiveRouteTimelineState extends State<LiveRouteTimeline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _p = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat();
  static const _stops = [
    ('School Gate', '3:05 PM'),
    ('Maple Square', '3:12 PM'),
    ('Central Park', '3:18 PM'),
    ('Home', '3:25 PM'),
  ];

  @override
  void dispose() {
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: AnimatedBuilder(
        animation: _p,
        builder: (context, _) {
          final progress = _p.value;
          final current =
              (progress * _stops.length).floor().clamp(0, _stops.length - 1);
          return Semantics(
            label: 'Route 4 heading home, currently at '
                '${_stops[current].$1}, '
                '${(20 - progress * 20).ceil()} minutes remaining',
            excludeSemantics: true,
            child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: SpringColors.successGreen.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text('● LIVE',
                        style: TextStyle(
                            color: SpringColors.successGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Route 4 · Heading home',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: context.springInk,
                            fontWeight: FontWeight.w900)),
                  ),
                  Text('${(20 - progress * 20).ceil()} min',
                      style: TextStyle(
                          color: _accentInk(context),
                          fontWeight: FontWeight.w900,
                          fontSize: 17)),
                ],
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < _stops.length; i++)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Transform.scale(
                          scale: i == current
                              ? 1 + 0.05 * math.sin(progress * math.pi * 8)
                              : 1,
                          child: AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          width: i == current ? 34 : 24,
                          height: i == current ? 34 : 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: i <= current
                                ? context.springFlood
                                : _solidGradient(context.springSurface),
                          ),
                          child: Icon(
                            i < current
                                ? Icons.check_rounded
                                : (i == current
                                    ? Icons.directions_bus_rounded
                                    : Icons.location_on_rounded),
                            size: i == current ? 19 : 14,
                            color: i <= current
                                ? Colors.white
                                : context.springSubInk.withValues(alpha: 0.5),
                          ),
                          ),
                        ),
                        if (i < _stops.length - 1)
                          SizedBox(
                            width: 3.5,
                            height: 34,
                            child: Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                Container(
                                  width: 3.5,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    color: context.springSurface,
                                  ),
                                ),
                                FractionallySizedBox(
                                  heightFactor: i < current
                                      ? 1
                                      : i == current
                                          ? (progress * _stops.length -
                                                  current)
                                              .clamp(0.0, 1.0)
                                          : 0,
                                  child: Container(
                                    width: 3.5,
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          BorderRadius.circular(999),
                                      gradient: context.springFlood,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(_stops[i].$1,
                                  style: TextStyle(
                                      fontWeight: i == current
                                          ? FontWeight.w900
                                          : FontWeight.w700,
                                      color: i <= current
                                          ? context.springInk
                                          : context.springSubInk)),
                            ),
                            Text(_stops[i].$2,
                                style: TextStyle(
                                    color: context.springSubInk,
                                    fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ],
            ),
          );
        },
      ),
    );
  }
}

/// An expandable price breakdown with a rolling total.
class FareBreakdown extends StatefulWidget {
  const FareBreakdown({super.key});

  @override
  State<FareBreakdown> createState() => _FareBreakdownState();
}

class _FareBreakdownState extends State<FareBreakdown> {
  bool _open = false;
  static const _rows = [
    ('Monthly pass', '\$250'),
    ('Sibling discount', '−\$25'),
    ('Tax (5%)', '\$11'),
  ];

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 26,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _springA11y(
            label: 'Total due 236 dollars. ${_open ? 'Expanded' : 'Collapsed'}',
            toggled: _open,
            onActivate: () => setState(() => _open = !_open),
            child: PressScale(
            onTap: () => setState(() => _open = !_open),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total due',
                          style: TextStyle(
                              color: context.springSubInk, fontSize: 12)),
                      Text('\$236',
                          style: TextStyle(
                              color: context.springInk,
                              fontSize: 27,
                              fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  child: Icon(Icons.keyboard_arrow_down_rounded,
                      color: _accentInk(context)),
                ),
              ],
            ),
          )),
          _reveal(
            open: _open,
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                children: [
                  for (var i = 0; i < _rows.length; i++)
                    _riseIn(
                      key: ValueKey<String>('fare-$_open-$i'),
                      index: i,
                      child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                              child: Text(_rows[i].$1,
                                  style: TextStyle(
                                      color: context.springSubInk))),
                          Text(_rows[i].$2,
                              style: TextStyle(
                                  color: context.springInk,
                                  fontWeight: FontWeight.w800)),
                        ],
                      ),
                      ),
                    ),
                  Divider(
                      height: 22,
                      color: context.springSubInk.withValues(alpha: 0.25)),
                  Row(
                    children: [
                      Expanded(
                          child: Text('December pass',
                              style: TextStyle(
                                  color: context.springInk,
                                  fontWeight: FontWeight.w900))),
                      Text('\$236',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: _accentInk(context))),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A gauge whose needle settles with spring overshoot.
class SpringGauge extends StatefulWidget {
  const SpringGauge({super.key});

  @override
  State<SpringGauge> createState() => _SpringGaugeState();
}

class _SpringGaugeState extends State<SpringGauge> {
  double _value = 0.62;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: _value),
          duration: Duration(milliseconds: 900),
          curve: Curves.easeOutBack,
          builder: (context, value, _) => SizedBox(
            width: (MediaQuery.sizeOf(context).width - 80)
                .clamp(200.0, 250.0),
            height: 165,
            child: RepaintBoundary(child: CustomPaint(
              painter: _GaugePainter(
                value,
                gradient: context.springFlood,
                track: context.springSurface,
                tick: context.springSubInk.withValues(alpha: 0.45),
                needle: context.springAccent,
                hub: context.springDeep,
                hubCore: context.springOpaqueCard,
              ),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${(value.clamp(0.0, 1.0) * 100).round()}',
                        style: TextStyle(
                            color: context.springInk,
                            fontSize: 40,
                            fontWeight: FontWeight.w900)),
                    Text('ON-TIME %',
                        style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w900,
                            color: context.springSubInk)),
                  ],
                ),
              ),
            )),
          ),
        ),
        const SizedBox(height: 12),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: context.springAccent,
            thumbColor: context.springPrimary,
          ),
          child: Slider(
            value: _value,
            label: '${(_value * 100).round()} percent on time',
            semanticFormatterCallback: (v) =>
                '${(v * 100).round()} percent on time',
            onChanged: (v) => setState(() => _value = v),
          ),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(
    this.value, {
    required this.gradient,
    required this.track,
    required this.tick,
    required this.needle,
    required this.hub,
    required this.hubCore,
  });

  final double value;
  final LinearGradient gradient;
  final Color track;
  final Color tick;
  final Color needle;
  final Color hub;
  final Color hubCore;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height - 12);
    final radius = size.width / 2 - 16;
    final rect = Rect.fromCircle(center: centre, radius: radius);
    final v = value.clamp(0.0, 1.0);
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 17
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      rect,
      math.pi,
      math.pi * v,
      false,
      Paint()
        ..shader = gradient.createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 17
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i <= 10; i++) {
      final angle = math.pi + i / 10 * math.pi;
      final major = i % 5 == 0;
      final outer = centre +
          Offset(math.cos(angle) * (radius + (major ? 15 : 12)),
              math.sin(angle) * (radius + (major ? 15 : 12)));
      final inner = centre +
          Offset(math.cos(angle) * (radius + 5),
              math.sin(angle) * (radius + 5));
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = tick
          ..strokeWidth = major ? 2.6 : 1.8
          ..strokeCap = StrokeCap.round,
      );
    }
    final needleAngle = math.pi + v * math.pi;
    final tip = centre +
        Offset(math.cos(needleAngle) * (radius - 24),
            math.sin(needleAngle) * (radius - 24));
    canvas.drawLine(
      centre,
      tip,
      Paint()
        ..color = needle
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(centre, 11, Paint()..color = hub);
    canvas.drawCircle(centre, 5, Paint()..color = hubCore);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value ||
      old.gradient != gradient ||
      old.track != track ||
      old.tick != tick ||
      old.needle != needle ||
      old.hub != hub;
}

/// A flip-clock style MM:SS countdown.
class FlipClock extends StatefulWidget {
  const FlipClock({super.key});

  @override
  State<FlipClock> createState() => _FlipClockState();
}

class _FlipClockState extends State<FlipClock> {
  int _seconds = 372;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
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
    final minutes = (_seconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_seconds % 60).toString().padLeft(2, '0');
    return Semantics(
      label: 'Ride arrives in $minutes minutes $seconds seconds',
      excludeSemantics: true,
      child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _digit(minutes[0]),
            const SizedBox(width: 8),
            _digit(minutes[1]),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9),
              child: AnimatedOpacity(
                opacity: _seconds.isEven ? 1 : 0.35,
                duration: const Duration(milliseconds: 320),
                child: Text(':',
                    style: TextStyle(
                        color: _accentInk(context),
                        fontSize: 38,
                        fontWeight: FontWeight.w900)),
              ),
            ),
            _digit(seconds[0]),
            const SizedBox(width: 8),
            _digit(seconds[1]),
          ],
        ),
        SizedBox(height: 13),
        Text('UNTIL YOUR RIDE ARRIVES',
            style: TextStyle(
                fontSize: 10,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w900,
                color: context.springSubInk)),
      ],
      ),
    );
  }

  Widget _digit(String digit) {
    return Container(
      width: 58,
      height: 76,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [context.springDeep, context.springPrimary],
        ),
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: context.springDeep.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 460),
            transitionBuilder: (child, animation) => RotationXTransition(
              animation: animation,
              child: child,
            ),
            child: Text(digit,
                key: ValueKey<String>(digit),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w900)),
          ),
          Container(
            height: 1.6,
            color: Colors.white.withValues(alpha: 0.16),
          ),
        ],
      ),
    );
  }
}

/// A rotateX transition used by [FlipClock] digits.
class RotationXTransition extends StatelessWidget {
  const RotationXTransition({
    super.key,
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.004)
          ..rotateX((1 - animation.value) * -math.pi / 2),
        child: Opacity(
            opacity: 0.35 + 0.65 * animation.value.clamp(0.0, 1.0),
            child: child),
      ),
      child: child,
    );
  }
}

/// A looping battery charge animation with percentage.
class BatteryCharge extends StatefulWidget {
  const BatteryCharge({super.key});

  @override
  State<BatteryCharge> createState() => _BatteryChargeState();
}

class _BatteryChargeState extends State<BatteryCharge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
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
        final value = Curves.easeInOut.transform(_c.value);
        return Semantics(
          label: 'Battery charging',
          value: '${(value * 100).round()} percent',
          excludeSemantics: true,
          child: RepaintBoundary(
            child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: (MediaQuery.sizeOf(context).width - 90)
                      .clamp(180.0, 230.0),
                  height: 104,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                        color: context.springSubInk.withValues(alpha: 0.35),
                        width: 3),
                  ),
                  child: Stack(
                    children: [
                      FractionallySizedBox(
                        widthFactor: value.clamp(0.04, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(colors: [
                              value < 0.3
                                  ? SpringColors.dangerRed
                                  : SpringColors.successGreen,
                              context.springAccent,
                            ]),
                          ),
                        ),
                      ),
                      Center(
                        child: Transform.scale(
                          scale: 0.9 + 0.25 * value,
                          child: const Icon(Icons.bolt_rounded,
                              color: Colors.white, size: 42),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 12,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.springSubInk.withValues(alpha: 0.35),
                    borderRadius:
                        const BorderRadius.horizontal(right: Radius.circular(7)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('${(value * 100).round()}% Charging',
                style: TextStyle(
                    color: context.springInk,
                    fontSize: 18,
                    fontWeight: FontWeight.w900)),
          ],
            ),
          ),
        );
      },
    );
  }
}

/// Slot-machine rolling digits for amounts.
class SlotOdometer extends StatefulWidget {
  const SlotOdometer({super.key});

  @override
  State<SlotOdometer> createState() => _SlotOdometerState();
}

class _SlotOdometerState extends State<SlotOdometer> {
  int _value = 12480;

  @override
  Widget build(BuildContext context) {
    final digits = _value.toString().padLeft(5, '0');
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('\$',
                style: TextStyle(
                    color: _accentInk(context),
                    fontSize: 34,
                    fontWeight: FontWeight.w900)),
            const SizedBox(width: 8),
            for (var i = 0; i < digits.length; i++)
              SizedBox(
                width: 43,
                height: 66,
                child: AnimatedSwitcher(
                  duration: context.springMotion.durationFor(
                      Duration(milliseconds: 520 + i * 90)),
                  transitionBuilder: (child, animation) => ClipRect(
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, -0.9),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                          parent: animation, curve: Curves.easeOutBack)),
                      child: FadeTransition(opacity: _fadeFloor(animation), child: child),
                    ),
                  ),
                  child: Text(digits[i],
                      // Keyed by digit + position only, so unchanged
                      // digits do not re-roll when the value changes.
                      key: ValueKey<String>('${digits[i]}-$i'),
                      style: TextStyle(
                          color: context.springInk,
                          fontSize: 52,
                          fontWeight: FontWeight.w900)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 15),
        SizedBox(
          width: 220,
          child: SpringActionButton(
            label: '+ Add \$25',
            icon: Icons.add_rounded,
            onTap: () =>
                setState(() => _value = (_value + 2500) % 100000),
          ),
        ),
      ],
    );
  }
}

/// An animated donut chart with tap-to-replay.
class DonutChart extends StatefulWidget {
  const DonutChart({super.key});

  @override
  State<DonutChart> createState() => _DonutChartState();
}

class _DonutChartState extends State<DonutChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  static const _parts = [
    ('Trips', 0.46),
    ('Pass', 0.31),
    ('Extra', 0.23),
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = [
      context.springPrimary,
      context.springAccent,
      context.springPalette.shades[2],
    ];
    return _springA11y(
      label: 'Spending donut, total 842 dollars. Trips 46 percent, '
          'Pass 31 percent, Extra 23 percent. Tap to replay',
      onActivate: () => _c.forward(from: 0),
      child: PressScale(
      onTap: () => _c.forward(from: 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => SizedBox(
              width: (MediaQuery.sizeOf(context).width - 170)
                  .clamp(140.0, 190.0),
              height: (MediaQuery.sizeOf(context).width - 170)
                  .clamp(140.0, 190.0),
              child: RepaintBoundary(child: CustomPaint(
                painter: _DonutPainter(
                    Curves.easeOutBack.transform(_c.value), _parts, colors),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('\$842',
                          style: TextStyle(
                              color: context.springInk,
                              fontSize: 25,
                              fontWeight: FontWeight.w900)),
                      Text('TOTAL',
                          style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.w900,
                              color: context.springSubInk)),
                    ],
                  ),
                ),
              )),
            ),
          ),
          const SizedBox(width: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < _parts.length; i++)
                _riseIn(
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: colors[i],
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                            '${_parts[i].$1}  ${(_parts[i].$2 * 100).round()}%',
                            style: TextStyle(
                                color: context.springInk,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ));
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.t, this.parts, this.colors);

  final double t;
  final List<(String, double)> parts;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
        center: Offset(size.width / 2, size.height / 2),
        radius: size.width / 2 - 17);
    // Track ring stays visible under the sweep in both themes.
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = colors.first.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 30,
    );
    var start = -math.pi / 2;
    for (var i = 0; i < parts.length; i++) {
      final sweep = parts[i].$2 * math.pi * 2 * t.clamp(0.0, 1.0);
      canvas.drawArc(
        rect,
        start + 0.035,
        (sweep - 0.07).clamp(0.0, math.pi * 2),
        false,
        Paint()
          ..color = colors[i % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 30
          ..strokeCap = StrokeCap.round,
      );
      start += parts[i].$2 * math.pi * 2;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.t != t || old.parts != parts || old.colors != colors;
}

/// Bars that grow in stagger, with tap tooltips.
class BarChartGrow extends StatefulWidget {
  const BarChartGrow({super.key});

  @override
  State<BarChartGrow> createState() => _BarChartGrowState();
}

class _BarChartGrowState extends State<BarChartGrow> {
  int _selected = 5;
  static const _values = [42, 68, 51, 83, 62, 96, 74];
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Trips this week',
                    style: TextStyle(
                        color: context.springInk,
                        fontWeight: FontWeight.w900,
                        fontSize: 16)),
              ),
              AnimatedSwitcher(
                duration: context.springMotion.durationFor(const Duration(milliseconds: 300)),
                layoutBuilder: (current, previous) =>
                    current ?? const SizedBox.shrink(),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: _fadeFloor(anim),
                  child: SlideTransition(
                    position: Tween<Offset>(
                            begin: const Offset(0, 0.5), end: Offset.zero)
                        .animate(CurvedAnimation(
                            parent: anim, curve: Curves.easeOutBack)),
                    child: child,
                  ),
                ),
                child: Text('${_values[_selected]} trips',
                    key: ValueKey<int>(_selected),
                    style: TextStyle(
                        color: _accentInk(context),
                        fontSize: 17,
                        fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 140 +
                25 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < _values.length; i++)
                  Expanded(
                    child: _springA11y(
                      label: '${_days[i]}, ${_values[i]} trips',
                      selected: i == _selected,
                      touchTarget: true,
                      onActivate: () => setState(() => _selected = i),
                      child: PressScale(
                      onTap: () => setState(() => _selected = i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AnimatedOpacity(
                            opacity: i == _selected ? 1 : 0.18,
                            duration: const Duration(milliseconds: 300),
                            child: AnimatedScale(
                              scale: i == _selected ? 1 : 0.82,
                              duration: const Duration(milliseconds: 340),
                              curve: Curves.easeOutBack,
                              child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: context.springDeep,
                                borderRadius: BorderRadius.circular(999),
                              ),
                                child: Text('${_values[i]}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          AnimatedContainer(
                            duration: Duration(milliseconds: 650 + i * 80),
                            curve: Curves.easeOutBack,
                            width: 30,
                            height: _values[i] * 1.18,
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(11)),
                              gradient: i == _selected
                                  ? context.springFlood
                                  : LinearGradient(colors: [
                                      context.springPrimary
                                          .withValues(alpha: 0.42),
                                      context.springPrimary
                                          .withValues(alpha: 0.22),
                                    ]),
                            ),
                          ),
                          SizedBox(height: 9),
                          Text(_days[i],
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: i == _selected
                                      ? FontWeight.w900
                                      : FontWeight.w600,
                                  color: context.springSubInk)),
                        ],
                      ),
                    )),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A heatmap calendar whose cells pop in sequence.
class HeatmapCalendar extends StatelessWidget {
  const HeatmapCalendar({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'December activity heatmap, today the 25th highlighted',
      excludeSemantics: true,
      child: GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('December activity',
              style: TextStyle(
                  color: context.springInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 35,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 7,
              crossAxisSpacing: 7,
            ),
            itemBuilder: (context, i) {
              final level = (i * 37 % 5) / 4;
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: context.springMotion.durationFor(
                    Duration(milliseconds: _isLite(context) ? 300 : 420 + i * 28)),
                curve: Curves.easeOutBack,
                builder: (context, value, child) => Transform.scale(
                    scale: 0.35 + 0.65 * value.clamp(0.0, 1.0), child: child),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: i == 24
                        ? context.springFlood
                        : _solidGradient(context.springPrimary
                            .withValues(alpha: 0.12 + level * 0.78)),
                    border: i == 24
                        ? Border.all(color: context.springAccent, width: 2)
                        : null,
                  ),
                  child: i == 24
                      ? const Center(
                          child: Text('25',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900)))
                      : null,
                ),
              );
            },
          ),
          SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Less  ',
                  style: TextStyle(fontSize: 11, color: context.springSubInk)),
              _HeatDot(0.15),
              _HeatDot(0.4),
              _HeatDot(0.65),
              _HeatDot(0.95),
              Text('  More',
                  style: TextStyle(fontSize: 11, color: context.springSubInk)),
            ],
          ),
        ],
      ),
    ));
  }
}

class _HeatDot extends StatelessWidget {
  const _HeatDot(this.alpha);

  final double alpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      margin: const EdgeInsets.symmetric(horizontal: 2.5),
      decoration: BoxDecoration(
        color: context.springPrimary.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}


// ===========================================================================
// CHARTS & NUMBERS — premium additions
// ===========================================================================

/// A smooth area chart you scrub with a finger.
///
/// Dragging (or tapping) anywhere on the plot moves a glowing marker
/// along the curve, a tooltip follows it, and the headline value rolls
/// to the scrubbed point. Release and the marker springs back to the
/// latest value. Colours follow the active [SpringPalette] and both
/// themes; pass [color] to recolour this widget alone.
///
/// ```dart
/// AreaChartScrub(
///   title: 'Revenue',
///   points: [42, 58, 51, 74, 69, 92, 88, 110],
///   labels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun', 'Now'],
///   onScrub: (index, value) => debugPrint('$index: $value'),
/// )
/// ```
class AreaChartScrub extends StatefulWidget {
  /// Creates a scrubbable area chart.
  const AreaChartScrub({
    super.key,
    this.title = 'Revenue',
    this.points = const [42, 58, 51, 74, 69, 92, 88, 110],
    this.labels = const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun', 'Now'],
    this.prefix = r'$',
    this.color,
    this.onScrub,
  });

  /// Headline shown above the value.
  final String title;

  /// Y values, oldest first.
  final List<double> points;

  /// X labels, one per point; missing labels render as empty.
  final List<String> labels;

  /// Prefix for the headline value, for example a currency symbol.
  final String prefix;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  /// Called while scrubbing with the nearest index and its value.
  final void Function(int index, double value)? onScrub;

  @override
  State<AreaChartScrub> createState() => _AreaChartScrubState();
}

class _AreaChartScrubState extends State<AreaChartScrub> {
  int? _active;
  int _lastTick = -1;

  void _select(int index) {
    if (widget.points.isEmpty) return;
    final next = index.clamp(0, widget.points.length - 1);
    if (next == _active && next == _lastTick) return;
    if (next != _lastTick) {
      _lastTick = next;
      SpringHaptics.selection();
    }
    setState(() => _active = next);
    widget.onScrub?.call(next, widget.points[next]);
  }

  void _scrub(Offset local, double width) {
    if (width <= 0 || widget.points.isEmpty) return;
    final t = (local.dx / width).clamp(0.0, 1.0);
    _select((t * (widget.points.length - 1)).round());
  }

  void _endScrub() {
    setState(() => _active = null);
    // Allow the same index to tick again on the next scrub.
    _lastTick = -1;
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        final index = widget.points.isEmpty
            ? 0
            : (_active ?? widget.points.length - 1)
                .clamp(0, widget.points.length - 1);
        final value = widget.points.isEmpty ? 0.0 : widget.points[index];
        final first = widget.points.isEmpty ? 0.0 : widget.points.first;
        final delta = first == 0 ? 0.0 : (value - first) / first * 100;
        return GlassBox(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title,
                            style: TextStyle(
                                color: context.springSubInk,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6)),
                        const SizedBox(height: 2),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: value),
                          duration: const Duration(milliseconds: 380),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, _) => Text(
                            '${widget.prefix}${v.round()}',
                            style: TextStyle(
                                color: context.springInk,
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: (delta >= 0
                              ? SpringColors.success
                              : SpringColors.danger)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${delta >= 0 ? '▲' : '▼'} ${delta.abs().toStringAsFixed(0)}%',
                      style: TextStyle(
                          color: delta >= 0
                              ? SpringColors.success
                              : SpringColors.danger,
                          fontSize: 12,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LayoutBuilder(builder: (context, constraints) {
                final width = constraints.maxWidth;
                return _SpringAdjustable(
                  label: '${widget.title} chart',
                  value: widget.points.isEmpty
                      ? 'No data'
                      : '${index < widget.labels.length ? widget.labels[index] : 'Point ${index + 1}'}, '
                          '${widget.prefix}${value.round()}',
                  increasedValue: widget.points.isEmpty
                      ? 'No data'
                      : '${widget.prefix}${widget.points[(index + 1).clamp(0, widget.points.length - 1)].round()}',
                  decreasedValue: widget.points.isEmpty
                      ? 'No data'
                      : '${widget.prefix}${widget.points[(index - 1).clamp(0, widget.points.length - 1)].round()}',
                  enabled: widget.points.isNotEmpty,
                  onIncrease: () => _select(index + 1),
                  onDecrease: () => _select(index - 1),
                  child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _scrub(d.localPosition, width),
                  onHorizontalDragStart: (d) => _scrub(d.localPosition, width),
                  onHorizontalDragUpdate: (d) =>
                      _scrub(d.localPosition, width),
                  onHorizontalDragEnd: (_) => _endScrub(),
                  onTapUp: (_) => _endScrub(),
                  child: SizedBox(
                    height: 150,
                    width: width,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 1100),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => RepaintBoundary(child: SpringDecorative(child: CustomPaint(
                        painter: _AreaScrubPainter(
                          points: widget.points,
                          progress: t,
                          active: _active,
                          primary: context.springPrimary,
                          deep: context.springDeep,
                          accent: context.springAccent,
                          grid: context.springSubInk.withValues(alpha: 0.16),
                          tooltipBg: context.springIsDark
                              ? Colors.white
                              : context.springDeep,
                          tooltipInk: context.springIsDark
                              ? Colors.black
                              : Colors.white,
                          label: index < widget.labels.length
                              ? widget.labels[index]
                              : '',
                          valueText: '${widget.prefix}${value.round()}',
                        ),
                      ))),
                    ),
                  ),
                ));
              }),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < widget.points.length; i++)
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 280),
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              i == index ? FontWeight.w900 : FontWeight.w600,
                          color: i == index
                              ? _accentInk(context)
                              : context.springSubInk),
                      child: Text(
                          i < widget.labels.length ? widget.labels[i] : ''),
                    ),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _AreaScrubPainter extends CustomPainter {
  _AreaScrubPainter({
    required this.points,
    required this.progress,
    required this.active,
    required this.primary,
    required this.deep,
    required this.accent,
    required this.grid,
    required this.tooltipBg,
    required this.tooltipInk,
    required this.label,
    required this.valueText,
  });

  final List<double> points;
  final double progress;
  final int? active;
  final Color primary;
  final Color deep;
  final Color accent;
  final Color grid;
  final Color tooltipBg;
  final Color tooltipInk;
  final String label;
  final String valueText;

  @override
  void paint(Canvas canvas, Size size) {
    const topPad = 34.0;
    const bottomPad = 8.0;
    final minV = points.reduce(math.min);
    final maxV = points.reduce(math.max);
    final range = (maxV - minV) == 0 ? 1.0 : maxV - minV;
    Offset at(int i) {
      final x = size.width * i / (points.length - 1);
      final norm = (points[i] - minV) / range;
      final y = topPad +
          (size.height - topPad - bottomPad) * (1 - norm * progress);
      return Offset(x, y);
    }

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var g = 0; g < 4; g++) {
      final y = topPad + (size.height - topPad - bottomPad) * g / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < points.length; i++) {
      final p0 = at(i - 1);
      final p1 = at(i);
      final midX = (p0.dx + p1.dx) / 2;
      line.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }
    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            primary.withValues(alpha: 0.38),
            primary.withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );

    final index = active ?? points.length - 1;
    final marker = at(index);
    if (active != null) {
      canvas.drawLine(
        Offset(marker.dx, topPad - 6),
        Offset(marker.dx, size.height),
        Paint()
          ..color = primary.withValues(alpha: 0.35)
          ..strokeWidth = 1.5,
      );
    }
    canvas.drawCircle(marker, 11, Paint()..color = accent.withValues(alpha: 0.35));
    canvas.drawCircle(marker, 6.5, Paint()..color = Colors.white);
    canvas.drawCircle(marker, 4.5, Paint()..color = deep);

    if (active != null) {
      final tp = TextPainter(
        text: TextSpan(
          text: '$label  $valueText',
          style: TextStyle(
              color: tooltipInk, fontSize: 11, fontWeight: FontWeight.w900),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final boxW = tp.width + 20;
      final boxX =
          (marker.dx - boxW / 2).clamp(0.0, math.max(0.0, size.width - boxW)).toDouble();
      final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(boxX, 0, boxW, 26), const Radius.circular(999));
      canvas.drawRRect(rect, Paint()..color = tooltipBg);
      tp.paint(canvas, Offset(boxX + 10, 6));
    }
  }

  @override
  bool shouldRepaint(_AreaScrubPainter old) =>
      old.progress != progress ||
      old.active != active ||
      old.points != points ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent ||
      old.grid != grid ||
      old.label != label ||
      old.valueText != valueText;
}

/// Three concentric activity rings with tap-to-focus legend.
///
/// Each ring sweeps in with a stagger. Tapping a legend row (or a ring)
/// spotlights that metric: the other rings dim, the centre readout
/// rolls to the focused percentage, and tapping again restores all.
/// Colours follow the active [SpringPalette] in both themes.
///
/// ```dart
/// RadialProgressRings(
///   rings: [
///     (label: 'Move', value: 0.82),
///     (label: 'Exercise', value: 0.64),
///     (label: 'Stand', value: 0.45),
///   ],
/// )
/// ```
class RadialProgressRings extends StatefulWidget {
  /// Creates concentric progress rings.
  const RadialProgressRings({
    super.key,
    this.title = 'Today',
    this.rings = const [
      (label: 'Move', value: 0.82),
      (label: 'Exercise', value: 0.64),
      (label: 'Stand', value: 0.45),
    ],
    this.color,
    this.onFocus,
  });

  /// Heading above the legend.
  final String title;

  /// Ring metrics, outermost first; values are fractions from 0 to 1.
  final List<({String label, double value})> rings;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  /// Called with the focused ring index, or null when focus clears.
  final void Function(int? index)? onFocus;

  @override
  State<RadialProgressRings> createState() => _RadialProgressRingsState();
}

class _RadialProgressRingsState extends State<RadialProgressRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();
  int? _focus;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle(int i) {
    SpringHaptics.selection();
    setState(() => _focus = _focus == i ? null : i);
    widget.onFocus?.call(_focus);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        final colors = [
          context.springPrimary,
          context.springAccent,
          SpringColors.success,
        ];
        final shown = _focus == null
            ? widget.rings.fold<double>(0, (s, r) => s + r.value) /
                widget.rings.length
            : widget.rings[_focus!].value;
        return GlassBox(
          radius: 30,
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => _c.forward(from: 0),
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) => SizedBox(
                    width: 168,
                    height: 168,
                    child: RepaintBoundary(child: CustomPaint(
                      painter: _RingsPainter(
                        rings: widget.rings,
                        colors: colors,
                        track: context.springSubInk.withValues(alpha: 0.14),
                        progress: Curves.easeOutCubic.transform(_c.value),
                        focus: _focus,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(end: shown * 100),
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutBack,
                              builder: (context, v, _) => Text(
                                '${v.round()}%',
                                style: TextStyle(
                                    color: context.springInk,
                                    fontSize: 27,
                                    fontWeight: FontWeight.w900),
                              ),
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 320),
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                opacity: _fadeFloor(anim),
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                          begin: const Offset(0, 0.6),
                                          end: Offset.zero)
                                      .animate(CurvedAnimation(
                                          parent: anim,
                                          curve: Curves.easeOutBack)),
                                  child: child,
                                ),
                              ),
                              child: Text(
                                _focus == null
                                    ? 'AVERAGE'
                                    : widget.rings[_focus!].label
                                        .toUpperCase(),
                                key: ValueKey<int?>(_focus),
                                style: TextStyle(
                                    color: context.springSubInk,
                                    fontSize: 9,
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w900),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title,
                        style: TextStyle(
                            color: context.springInk,
                            fontSize: 17,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text('Tap a ring to focus',
                        style: TextStyle(
                            color: context.springSubInk, fontSize: 11.5)),
                    const SizedBox(height: 12),
                    for (var i = 0; i < widget.rings.length; i++)
                      _springA11y(
                        label: '${widget.rings[i].label}, '
                            '${(widget.rings[i].value.clamp(0.0, 1.0) * 100).round()} percent',
                        selected: _focus == i,
                        touchTarget: true,
                        onActivate: () => _toggle(i),
                        child: PressScale(
                        onTap: () => _toggle(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeOutBack,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: _focus == i
                                ? colors[i % colors.length]
                                    .withValues(alpha: 0.16)
                                : context.springSurface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _focus == i
                                  ? colors[i % colors.length]
                                  : Colors.transparent,
                              width: 1.4,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 11,
                                height: 11,
                                decoration: BoxDecoration(
                                  color: colors[i % colors.length],
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(widget.rings[i].label,
                                    style: TextStyle(
                                        color: context.springInk,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13)),
                              ),
                              Text(
                                  '${(widget.rings[i].value * 100).round()}%',
                                  style: TextStyle(
                                      color: context.springSubInk,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13)),
                            ],
                          ),
                        ),
                      )),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter({
    required this.rings,
    required this.colors,
    required this.track,
    required this.progress,
    required this.focus,
  });

  final List<({String label, double value})> rings;
  final List<Color> colors;
  final Color track;
  final double progress;
  final int? focus;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < rings.length; i++) {
      final radius = size.width / 2 - 13 - i * 24;
      if (radius <= 8) break;
      final rect = Rect.fromCircle(center: centre, radius: radius);
      final dimmed = focus != null && focus != i;
      canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = track
          ..style = PaintingStyle.stroke
          ..strokeWidth = 15,
      );
      final local =
          ((progress - i * 0.14) / 0.72).clamp(0.0, 1.0);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * rings[i].value.clamp(0.0, 1.0) * local,
        false,
        Paint()
          ..color = colors[i % colors.length]
              .withValues(alpha: dimmed ? 0.22 : 1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = focus == i ? 18 : 15
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.progress != progress ||
      old.focus != focus ||
      old.rings != rings ||
      old.colors != colors ||
      old.track != track;
}

/// A stacked bar chart whose selected day expands into a breakdown.
///
/// Bars grow in with a stagger, each split into three stacked
/// segments. Tapping a day lifts it, shows its total, and springs a
/// legend row underneath with the segment split for that day.
/// Colours follow the active [SpringPalette] in both themes.
///
/// ```dart
/// StackedBarChart(title: 'Weekly activity')
/// ```
class StackedBarChart extends StatefulWidget {
  /// Creates a stacked bar chart.
  const StackedBarChart({
    super.key,
    this.title = 'Weekly activity',
    this.segments = const ['Focus', 'Meetings', 'Breaks'],
    this.days = const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    this.data = const [
      [5.0, 2.0, 1.0],
      [4.0, 3.5, 1.5],
      [6.0, 1.5, 1.0],
      [3.5, 4.0, 2.0],
      [5.5, 2.5, 1.0],
      [2.0, 0.5, 3.0],
      [1.5, 0.5, 3.5],
    ],
    this.unit = 'h',
    this.color,
    this.onSelect,
  });

  /// Heading above the chart.
  final String title;

  /// Segment names, bottom segment first.
  final List<String> segments;

  /// Day labels, one per bar.
  final List<String> days;

  /// Per-day segment values; `data[day][segment]`.
  final List<List<double>> data;

  /// Unit suffix used in the breakdown, for example `h`.
  final String unit;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  /// Called with the tapped day index.
  final void Function(int index)? onSelect;

  @override
  State<StackedBarChart> createState() => _StackedBarChartState();
}

class _StackedBarChartState extends State<StackedBarChart> {
  int _selected = 2;

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        final colors = [
          context.springPrimary,
          context.springAccent,
          SpringColors.success,
        ];
        var maxTotal = 0.0;
        for (final day in widget.data) {
          maxTotal = math.max(maxTotal, day.fold<double>(0, (s, v) => s + v));
        }
        if (maxTotal == 0) maxTotal = 1;
        final selected = widget.data.isEmpty
            ? 0
            : _selected.clamp(0, widget.data.length - 1);
        final selectedDay =
            widget.data.isEmpty ? const <double>[] : widget.data[selected];
        final total = selectedDay.fold<double>(0, (s, v) => s + v);
        return GlassBox(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(widget.title,
                        style: TextStyle(
                            color: context.springInk,
                            fontSize: 16,
                            fontWeight: FontWeight.w900)),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: _fadeFloor(anim),
                      child: SlideTransition(
                        position: Tween<Offset>(
                                begin: const Offset(0, 0.5), end: Offset.zero)
                            .animate(anim),
                        child: child,
                      ),
                    ),
                    child: Text(
                      '${widget.days.isEmpty ? '' : widget.days[selected.clamp(0, widget.days.length - 1)]} · ${total.toStringAsFixed(1)}${widget.unit}',
                      key: ValueKey<int>(_selected),
                      style: TextStyle(
                          color: _accentInk(context),
                          fontSize: 15,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 168,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var d = 0; d < widget.data.length; d++)
                      Expanded(
                        child: _springA11y(
                          label: '${d < widget.days.length ? widget.days[d] : 'Day ${d + 1}'}, '
                              '${widget.data[d].fold<double>(0, (sum, v) => sum + v).toStringAsFixed(1)}${widget.unit}',
                          selected: d == selected,
                          touchTarget: true,
                          onActivate: () {
                            if (d != _selected) SpringHaptics.selection();
                            setState(() => _selected = d);
                            widget.onSelect?.call(d);
                          },
                          child: PressScale(
                          onTap: () {
                            setState(() => _selected = d);
                            widget.onSelect?.call(d);
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              AnimatedOpacity(
                                opacity: d == _selected ? 1 : 0.18,
                                duration: const Duration(milliseconds: 260),
                                child: Icon(Icons.arrow_drop_down_rounded,
                                    size: 20, color: _accentInk(context)),
                              ),
                              TweenAnimationBuilder<double>(
                                tween: Tween<double>(begin: 0, end: 1),
                                duration:
                                    Duration(milliseconds: 700 + d * 90),
                                curve: Curves.easeOutBack,
                                builder: (context, t, _) {
                                  final dayTotal = widget.data[d]
                                      .fold<double>(0, (s, v) => s + v);
                                  final barH =
                                      118 * (dayTotal / maxTotal) * t;
                                  return AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 340),
                                    curve: Curves.easeOutBack,
                                    width: d == _selected ? 38 : 30,
                                    height: math.max(barH, 4),
                                    child: ClipRRect(
                                      borderRadius:
                                          BorderRadius.circular(11),
                                      child: Column(
                                        verticalDirection:
                                            VerticalDirection.up,
                                        children: [
                                          for (var s = 0;
                                              s < widget.data[d].length;
                                              s++)
                                            Container(
                                              height: dayTotal == 0
                                                  ? 0
                                                  : barH *
                                                      widget.data[d][s] /
                                                      dayTotal,
                                              color: colors[s % colors.length]
                                                  .withValues(
                                                      alpha: d == _selected
                                                          ? 1
                                                          : 0.45),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                              Text(widget.days[d],
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: d == _selected
                                          ? FontWeight.w900
                                          : FontWeight.w600,
                                      color: d == _selected
                                          ? _accentInk(context)
                                          : context.springSubInk)),
                            ],
                          ),
                        )),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: _fadeFloor(anim),
                  child: SlideTransition(
                    position: Tween<Offset>(
                            begin: const Offset(0, 0.35), end: Offset.zero)
                        .animate(CurvedAnimation(
                            parent: anim, curve: Curves.easeOutBack)),
                    child: child,
                  ),
                ),
                child: Wrap(
                  key: ValueKey<int>(_selected),
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var s = 0; s < widget.segments.length; s++)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: colors[s % colors.length]
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: colors[s % colors.length],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              '${widget.segments[s]} ${s < selectedDay.length ? selectedDay[s].toStringAsFixed(1) : '0'}${widget.unit}',
                              style: TextStyle(
                                  color: context.springInk,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

/// A radar (spider) chart that morphs between two data sets.
///
/// Toggle "Now / Before" and the polygon springs from one shape to the
/// other while vertex dots pulse. Tapping an axis label spotlights
/// that skill with its score. Colours follow the active
/// [SpringPalette] in both themes.
///
/// ```dart
/// RadarChartPulse(
///   axes: ['Speed', 'Focus', 'Memory', 'Logic', 'Calm', 'Energy'],
///   current: [0.9, 0.7, 0.8, 0.65, 0.75, 0.85],
///   previous: [0.6, 0.55, 0.7, 0.5, 0.6, 0.65],
/// )
/// ```
class RadarChartPulse extends StatefulWidget {
  /// Creates a morphing radar chart.
  const RadarChartPulse({
    super.key,
    this.title = 'Skill balance',
    this.axes = const ['Speed', 'Focus', 'Memory', 'Logic', 'Calm', 'Energy'],
    this.current = const [0.9, 0.7, 0.8, 0.65, 0.75, 0.85],
    this.previous = const [0.6, 0.55, 0.7, 0.5, 0.6, 0.65],
    this.currentLabel = 'Now',
    this.previousLabel = 'Before',
    this.color,
  });

  /// Heading above the chart.
  final String title;

  /// Axis names around the radar.
  final List<String> axes;

  /// Current values per axis, fractions from 0 to 1.
  final List<double> current;

  /// Previous values per axis, fractions from 0 to 1.
  final List<double> previous;

  /// Toggle label for [current].
  final String currentLabel;

  /// Toggle label for [previous].
  final String previousLabel;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  @override
  State<RadarChartPulse> createState() => _RadarChartPulseState();
}

class _RadarChartPulseState extends State<RadarChartPulse> {
  bool _now = true;
  int? _axis;

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        final values = _now ? widget.current : widget.previous;
        return GlassBox(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(widget.title,
                        style: TextStyle(
                            color: context.springInk,
                            fontSize: 16,
                            fontWeight: FontWeight.w900)),
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: context.springSurface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final now in [true, false])
                          _springA11y(
                            label: now ? widget.currentLabel : widget.previousLabel,
                            selected: _now == now,
                            touchTarget: true,
                            onActivate: () => setState(() => _now = now),
                            child: PressScale(
                            onTap: () => setState(() => _now = now),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 340),
                              curve: Curves.easeOutBack,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                gradient: _now == now
                                    ? context.springFlood
                                    : _solidGradient(context.springSurface),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                now
                                    ? widget.currentLabel
                                    : widget.previousLabel,
                                style: TextStyle(
                                    color: _now == now
                                        ? Colors.white
                                        : context.springSubInk,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900),
                              ),
                            ),
                          )),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: _now ? 1 : 0),
                duration: const Duration(milliseconds: 750),
                curve: Curves.easeOutBack,
                builder: (context, t, _) {
                  final mixed = [
                    for (var i = 0; i < widget.axes.length; i++)
                      (i < widget.previous.length
                              ? widget.previous[i]
                              : 0.0) +
                          ((i < widget.current.length
                                  ? widget.current[i]
                                  : 0.0) -
                              (i < widget.previous.length
                                  ? widget.previous[i]
                                  : 0.0)) *
                              t,
                  ];
                  return SizedBox(
                    height: 230,
                    width: double.infinity,
                    child: RepaintBoundary(child: SpringDecorative(child: CustomPaint(
                      painter: _RadarPainter(
                        values: mixed,
                        ghost: widget.previous,
                        primary: context.springPrimary,
                        deep: context.springDeep,
                        accent: context.springAccent,
                        grid: context.springSubInk.withValues(alpha: 0.22),
                        highlight: _axis,
                      ),
                    ))),
                  );
                },
              ),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < widget.axes.length; i++)
                    PressScale(
                      onTap: () => setState(
                          () => _axis = _axis == i ? null : i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: _axis == i
                              ? context.springAccent.withValues(alpha: 0.25)
                              : context.springSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _axis == i
                                ? context.springAccent
                                : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          '${widget.axes[i]} ${((i < values.length ? values[i] : 0.0) * 100).round()}',
                          style: TextStyle(
                              color: context.springInk,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.values,
    required this.ghost,
    required this.primary,
    required this.deep,
    required this.accent,
    required this.grid,
    required this.highlight,
  });

  final List<double> values;
  final List<double> ghost;
  final Color primary;
  final Color deep;
  final Color accent;
  final Color grid;
  final int? highlight;

  Offset _point(Offset centre, double radius, int i, double v) {
    final angle = -math.pi / 2 + i * math.pi * 2 / values.length;
    return centre +
        Offset(math.cos(angle), math.sin(angle)) * radius * v.clamp(0.0, 1.0);
  }

  Path _polygon(Offset centre, double radius, List<double> vals) {
    final path = Path();
    for (var i = 0; i < vals.length; i++) {
      final p = _point(centre, radius, i, vals[i]);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 14;
    for (var ring = 1; ring <= 4; ring++) {
      canvas.drawPath(
        _polygon(centre, radius,
            List<double>.filled(values.length, ring / 4)),
        Paint()
          ..color = grid
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    for (var i = 0; i < values.length; i++) {
      canvas.drawLine(
        centre,
        _point(centre, radius, i, 1),
        Paint()
          ..color = highlight == i ? accent : grid
          ..strokeWidth = highlight == i ? 2.4 : 1,
      );
    }
    canvas.drawPath(
      _polygon(centre, radius, ghost),
      Paint()
        ..color = accent.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    final shape = _polygon(centre, radius, values);
    canvas.drawPath(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primary.withValues(alpha: 0.45),
            deep.withValues(alpha: 0.18),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < values.length; i++) {
      final p = _point(centre, radius, i, values[i]);
      canvas.drawCircle(p, highlight == i ? 9 : 6,
          Paint()..color = (highlight == i ? accent : primary).withValues(alpha: 0.35));
      canvas.drawCircle(p, highlight == i ? 5 : 3.6,
          Paint()..color = highlight == i ? accent : deep);
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) =>
      old.values != values ||
      old.ghost != ghost ||
      old.highlight != highlight ||
      old.primary != primary ||
      old.deep != deep ||
      old.accent != accent ||
      old.grid != grid;
}

/// A big number that counts, steps, and reports its delta.
///
/// The value tweens whenever it changes — tap the plus/minus steppers
/// (long-press to jump by ten) and the headline counts to the new
/// total while a delta pill flips green or red against the starting
/// value. Colours follow the active [SpringPalette] in both themes.
///
/// ```dart
/// NumberTickerDelta(
///   label: 'Steps today',
///   initialValue: 8432,
///   step: 250,
///   onChanged: (v) => debugPrint('$v'),
/// )
/// ```
class NumberTickerDelta extends StatefulWidget {
  /// Creates a counting number with steppers.
  const NumberTickerDelta({
    super.key,
    this.label = 'Steps today',
    this.initialValue = 8432,
    this.step = 250,
    this.suffix = '',
    this.color,
    this.onChanged,
  });

  /// Caption above the number.
  final String label;

  /// Starting value; also the baseline for the delta pill.
  final int initialValue;

  /// Amount each stepper tap adds or removes (long-press: ten steps).
  final int step;

  /// Suffix after the number, for example ` pts`.
  final String suffix;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  /// Called with the new value after every step.
  final void Function(int value)? onChanged;

  @override
  State<NumberTickerDelta> createState() => _NumberTickerDeltaState();
}

class _NumberTickerDeltaState extends State<NumberTickerDelta> {
  late int _value = widget.initialValue;

  String _format(int v) {
    final digits = v.abs().toString();
    final buffer = StringBuffer(v < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  void _bump(int steps) {
    SpringHaptics.selection();
    setState(() => _value += steps * widget.step);
    widget.onChanged?.call(_value);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        final delta = _value - widget.initialValue;
        final up = delta >= 0;
        return GlassBox(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.label.toUpperCase(),
                        style: TextStyle(
                            color: context.springSubInk,
                            fontSize: 11,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: _value.toDouble()),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => Text(
                        '${_format(v.round())}${widget.suffix}',
                        style: TextStyle(
                            color: context.springInk,
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 320),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: (delta == 0
                                ? context.springSubInk
                                : up
                                    ? SpringColors.success
                                    : SpringColors.danger)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        delta == 0
                            ? 'No change yet — tap +'
                            : '${up ? '▲' : '▼'} ${_format(delta.abs())} vs start',
                        style: TextStyle(
                            color: delta == 0
                                ? context.springSubInk
                                : up
                                    ? SpringColors.success
                                    : SpringColors.danger,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  _stepButton(context, Icons.add_rounded, 1, filled: true),
                  const SizedBox(height: 10),
                  _stepButton(context, Icons.remove_rounded, -1),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _stepButton(BuildContext context, IconData icon, int dir,
      {bool filled = false}) {
    return _springA11y(
      label: dir > 0
          ? 'Increase by ${widget.step}, long press for ${widget.step * 10}'
          : 'Decrease by ${widget.step}, long press for ${widget.step * 10}',
      value: _format(_value),
      onActivate: () => _bump(dir),
      child: GestureDetector(
      onLongPress: () => _bump(dir * 10),
      child: PressScale(
        onTap: () => _bump(dir),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            gradient: filled
                ? context.springFlood
                : _solidGradient(context.springSurface),
            borderRadius: BorderRadius.circular(18),
            boxShadow: filled
                ? [
                    BoxShadow(
                      color: context.springDeep.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : null,
          ),
          child: Icon(icon,
              color: filled ? Colors.white : context.springInk, size: 24),
        ),
      ),
    ));
  }
}

/// A candlestick chart with tap/drag OHLC readout.
///
/// Candles spring in from the baseline; tapping or dragging across
/// them spotlights one candle and the header rolls to its open, high,
/// low and close. Up candles use the success colour, down candles the
/// danger colour, everything else follows the active [SpringPalette]
/// in both themes.
///
/// ```dart
/// CandlestickChart(title: 'SPRING · 1D')
/// ```
class CandlestickChart extends StatefulWidget {
  /// Creates a candlestick chart.
  const CandlestickChart({
    super.key,
    this.title = 'SPRING · 1D',
    this.candles = const [
      (open: 42.0, high: 48.0, low: 40.0, close: 47.0),
      (open: 47.0, high: 50.0, low: 44.0, close: 45.0),
      (open: 45.0, high: 54.0, low: 44.0, close: 53.0),
      (open: 53.0, high: 56.0, low: 49.0, close: 51.0),
      (open: 51.0, high: 60.0, low: 50.0, close: 59.0),
      (open: 59.0, high: 63.0, low: 55.0, close: 57.0),
      (open: 57.0, high: 66.0, low: 56.0, close: 65.0),
      (open: 65.0, high: 68.0, low: 61.0, close: 63.0),
      (open: 63.0, high: 72.0, low: 62.0, close: 71.0),
      (open: 71.0, high: 74.0, low: 67.0, close: 69.0),
    ],
    this.color,
    this.onSelect,
  });

  /// Heading above the chart, for example a symbol and range.
  final String title;

  /// OHLC candles, oldest first.
  final List<({double open, double high, double low, double close})> candles;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  /// Called with the spotlighted candle index.
  final void Function(int index)? onSelect;

  @override
  State<CandlestickChart> createState() => _CandlestickChartState();
}

class _CandlestickChartState extends State<CandlestickChart> {
  late int _selected = widget.candles.length - 1;

  void _select(int i) {
    if (widget.candles.isEmpty) return;
    final next = i.clamp(0, widget.candles.length - 1);
    if (next == _selected) return;
    SpringHaptics.selection();
    setState(() => _selected = next);
    widget.onSelect?.call(next);
  }

  void _pick(Offset local, double width) {
    if (width <= 0 || widget.candles.isEmpty) return;
    _select((local.dx / width * widget.candles.length).floor());
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        final selected = widget.candles.isEmpty
            ? 0
            : _selected.clamp(0, widget.candles.length - 1);
        final candle = widget.candles.isEmpty
            ? (open: 0.0, high: 0.0, low: 0.0, close: 0.0)
            : widget.candles[selected];
        final up = candle.close >= candle.open;
        final change = candle.open == 0
            ? 0.0
            : (candle.close - candle.open) / candle.open * 100;
        return GlassBox(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title,
                            style: TextStyle(
                                color: context.springSubInk,
                                fontSize: 11.5,
                                letterSpacing: 0.8,
                                fontWeight: FontWeight.w900)),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: candle.close),
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, _) => Text(
                            '\$${v.toStringAsFixed(2)}',
                            style: TextStyle(
                                color: context.springInk,
                                fontSize: 28,
                                fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: (up
                              ? SpringColors.success
                              : SpringColors.danger)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${up ? '▲' : '▼'} ${change.abs().toStringAsFixed(1)}%',
                      style: TextStyle(
                          color: up
                              ? SpringColors.success
                              : SpringColors.danger,
                          fontSize: 12,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LayoutBuilder(builder: (context, constraints) {
                final width = constraints.maxWidth;
                return _SpringAdjustable(
                  label: '${widget.title} candlestick chart',
                  value: widget.candles.isEmpty
                      ? 'No data'
                      : 'Candle ${selected + 1} of ${widget.candles.length}, '
                          'close ${candle.close.toStringAsFixed(2)}, '
                          '${up ? 'up' : 'down'} ${change.abs().toStringAsFixed(1)} percent',
                  increasedValue: 'Next candle',
                  decreasedValue: 'Previous candle',
                  enabled: widget.candles.isNotEmpty,
                  onIncrease: () => _select(selected + 1),
                  onDecrease: () => _select(selected - 1),
                  child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _pick(d.localPosition, width),
                  onHorizontalDragStart: (d) => _pick(d.localPosition, width),
                  onHorizontalDragUpdate: (d) => _pick(d.localPosition, width),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, _) => SizedBox(
                      height: 170,
                      width: width,
                      child: RepaintBoundary(child: SpringDecorative(child: CustomPaint(
                        painter: _CandlePainter(
                          candles: widget.candles,
                          selected: _selected,
                          progress: t,
                          upColor: SpringColors.success,
                          downColor: SpringColors.danger,
                          grid: context.springSubInk.withValues(alpha: 0.16),
                          accent: context.springAccent,
                        ),
                      ))),
                    ),
                  ),
                ));
              }),
              const SizedBox(height: 12),
              Row(
                children: [
                  _ohlc(context, 'Open', candle.open),
                  _ohlc(context, 'High', candle.high),
                  _ohlc(context, 'Low', candle.low),
                  _ohlc(context, 'Close', candle.close),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _ohlc(BuildContext context, String label, double value) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: context.springSurface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(label.toUpperCase(),
                style: TextStyle(
                    color: context.springSubInk,
                    fontSize: 9,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: value),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text(v.toStringAsFixed(1),
                  style: TextStyle(
                      color: context.springInk,
                      fontSize: 14,
                      fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CandlePainter extends CustomPainter {
  _CandlePainter({
    required this.candles,
    required this.selected,
    required this.progress,
    required this.upColor,
    required this.downColor,
    required this.grid,
    required this.accent,
  });

  final List<({double open, double high, double low, double close})> candles;
  final int selected;
  final double progress;
  final Color upColor;
  final Color downColor;
  final Color grid;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    var minV = double.infinity;
    var maxV = double.negativeInfinity;
    for (final c in candles) {
      minV = math.min(minV, c.low);
      maxV = math.max(maxV, c.high);
    }
    final range = (maxV - minV) == 0 ? 1.0 : maxV - minV;
    double y(double v) =>
        10 + (size.height - 20) * (1 - (v - minV) / range);
    for (var g = 0; g < 4; g++) {
      final gy = 10 + (size.height - 20) * g / 3;
      canvas.drawLine(Offset(0, gy), Offset(size.width, gy),
          Paint()..color = grid..strokeWidth = 1);
    }
    final slot = size.width / candles.length;
    for (var i = 0; i < candles.length; i++) {
      final c = candles[i];
      final up = c.close >= c.open;
      final color = up ? upColor : downColor;
      final local = ((progress - i * 0.05) / 0.6).clamp(0.0, 1.0);
      final cx = slot * (i + 0.5);
      final bodyW = math.min(slot * 0.52, 26.0) * (i == selected ? 1.25 : 1);
      final alpha = i == selected ? 1.0 : 0.55;
      if (i == selected) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(slot * i + 3, 0, slot - 6, size.height),
            const Radius.circular(14),
          ),
          Paint()..color = accent.withValues(alpha: 0.16),
        );
      }
      canvas.drawLine(
        Offset(cx, y(c.high) + (size.height - y(c.high)) * (1 - local)),
        Offset(cx, y(c.low)),
        Paint()
          ..color = color.withValues(alpha: alpha)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
      final top = y(math.max(c.open, c.close));
      final bottom = y(math.min(c.open, c.close));
      final grownTop = bottom - (bottom - top) * local;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - bodyW / 2, grownTop, bodyW,
              math.max(bottom - grownTop, 4)),
          const Radius.circular(5),
        ),
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_CandlePainter old) =>
      old.selected != selected ||
      old.progress != progress ||
      old.candles != candles ||
      old.upColor != upColor ||
      old.downColor != downColor ||
      old.grid != grid ||
      old.accent != accent;
}

// ===========================================================================
// CARDS — premium additions
// ===========================================================================

/// A card you swipe sideways to reveal actions.
///
/// Dragging slides the card with rubber-band resistance, uncovering
/// Done on the left and Archive on the right; passing the threshold
/// snaps it open, tapping an action (or swiping back) springs it
/// shut. Colours follow the active [SpringPalette] in both themes.
///
/// ```dart
/// SwipeActionCard(
///   title: 'Design review',
///   subtitle: 'Today · 4:30 PM · Studio',
///   onDone: () {},
///   onArchive: () {},
/// )
/// ```
class SwipeActionCard extends StatefulWidget {
  /// Creates a swipe-to-reveal action card.
  const SwipeActionCard({
    super.key,
    this.title = 'Design review',
    this.subtitle = 'Today · 4:30 PM · Studio',
    this.icon = Icons.event_rounded,
    this.doneLabel = 'Done',
    this.archiveLabel = 'Archive',
    this.color,
    this.onDone,
    this.onArchive,
    this.onTap,
  });

  /// Card headline.
  final String title;

  /// Card supporting line.
  final String subtitle;

  /// Leading icon inside the gradient tile.
  final IconData icon;

  /// Label of the left (swipe-right) action.
  final String doneLabel;

  /// Label of the right (swipe-left) action.
  final String archiveLabel;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  /// Called when the Done action is tapped.
  final VoidCallback? onDone;

  /// Called when the Archive action is tapped.
  final VoidCallback? onArchive;

  /// Called when the closed card itself is tapped.
  final VoidCallback? onTap;

  @override
  State<SwipeActionCard> createState() => _SwipeActionCardState();
}

class _SwipeActionCardState extends State<SwipeActionCard> {
  static const _reveal = 104.0;
  double _dx = 0;
  bool _dragging = false;

  void _settle() {
    setState(() {
      _dragging = false;
      _dx = _dx > _reveal * 0.55
          ? _reveal
          : _dx < -_reveal * 0.55
              ? -_reveal
              : 0;
    });
  }

  void _act(VoidCallback? callback, {bool warning = false}) {
    if (warning) {
      SpringHaptics.warning();
    } else {
      SpringHaptics.success();
    }
    setState(() => _dx = 0);
    callback?.call();
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              Positioned.fill(
                child: Row(
                  children: [
                    Expanded(
                      child: _action(
                        color: SpringColors.success,
                        icon: Icons.check_rounded,
                        label: widget.doneLabel,
                        alignment: Alignment.centerLeft,
                        onTap: () => _act(widget.onDone),
                      ),
                    ),
                    Expanded(
                      child: _action(
                        color: context.springDeep,
                        icon: Icons.archive_rounded,
                        label: widget.archiveLabel,
                        alignment: Alignment.centerRight,
                        onTap: () => _act(widget.onArchive, warning: true),
                      ),
                    ),
                  ],
                ),
              ),
              _SpringAdjustable(
                label: '${widget.title}. ${widget.subtitle}',
                value: _dx > 0
                    ? '${widget.doneLabel} revealed'
                    : _dx < 0
                        ? '${widget.archiveLabel} revealed'
                        : 'Swipe or use arrow keys to reveal actions',
                increasedValue: '${widget.doneLabel} revealed',
                decreasedValue: '${widget.archiveLabel} revealed',
                onIncrease: () => setState(() => _dx = _reveal),
                onDecrease: () => setState(() => _dx = -_reveal),
                child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) =>
                    setState(() => _dragging = true),
                onHorizontalDragUpdate: (d) {
                  setState(() {
                    final next = _dx + d.delta.dx;
                    // Rubber-band past the reveal width.
                    _dx = next.abs() <= _reveal
                        ? next
                        : (_reveal + (next.abs() - _reveal) * 0.35) *
                            next.sign;
                  });
                },
                onHorizontalDragEnd: (_) => _settle(),
                onHorizontalDragCancel: _settle,
                onTap: _dx == 0
                    ? widget.onTap
                    : () => setState(() => _dx = 0),
                child: AnimatedContainer(
                  duration: Duration(milliseconds: _dragging ? 0 : 460),
                  curve: Curves.easeOutBack,
                  transform: Matrix4.translationValues(_dx, 0, 0),
                  decoration: BoxDecoration(
                    color: context.springOpaqueCard,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: context.springSubInk.withValues(alpha: 0.14),
                    ),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: context.springFlood,
                          borderRadius: BorderRadius.circular(17),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  context.springDeep.withValues(alpha: 0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Icon(widget.icon, color: Colors.white),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: context.springInk,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900)),
                            const SizedBox(height: 3),
                            Text(widget.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: context.springSubInk,
                                    fontSize: 12.5)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_left_rounded,
                          color: context.springSubInk, size: 18),
                      Icon(Icons.chevron_right_rounded,
                          color: context.springSubInk, size: 18),
                    ],
                  ),
                ),
              )),
            ],
          ),
        );
      }),
    );
  }

  Widget _action({
    required Color color,
    required IconData icon,
    required String label,
    required Alignment alignment,
    required VoidCallback onTap,
  }) {
    final shown = alignment == Alignment.centerLeft
        ? (_dx / _reveal).clamp(0.0, 1.0)
        : (-_dx / _reveal).clamp(0.0, 1.0);
    return ExcludeSemantics(
      excluding: shown < 0.5,
      child: ExcludeFocus(
        excluding: shown < 0.5,
        child: _springA11y(
          label: label,
          enabled: shown >= 0.5,
          onActivate: shown >= 0.5 ? onTap : null,
          child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        color: color,
        alignment: alignment,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Opacity(
          opacity: 0.35 + 0.65 * shown,
          child: Transform.scale(
            scale: 0.72 + 0.28 * shown,
            child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900)),
            ],
            ),
          ),
        ),
      ),
    ))));
  }
}

/// A perforated ticket stub that flips to reveal its code.
///
/// The front carries the event, seat and a dashed tear line with
/// punched notches; tapping flips the ticket in 3D to a scannable
/// code pattern and booking reference, tapping again flips back.
/// Colours follow the active [SpringPalette] in both themes.
///
/// ```dart
/// TicketStubCard(
///   event: 'Aurora Live',
///   detail: 'Sat 12 Apr · 7:00 PM',
///   seat: 'Row F · Seat 12',
///   reference: 'SPRG-2481',
/// )
/// ```
class TicketStubCard extends StatefulWidget {
  /// Creates a flippable ticket stub.
  const TicketStubCard({
    super.key,
    this.event = 'Aurora Live',
    this.detail = 'Sat 12 Apr · 7:00 PM',
    this.seat = 'Row F · Seat 12',
    this.reference = 'SPRG-2481',
    this.color,
    this.onFlip,
  });

  /// Event name on the front.
  final String event;

  /// Date and time line on the front.
  final String detail;

  /// Seat line under the tear line.
  final String seat;

  /// Booking reference shown on the back.
  final String reference;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  /// Called with true when the code side is showing.
  final void Function(bool showingCode)? onFlip;

  @override
  State<TicketStubCard> createState() => _TicketStubCardState();
}

class _TicketStubCardState extends State<TicketStubCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );
  bool _back = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _flip() {
    SpringHaptics.selection();
    setState(() => _back = !_back);
    if (_back) {
      _c.forward();
    } else {
      _c.reverse();
    }
    widget.onFlip?.call(_back);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        return _springA11y(
          label: _back
              ? 'Ticket code for ${widget.event}, ${widget.seat}, '
                  'reference ${widget.reference}. Tap to flip back'
              : '${widget.event}, ${widget.detail}, ${widget.seat}. '
                  'Tap for code',
          toggled: _back,
          onActivate: _flip,
          child: PressScale(
          onTap: _flip,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = Curves.easeInOutCubic.transform(_c.value);
              final angle = t * math.pi;
              final showBack = angle > math.pi / 2;
              return Transform.scale(
                scale: 1 - 0.035 * math.sin(angle),
                child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateY(angle),
                child: showBack
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.rotationY(math.pi),
                        child: _backFace(context),
                      )
                    : _frontFace(context),
                ),
              );
            },
          ),
        ));
      }),
    );
  }

  Widget _shell(BuildContext context, Widget child) {
    return Container(
      height: 196,
      decoration: BoxDecoration(
        gradient: context.springFlood,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: context.springDeep.withValues(alpha: 0.4),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: [
            Positioned(
              right: -34,
              top: -34,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.13),
                ),
              ),
            ),
            Padding(padding: const EdgeInsets.all(22), child: child),
          ],
        ),
      ),
    );
  }

  Widget _frontFace(BuildContext context) {
    return _shell(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: context.springAccent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text('ADMIT ONE',
                    style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w900)),
              ),
              const Spacer(),
              const Icon(Icons.confirmation_number_rounded,
                  color: Colors.white70),
            ],
          ),
          const SizedBox(height: 14),
          Text(widget.event,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4)),
          const SizedBox(height: 3),
          Text(widget.detail,
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const Spacer(),
          Row(
            children: [
              for (var i = 0; i < 22; i++)
                Expanded(
                  child: Container(
                    height: 1.6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.event_seat_rounded,
                  color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(widget.seat,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800)),
              const Spacer(),
              const Text('Tap for code',
                  style: TextStyle(color: Colors.white70, fontSize: 11.5)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _backFace(BuildContext context) {
    return _shell(
      context,
      Row(
        children: [
          Container(
            width: 118,
            height: 118,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: RepaintBoundary(child: SpringDecorative(child: CustomPaint(
              painter: _CodePatternPainter(
                seed: widget.reference.hashCode,
                color: context.springDeep,
              ),
            ))),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('SCAN AT ENTRY',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(widget.reference,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6)),
                const SizedBox(height: 6),
                Text('${widget.event} · ${widget.seat}',
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 12),
                const Text('Tap to flip back',
                    style: TextStyle(color: Colors.white70, fontSize: 11.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CodePatternPainter extends CustomPainter {
  _CodePatternPainter({required this.seed, required this.color});

  final int seed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const cells = 9;
    final cell = size.width / cells;
    final paint = Paint()..color = color;
    var state = seed.abs() + 7;
    int next() {
      state = (state * 1103515245 + 12345) & 0x7fffffff;
      return state;
    }

    for (var y = 0; y < cells; y++) {
      for (var x = 0; x < cells; x++) {
        final corner = (x < 3 && y < 3) ||
            (x > cells - 4 && y < 3) ||
            (x < 3 && y > cells - 4);
        final on = corner
            ? (x % 2 == 0 || y % 2 == 0) && !(x == 1 && y == 1)
            : next() % 100 < 46;
        if (on) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x * cell + 1, y * cell + 1, cell - 2, cell - 2),
              const Radius.circular(2.5),
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_CodePatternPainter old) =>
      old.seed != seed || old.color != color;
}

/// A payment card that flips between front and back.
///
/// Tap to flip in 3D: the front shows the chip, masked number and
/// holder; the back shows the stripe, CVV and a note. The eye button
/// on the front reveals the full number with a spring. Colours follow
/// the active [SpringPalette] in both themes.
///
/// ```dart
/// CreditCardFlip(
///   holder: 'Alex Morgan',
///   number: '4242 4242 4242 4242',
///   expiry: '09/28',
/// )
/// ```
class CreditCardFlip extends StatefulWidget {
  /// Creates a flippable payment card.
  const CreditCardFlip({
    super.key,
    this.holder = 'Alex Morgan',
    this.number = '4242 4242 4242 4242',
    this.expiry = '09/28',
    this.cvv = '248',
    this.brand = 'SPRING',
    this.color,
  });

  /// Card holder name.
  final String holder;

  /// Full card number, revealed by the eye button.
  final String number;

  /// Expiry text, for example `09/28`.
  final String expiry;

  /// Security code shown on the back.
  final String cvv;

  /// Brand wordmark in the top corner.
  final String brand;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  @override
  State<CreditCardFlip> createState() => _CreditCardFlipState();
}

class _CreditCardFlipState extends State<CreditCardFlip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );
  bool _back = false;
  bool _revealed = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String get _masked {
    final digits = widget.number.replaceAll(' ', '');
    final last4 =
        digits.length >= 4 ? digits.substring(digits.length - 4) : digits;
    return '••••  ••••  ••••  $last4';
  }

  void _flip() {
    SpringHaptics.selection();
    setState(() => _back = !_back);
    if (_back) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        return _springA11y(
          label: _back
              ? '${widget.brand} card back, CVV hidden from label. '
                  'Tap to flip to front'
              : '${widget.brand} card ending '
                  '${widget.number.replaceAll(' ', '').length >= 4 ? widget.number.replaceAll(' ', '').substring(widget.number.replaceAll(' ', '').length - 4) : ''}. '
                  'Tap to flip',
          toggled: _back,
          onActivate: _flip,
          child: GestureDetector(
          onTap: _flip,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final angle =
                  Curves.easeInOutCubic.transform(_c.value) * math.pi;
              final showBack = angle > math.pi / 2;
              return Transform.scale(
                scale: 1 - 0.035 * math.sin(angle),
                child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateY(angle),
                child: showBack
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.rotationY(math.pi),
                        child: _backFace(context),
                      )
                    : _frontFace(context),
                ),
              );
            },
          ),
        ));
      }),
    );
  }

  Widget _shell(BuildContext context, Widget child) {
    return Container(
      height: 212,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.springDeep,
            context.springPrimary,
            context.springAccent.withValues(alpha: 0.85),
          ],
          stops: const [0, 0.62, 1],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: context.springDeep.withValues(alpha: 0.45),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: [
            Positioned(
              left: -46,
              bottom: -70,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22), width: 26),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }

  Widget _frontFace(BuildContext context) {
    return _shell(
      context,
      Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(widget.brand,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        letterSpacing: 2.4,
                        fontWeight: FontWeight.w900)),
                const Spacer(),
                const Icon(Icons.contactless_rounded,
                    color: Colors.white70, size: 26),
              ],
            ),
            const SizedBox(height: 22),
            Container(
              width: 46,
              height: 34,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  context.springAccent,
                  context.springAccent.withValues(alpha: 0.65),
                ]),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.memory_rounded,
                  color: Colors.black54, size: 20),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 380),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: _fadeFloor(anim),
                      child: SlideTransition(
                        position: Tween<Offset>(
                                begin: const Offset(0, 0.45),
                                end: Offset.zero)
                            .animate(CurvedAnimation(
                                parent: anim, curve: Curves.easeOutBack)),
                        child: child,
                      ),
                    ),
                    child: Text(
                      _revealed ? widget.number : _masked,
                      key: ValueKey<bool>(_revealed),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                _springA11y(
                  label: _revealed ? 'Hide card number' : 'Show card number',
                  toggled: _revealed,
                  touchTarget: true,
                  onActivate: () =>
                      setState(() => _revealed = !_revealed),
                  child: PressScale(
                  onTap: () =>
                      setState(() => _revealed = !_revealed),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _revealed
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                )),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _field('CARD HOLDER', widget.holder.toUpperCase()),
                ),
                _field('EXPIRES', widget.expiry),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: Colors.white60,
                fontSize: 9,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w800)),
      ],
    );
  }

  Widget _backFace(BuildContext context) {
    return _shell(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 26),
          Container(height: 44, color: Colors.black.withValues(alpha: 0.75)),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 40,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('CVV  ${widget.cvv}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, letterSpacing: 1)),
                  ),
                ),
                const SizedBox(width: 14),
                const Icon(Icons.lock_rounded, color: Colors.white70),
              ],
            ),
          ),
          const Spacer(),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 22),
            child: Text(
              'Keep this card safe. Tap to flip back to the front.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

/// A product card whose Add button morphs into a quantity stepper.
///
/// The hero area is a palette gradient with a floating product icon
/// and a favourite heart that pops when tapped. "Add" springs into a
/// minus / quantity / plus stepper; stepping back to zero morphs it
/// home again, and the total price rolls as quantity changes. Colours
/// follow the active [SpringPalette] in both themes.
///
/// ```dart
/// ProductCardAdd(
///   name: 'Aurora Headphones',
///   tagline: 'Noise cancelling · 40h battery',
///   price: 129,
///   onQuantityChanged: (qty) => debugPrint('$qty in bag'),
/// )
/// ```
class ProductCardAdd extends StatefulWidget {
  /// Creates a product card with an add-to-bag stepper.
  const ProductCardAdd({
    super.key,
    this.name = 'Aurora Headphones',
    this.tagline = 'Noise cancelling · 40h battery',
    this.price = 129,
    this.currency = r'$',
    this.icon = Icons.headphones_rounded,
    this.badge = 'NEW',
    this.color,
    this.onQuantityChanged,
    this.onFavourite,
  });

  /// Product name.
  final String name;

  /// One-line product description.
  final String tagline;

  /// Unit price.
  final double price;

  /// Currency prefix for prices.
  final String currency;

  /// Hero icon floating over the gradient.
  final IconData icon;

  /// Corner badge text; empty hides the badge.
  final String badge;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  /// Called with the new quantity after every step.
  final void Function(int quantity)? onQuantityChanged;

  /// Called with the new favourite state when the heart is tapped.
  final void Function(bool favourite)? onFavourite;

  @override
  State<ProductCardAdd> createState() => _ProductCardAddState();
}

class _ProductCardAddState extends State<ProductCardAdd> {
  int _qty = 0;
  bool _favourite = false;

  void _setQty(int qty) {
    final next = qty.clamp(0, 99);
    if (next == _qty) return;
    SpringHaptics.selection();
    setState(() => _qty = next);
    widget.onQuantityChanged?.call(_qty);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        return GlassBox(
          radius: 30,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  Container(
                    height: 148,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          context.springPrimary.withValues(alpha: 0.85),
                          context.springDeep,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -26,
                          top: -26,
                          child: Container(
                            width: 110,
                            height: 110,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                        ),
                        Center(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0.7, end: 1),
                            duration: const Duration(milliseconds: 900),
                            curve: Curves.elasticOut,
                            builder: (context, s, child) =>
                                Transform.scale(scale: s, child: child),
                            child: Icon(widget.icon,
                                color: Colors.white, size: 74),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.badge.isNotEmpty)
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: context.springAccent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(widget.badge,
                            style: const TextStyle(
                                fontSize: 10,
                                letterSpacing: 0.8,
                                fontWeight: FontWeight.w900)),
                      ),
                    ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: _springA11y(
                      label: _favourite
                          ? 'Remove ${widget.name} from favourites'
                          : 'Add ${widget.name} to favourites',
                      toggled: _favourite,
                      touchTarget: true,
                      onActivate: () {
                        setState(() => _favourite = !_favourite);
                        widget.onFavourite?.call(_favourite);
                      },
                      child: PressScale(
                      onTap: () {
                        setState(() => _favourite = !_favourite);
                        widget.onFavourite?.call(_favourite);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          shape: BoxShape.circle,
                        ),
                        child: AnimatedScale(
                          scale: _favourite ? 1.25 : 1,
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.elasticOut,
                          child: Icon(
                            _favourite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: _favourite
                                ? SpringColors.danger
                                : context.springSubInk,
                            size: 19,
                          ),
                        ),
                      ),
                    )),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: context.springInk,
                            fontSize: 17,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 3),
                    Text(widget.tagline,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: context.springSubInk, fontSize: 12.5)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                              end: widget.price * math.max(_qty, 1)),
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, _) => Text(
                            '${widget.currency}${v.toStringAsFixed(0)}',
                            style: TextStyle(
                                color: context.springInk,
                                fontSize: 21,
                                fontWeight: FontWeight.w900),
                          ),
                        ),
                        if (_qty > 1)
                          Padding(
                            padding: const EdgeInsets.only(left: 7),
                            child: Text(
                              '${widget.currency}${widget.price.toStringAsFixed(0)} each',
                              style: TextStyle(
                                  color: context.springSubInk, fontSize: 11.5),
                            ),
                          ),
                        const Spacer(),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 460),
                          switchInCurve: Curves.easeOutBack,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: _fadeFloor(anim),
                            child: ScaleTransition(
                                scale: Tween<double>(begin: 0.72, end: 1)
                                    .animate(anim),
                                child: child),
                          ),
                          child: _qty == 0
                              ? _springA11y(
                                  label: 'Add ${widget.name}',
                                  touchTarget: true,
                                  onActivate: () => _setQty(1),
                                  child: PressScale(
                                  key: const ValueKey<String>('add'),
                                  onTap: () => _setQty(1),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 22, vertical: 12),
                                    decoration: BoxDecoration(
                                      gradient: context.springFlood,
                                      borderRadius:
                                          BorderRadius.circular(999),
                                      boxShadow: [
                                        BoxShadow(
                                          color: context.springDeep
                                              .withValues(alpha: 0.35),
                                          blurRadius: 14,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.add_rounded,
                                            color: Colors.white, size: 18),
                                        SizedBox(width: 5),
                                        Text('Add',
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900)),
                                      ],
                                    ),
                                  ),
                                ))
                              : Container(
                                  key: const ValueKey<String>('stepper'),
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    gradient: context.springFlood,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _qtyButton(context,
                                          Icons.remove_rounded,
                                          () => _setQty(_qty - 1)),
                                      SizedBox(
                                        width: 38,
                                        child: AnimatedSwitcher(
                                          duration: const Duration(
                                              milliseconds: 300),
                                          transitionBuilder:
                                              (child, anim) =>
                                                  SlideTransition(
                                            position: Tween<Offset>(
                                                    begin:
                                                        const Offset(0, 0.7),
                                                    end: Offset.zero)
                                                .animate(anim),
                                            child: FadeTransition(
                                                opacity: _fadeFloor(anim), child: child),
                                          ),
                                          child: Text(
                                            '$_qty',
                                            key: ValueKey<int>(_qty),
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w900),
                                          ),
                                        ),
                                      ),
                                      _qtyButton(context, Icons.add_rounded,
                                          () => _setQty(_qty + 1)),
                                    ],
                                  ),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _qtyButton(
      BuildContext context, IconData icon, VoidCallback onTap) {
    final increase = icon == Icons.add_rounded;
    return _springA11y(
      label: increase ? 'Increase quantity' : 'Decrease quantity',
      value: '$_qty',
      touchTarget: true,
      onActivate: onTap,
      child: PressScale(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.22),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 19),
      ),
    ),
    );
  }
}

/// A stack of notifications that fans open and dismisses one by one.
///
/// Collapsed, the cards peek from behind each other with an unread
/// badge. Tapping fans them into a list; each row can be swiped away
/// (or its close button tapped) and the stack springs closed when the
/// last one goes, landing on an all-caught-up state. Colours follow
/// the active [SpringPalette] in both themes.
///
/// ```dart
/// NotificationStackCard()
/// ```
class NotificationStackCard extends StatefulWidget {
  /// Creates a notification stack card.
  const NotificationStackCard({
    super.key,
    this.items = const [
      (icon: Icons.chat_bubble_rounded, title: 'Maya sent a message', time: '2m'),
      (icon: Icons.event_rounded, title: 'Meeting moved to 3 PM', time: '18m'),
      (icon: Icons.local_offer_rounded, title: '20% off ends tonight', time: '1h'),
    ],
    this.color,
    this.onDismiss,
  });

  /// Notifications, newest first.
  final List<({IconData icon, String title, String time})> items;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  /// Called with the title of each dismissed notification.
  final void Function(String title)? onDismiss;

  @override
  State<NotificationStackCard> createState() =>
      _NotificationStackCardState();
}

class _NotificationStackCardState extends State<NotificationStackCard> {
  late final List<({IconData icon, String title, String time})> _items =
      List.of(widget.items);
  bool _open = false;

  void _dismiss(int index) {
    if (index < 0 || index >= _items.length) return;
    SpringHaptics.selection();
    final removed = _items.removeAt(index);
    setState(() {
      if (_items.isEmpty) _open = false;
    });
    widget.onDismiss?.call(removed.title);
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        if (_items.isEmpty) {
          return GlassBox(
            radius: 30,
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: SpringColors.success,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.done_all_rounded,
                      color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('All caught up',
                          style: TextStyle(
                              color: context.springInk,
                              fontSize: 16,
                              fontWeight: FontWeight.w900)),
                      Text('No new notifications',
                          style: TextStyle(
                              color: context.springSubInk, fontSize: 12.5)),
                    ],
                  ),
                ),
                PressScale(
                  onTap: () => setState(() {
                    _items
                      ..clear()
                      ..addAll(widget.items);
                  }),
                  child: Text('Reset',
                      style: TextStyle(
                          color: _accentInk(context),
                          fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          );
        }
        return Column(
          children: [
            _springA11y(
              label: '${_items.length} notifications. '
                  '${_open ? 'Expanded' : 'Collapsed, tap to expand'}',
              toggled: _open,
              onActivate: () => setState(() => _open = !_open),
              child: PressScale(
              onTap: () => setState(() => _open = !_open),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var i = math.min(_items.length, 3) - 1; i >= 1; i--)
                    Positioned.fill(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 480),
                        curve: Curves.easeOutBack,
                        transform: Matrix4.diagonal3Values(
                          _open ? 1 : 1 - i * 0.045,
                          _open ? 1 : 1 - i * 0.045,
                          1,
                        )..setTranslationRaw(0, _open ? 0 : i * 9.0, 0),
                        transformAlignment: Alignment.bottomCenter,
                        decoration: BoxDecoration(
                          color: context.springOpaqueCard,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color:
                                context.springSubInk.withValues(alpha: 0.12),
                          ),
                        ),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: context.springOpaqueCard,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: context.springSubInk.withValues(alpha: 0.12),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: context.springDeep.withValues(alpha: 0.14),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                gradient: context.springFlood,
                                borderRadius: BorderRadius.circular(17),
                              ),
                              child: Icon(_items.first.icon,
                                  color: Colors.white),
                            ),
                            Positioned(
                              right: -6,
                              top: -6,
                              child: AnimatedScale(
                                scale: _open ? 0 : 1,
                                duration: const Duration(milliseconds: 340),
                                curve: Curves.easeOutBack,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: SpringColors.danger,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text('${_items.length}',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_items.first.title,
                                  style: TextStyle(
                                      color: context.springInk,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w900)),
                              const SizedBox(height: 3),
                              Text(
                                _open
                                    ? 'Swipe a row to dismiss it'
                                    : '${_items.length} notifications · tap to expand',
                                style: TextStyle(
                                    color: context.springSubInk,
                                    fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        AnimatedRotation(
                          turns: _open ? 0.5 : 0,
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutBack,
                          child: Icon(Icons.keyboard_arrow_down_rounded,
                              color: context.springSubInk),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )),
            const SizedBox(height: 6),
            _reveal(
              open: _open,
              duration: const Duration(milliseconds: 480),
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  children: [
                    for (var i = 0; i < _items.length; i++)
                      Dismissible(
                        key: ValueKey<String>(_items[i].title),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => _dismiss(i),
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 9),
                          padding: const EdgeInsets.only(right: 20),
                          alignment: Alignment.centerRight,
                          decoration: BoxDecoration(
                            color: SpringColors.danger,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: const Icon(Icons.delete_rounded,
                              color: Colors.white),
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 9),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 13),
                          decoration: BoxDecoration(
                            color: context.springSurface,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Row(
                            children: [
                              Icon(_items[i].icon,
                                  color: _accentInk(context), size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(_items[i].title,
                                    style: TextStyle(
                                        color: context.springInk,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5)),
                              ),
                              Text(_items[i].time,
                                  style: TextStyle(
                                      color: context.springSubInk,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(width: 8),
                              _springA11y(
                                label: 'Dismiss ${_items[i].title}',
                                touchTarget: true,
                                onActivate: () => _dismiss(i),
                                child: PressScale(
                                onTap: () => _dismiss(i),
                                child: Icon(Icons.close_rounded,
                                    size: 18, color: context.springSubInk),
                              )),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

/// A pricing plan card with a monthly / yearly toggle.
///
/// Flipping the toggle rolls the price to the yearly rate, pops a
/// "save" badge, and the feature checks stagger in. The call to
/// action confirms with a springing check state. Colours follow the
/// active [SpringPalette] in both themes.
///
/// ```dart
/// PricingPlanCard(
///   plan: 'Pro',
///   monthlyPrice: 12,
///   yearlyPrice: 96,
///   features: ['Unlimited projects', 'Priority support', 'Advanced stats'],
///   onChoose: (yearly) => debugPrint('yearly: $yearly'),
/// )
/// ```
class PricingPlanCard extends StatefulWidget {
  /// Creates a pricing plan card.
  const PricingPlanCard({
    super.key,
    this.plan = 'Pro',
    this.tagline = 'For growing teams',
    this.monthlyPrice = 12,
    this.yearlyPrice = 96,
    this.currency = r'$',
    this.features = const [
      'Unlimited projects',
      'Priority support',
      'Advanced stats',
      'Custom themes',
    ],
    this.color,
    this.onChoose,
  });

  /// Plan name.
  final String plan;

  /// One-line plan description.
  final String tagline;

  /// Price billed monthly.
  final double monthlyPrice;

  /// Price billed yearly (shown per year).
  final double yearlyPrice;

  /// Currency prefix for prices.
  final String currency;

  /// Feature list with check marks.
  final List<String> features;

  /// Optional colour override; derives a palette for this widget only.
  final Color? color;

  /// Called with true for yearly billing when the plan is chosen.
  final void Function(bool yearly)? onChoose;

  @override
  State<PricingPlanCard> createState() => _PricingPlanCardState();
}

class _PricingPlanCardState extends State<PricingPlanCard> {
  bool _yearly = false;
  bool _chosen = false;

  int get _savingPercent {
    final fullYear = widget.monthlyPrice * 12;
    if (fullYear == 0) return 0;
    return ((fullYear - widget.yearlyPrice) / fullYear * 100).round();
  }

  @override
  Widget build(BuildContext context) {
    return springCustomize(
      color: widget.color,
      child: Builder(builder: (context) {
        final price = _yearly ? widget.yearlyPrice : widget.monthlyPrice;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: context.springOpaqueCard,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: _chosen
                  ? SpringColors.success
                  : context.springPrimary.withValues(alpha: 0.55),
              width: _chosen ? 2.4 : 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: context.springDeep.withValues(alpha: 0.18),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: context.springFlood,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(Icons.workspace_premium_rounded,
                        color: Colors.white),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.plan,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: context.springInk,
                                fontSize: 19,
                                fontWeight: FontWeight.w900)),
                        Text(widget.tagline,
                            style: TextStyle(
                                color: context.springSubInk, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  AnimatedScale(
                    scale: _yearly ? 1 : 0,
                    duration: const Duration(milliseconds: 460),
                    curve: Curves.elasticOut,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: context.springAccent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text('SAVE $_savingPercent%',
                          style: const TextStyle(
                              fontSize: 10.5, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: context.springSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    for (final yearly in [false, true])
                      Expanded(
                        child: _springA11y(
                          label: yearly ? 'Yearly billing' : 'Monthly billing',
                          selected: _yearly == yearly,
                          touchTarget: true,
                          onActivate: () => setState(() {
                            _yearly = yearly;
                            _chosen = false;
                          }),
                          child: PressScale(
                          onTap: () => setState(() {
                            _yearly = yearly;
                            _chosen = false;
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutBack,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              gradient: _yearly == yearly
                                  ? context.springFlood
                                  : _solidGradient(context.springSurface),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              yearly ? 'Yearly' : 'Monthly',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: _yearly == yearly
                                      ? Colors.white
                                      : context.springSubInk,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13),
                            ),
                          ),
                        )),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: price),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Text(
                      '${widget.currency}${v.toStringAsFixed(0)}',
                      style: TextStyle(
                          color: context.springInk,
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(_yearly ? '/ year' : '/ month',
                        style: TextStyle(
                            color: context.springSubInk,
                            fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < widget.features.length; i++)
                TweenAnimationBuilder<double>(
                  key: ValueKey<String>('${widget.features[i]}-$_yearly'),
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: Duration(milliseconds: 480 + i * 110),
                  curve: Curves.easeOutBack,
                  builder: (context, t, child) => Opacity(
                    opacity: 0.35 + 0.65 * t.clamp(0.0, 1.0),
                    child: Transform.translate(
                        offset: Offset(14 * (1 - t), 0), child: child),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 23,
                          height: 23,
                          decoration: BoxDecoration(
                            color: SpringColors.success
                                .withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check_rounded,
                              size: 15, color: SpringColors.success),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(widget.features[i],
                              style: TextStyle(
                                  color: context.springInk,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5)),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              _springA11y(
                label: _chosen
                    ? '${widget.plan} plan chosen, ${_yearly ? 'yearly' : 'monthly'}'
                    : 'Choose ${widget.plan} plan, ${_yearly ? 'yearly' : 'monthly'}',
                selected: _chosen,
                onActivate: () {
                  setState(() => _chosen = !_chosen);
                  if (_chosen) widget.onChoose?.call(_yearly);
                },
                child: PressScale(
                onTap: () {
                  setState(() => _chosen = !_chosen);
                  if (_chosen) widget.onChoose?.call(_yearly);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: _chosen
                        ? _solidGradient(SpringColors.success)
                        : context.springFlood,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: (_chosen
                                ? SpringColors.success
                                : context.springDeep)
                            .withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 340),
                        transitionBuilder: (child, anim) => ScaleTransition(
                            scale: Tween<double>(begin: 0.5, end: 1)
                                .animate(anim),
                            child: FadeTransition(
                                opacity: _fadeFloor(anim), child: child)),
                        child: Icon(
                          _chosen
                              ? Icons.check_circle_rounded
                              : Icons.arrow_forward_rounded,
                          key: ValueKey<bool>(_chosen),
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _chosen
                            ? '${widget.plan} selected'
                            : 'Choose ${widget.plan}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              )),
            ],
          ),
        );
      }),
    );
  }
}
