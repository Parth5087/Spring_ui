import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../buttons/buttons.dart';
import '../core/glass.dart';
import '../theme/spring_colors.dart';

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
          PressScale(
            onTap: () => setState(() => _open = !_open),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: Glass.flood,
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
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jordan Lee',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w900)),
                      Text('Member · 2 seats · Route 4',
                          style: TextStyle(
                              color: SpringColors.subFontColor, fontSize: 12)),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  child: const Icon(Icons.keyboard_arrow_down_rounded,
                      color: SpringColors.subFontColor),
                ),
              ],
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 420),
            sizeCurve: Curves.easeOutBack,
            crossFadeState:
                _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Padding(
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
                  PressScale(
                    onTap: widget.onCallProfile ?? () {},
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: Glass.flood,
                        boxShadow: [
                          BoxShadow(
                            color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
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
          color: SpringColors.listCardBGColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: SpringColors.shadeColorTwo)),
            Text(label,
                style: const TextStyle(
                    color: SpringColors.subFontColor, fontSize: 11)),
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
        HapticFeedback.mediumImpact();
        widget.onSaved?.call();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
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
                        value: _progress.value == 0 ? null : _progress.value,
                        strokeWidth: 5,
                        backgroundColor:
                            SpringColors.primaryColor.withValues(alpha: 0.15),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            SpringColors.shadeColorTwo),
                      ),
                      Icon(
                        done
                            ? Icons.check_rounded
                            : Icons.download_rounded,
                        color: done
                            ? SpringColors.successGreen
                            : SpringColors.shadeColorTwo,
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
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      Text(
                        done
                            ? 'December pass saved to your device'
                            : 'December pass · PDF · 240 KB',
                        style: const TextStyle(
                            color: SpringColors.subFontColor, fontSize: 12),
                      ),
                    ],
                  );
                },
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: SpringColors.subFontColor),
          ],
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
  static const _shades = [
    Color(0xFF4584F7),
    Color(0xFF3570D8),
    Color(0xFF2862BD),
    Color(0xFF1D4E96),
    Color(0xFF143D73),
    Color(0xFF0B3A5D),
    Color(0xFF4584F7),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PressScale(
          onTap: () => setState(() => _open = !_open),
          child: SizedBox(
            height: 56,
            child: Stack(
              children: [
                for (var i = 0; i < 4; i++)
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 460),
                    curve: Curves.easeOutCubic,
                    left: _open ? i * 62.0 : i * 34.0,
                    child: _avatar(_names[i][0], _shades[i]),
                  ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 460),
                  curve: Curves.easeOutCubic,
                  left: _open ? 4 * 62.0 : 4 * 34.0,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: SpringColors.listCardBGColor,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Center(
                      child: Text('+3',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: SpringColors.shadeColorTwo)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Route 4 members',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        const Text('7 members · everyone is on board',
            style: TextStyle(color: SpringColors.subFontColor, fontSize: 12)),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 420),
          sizeCurve: Curves.easeOutBack,
          crossFadeState:
              _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          firstChild: const SizedBox(width: double.infinity, height: 0),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _names.length; i++)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: SpringColors.primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(_names[i],
                        style: const TextStyle(
                            color: SpringColors.shadeColorTwo,
                            fontWeight: FontWeight.w800,
                            fontSize: 12)),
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
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: SpringColors.shadeColorTwo.withValues(alpha: 0.25),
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          children: [
            Positioned(
              left: 34,
              right: 34,
              top: 24,
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: SpringColors.primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Positioned(
              left: 34,
              top: 24,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 560),
                curve: Curves.easeOutBack,
                height: 5,
                width: _step == 0
                    ? 0
                    : (MediaQuery.sizeOf(context).width - 140) * (_step / 2),
                decoration: BoxDecoration(
                  gradient: Glass.flood,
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
                          duration: const Duration(milliseconds: 380),
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: i <= _step ? Glass.flood : null,
                            color: i <= _step ? null : Colors.white,
                            border: Border.all(
                              color: i <= _step
                                  ? Colors.white
                                  : SpringColors.primaryColor.withValues(alpha: 0.3),
                              width: 2,
                            ),
                            boxShadow: i <= _step
                                ? [
                                    BoxShadow(
                                      color: SpringColors.shadeColorTwo
                                          .withValues(alpha: 0.35),
                                      blurRadius: 16,
                                      offset: const Offset(0, 7),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: i < _step || _step == 2
                                ? const Icon(Icons.check_rounded,
                                    color: Colors.white)
                                : Text('${i + 1}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 17,
                                      color: i <= _step
                                          ? Colors.white
                                          : SpringColors.subFontColor,
                                    )),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(_labels[i],
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: i <= _step
                                ? SpringColors.shadeColorTwo
                                : SpringColors.subFontColor.withValues(alpha: 0.6),
                          )),
                    ],
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        PressScale(
          onTap: () {
            if (_step < 2) {
              setState(() => _step++);
              if (_step == 2) {
                HapticFeedback.mediumImpact();
                widget.onBooked?.call();
              }
            } else {
              setState(() => _step = 0);
            }
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: _step == 2 ? null : Glass.flood,
              color: _step == 2 ? SpringColors.successGreen : null,
              boxShadow: [
                BoxShadow(
                  color: SpringColors.shadeColorTwo.withValues(alpha: 0.3),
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
  )..repeat();

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _timer?.cancel();
    setState(() => _loaded = false);
    _timer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _loaded = true);
    });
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
              colors: const [
                Color(0xFFE8EEF6),
                Color(0xFFF7FAFF),
                Color(0xFFE8EEF6),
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
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.97, end: 1).animate(animation),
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
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: Glass.flood,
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
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Emma · Route 4',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900)),
                                Text('School to home · Seat 3 reserved',
                                    style: TextStyle(
                                        color: SpringColors.subFontColor,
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
                      const SizedBox(height: 14),
                      const Text(
                        'Your ride has left the school gate. Alex is driving; your stop is two stops away.',
                        style: TextStyle(
                            color: SpringColors.subFontColor, height: 1.45),
                      ),
                    ],
                  ),
                )
              : Container(
                  key: const ValueKey('skeleton'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                        color: SpringColors.primaryColor.withValues(alpha: 0.10)),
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
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.refresh_rounded,
                  size: 17, color: SpringColors.shadeColorTwo),
              SizedBox(width: 6),
              Text('Replay loading',
                  style: TextStyle(
                      color: SpringColors.shadeColorTwo,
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
              child: PressScale(
                onTap: () => setState(() => _open = !_open),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 460),
                  curve: Curves.easeOutBack,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: Glass.flood,
                    boxShadow: [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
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
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 420),
                        sizeCurve: Curves.easeOutBack,
                        crossFadeState: _open
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        firstChild: const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text('Tap for more detail',
                              style: TextStyle(
                                  color: SpringColors.accentYellow,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800)),
                        ),
                        secondChild: const Padding(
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
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  _tile('Profile', 'Alex', '4.9 ★ · 12 years of experience'),
                  const SizedBox(height: 12),
                  _tile('Seats', '2 protected', 'Emma · Liam'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _tile('Van', 'SPR-2026', 'White / blue · Live GPS')),
            const SizedBox(width: 12),
            Expanded(
                child: _tile('December pass', 'Active ✓', '26 trips remaining')),
          ],
        ),
      ],
    );
  }

  Widget _tile(String label, String value, String sub) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SpringColors.listCardBGColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: SpringColors.subFontColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6)),
          const SizedBox(height: 5),
          Text(value,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w900)),
          Text(sub,
              style:
                  const TextStyle(color: SpringColors.subFontColor, fontSize: 11)),
        ],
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
          child: PressScale(
            onTap: () {
              setState(() => _swapped = !_swapped);
              widget.onSwapped?.call(_swapped);
            },
            child: AnimatedRotation(
              turns: _swapped ? 0.5 : 0,
              duration: const Duration(milliseconds: 480),
              curve: Curves.easeOutBack,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: Glass.flood,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: SpringColors.shadeColorTwo.withValues(alpha: 0.40),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.swap_vert_rounded, color: Colors.white),
              ),
            ),
          ),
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
              color: SpringColors.primaryColor.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: SpringColors.shadeColorTwo),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.25),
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
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w900)),
                  Text(sub,
                      style: const TextStyle(
                          color: SpringColors.subFontColor, fontSize: 12)),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: SpringColors.listCardBGColor,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(tag,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: SpringColors.shadeColorTwo)),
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
    return GlassBox(
      radius: 26,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(widget.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: SpringColors.subFontColor,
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
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          AnimatedBuilder(
            animation: _draw,
            builder: (context, _) => CustomPaint(
              size: const Size(double.infinity, 52),
              painter: _SparklinePainter(widget.points, _draw.value),
            ),
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter(this.points, this.progress);

  final List<double> points;
  final double progress;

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
    final count = math.max(2, (points.length * progress).ceil());
    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < count; i++) {
      line.lineTo(at(i).dx, at(i).dy);
    }
    final area = Path.from(line)
      ..lineTo(at(count - 1).dx, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()..color = SpringColors.primaryColor.withValues(alpha: 0.14),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = SpringColors.shadeColorTwo
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < count; i++) {
      canvas.drawCircle(at(i), 3.2, Paint()..color = Colors.white);
      canvas.drawCircle(at(i), 3.2,
          Paint()
            ..color = SpringColors.shadeColorTwo
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.progress != progress || old.points != points;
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
          const Text('December pass',
              style: TextStyle(
                  color: SpringColors.subFontColor, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              RollingNumber(
                value: _tripsLeft,
                style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w900),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 9, left: 6),
                child: Text('trips remaining',
                    style: TextStyle(
                        color: SpringColors.subFontColor,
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
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              children: [
                Container(height: 10, color: SpringColors.listCardBGColor),
                AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  widthFactor: (_tripsLeft / 40).clamp(0.0, 1.0),
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      gradient: Glass.flood,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (final entry in _paid)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: Glass.flood,
                    ),
                    child: Center(
                      child: Text(entry.$1[0],
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('${entry.$1} contributed',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  Text('+\$${entry.$2}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: SpringColors.shadeColorTwo)),
                ],
              ),
            ),
          const Divider(height: 22),
          Row(
            children: [
              const Icon(Icons.receipt_long_rounded,
                  size: 18, color: SpringColors.subFontColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Named on the receipt · Total \$$_total',
                    style: const TextStyle(
                        color: SpringColors.subFontColor, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          PressScale(
            onTap: () => setState(() => _tripsLeft += 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: Glass.flood,
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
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
          ),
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
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left > 0 && mounted) setState(() => _left--);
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
                child: CircularProgressIndicator(
                  value: total == 0 ? 0 : _left / total,
                  strokeWidth: 9,
                  strokeCap: StrokeCap.round,
                  backgroundColor: SpringColors.primaryColor.withValues(alpha: 0.14),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(SpringColors.shadeColorTwo),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(text,
                      style: const TextStyle(
                          fontSize: 23, fontWeight: FontWeight.w900)),
                  const Text('MIN',
                      style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.4,
                          color: SpringColors.subFontColor,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 18),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Time until pickup',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              Text('On Route 4 — your stop is two stops away',
                  style: TextStyle(color: SpringColors.subFontColor, fontSize: 12)),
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
          final current = (progress * _stops.length).floor().clamp(0, 3);
          return Column(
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
                  const Text('Route 4 · Heading home',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                  const Spacer(),
                  Text('${(20 - progress * 20).ceil()} min',
                      style: const TextStyle(
                          color: SpringColors.shadeColorTwo,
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
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          width: i == current ? 34 : 24,
                          height: i == current ? 34 : 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: i <= current ? Glass.flood : null,
                            color: i <= current
                                ? null
                                : SpringColors.listCardBGColor,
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
                                : SpringColors.subFontColor.withValues(alpha: 0.5),
                          ),
                        ),
                        if (i < _stops.length - 1)
                          Container(
                            width: 3.5,
                            height: 34,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: i < current
                                  ? SpringColors.primaryColor
                                  : SpringColors.listCardBGColor,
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
                                          ? SpringColors.fontColor
                                          : SpringColors.subFontColor)),
                            ),
                            Text(_stops[i].$2,
                                style: const TextStyle(
                                    color: SpringColors.subFontColor,
                                    fontSize: 12)),
                          ],
                        ),
                      ),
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
          PressScale(
            onTap: () => setState(() => _open = !_open),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total due',
                          style: TextStyle(
                              color: SpringColors.subFontColor, fontSize: 12)),
                      Text('\$236',
                          style: TextStyle(
                              fontSize: 27, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  child: const Icon(Icons.keyboard_arrow_down_rounded,
                      color: SpringColors.shadeColorTwo),
                ),
              ],
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 460),
            sizeCurve: Curves.easeOutCubic,
            crossFadeState:
                _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                children: [
                  for (final row in _rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                              child: Text(row.$1,
                                  style: const TextStyle(
                                      color: SpringColors.subFontColor))),
                          Text(row.$2,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  const Divider(height: 22),
                  const Row(
                    children: [
                      Expanded(
                          child: Text('December pass',
                              style: TextStyle(fontWeight: FontWeight.w900))),
                      Text('\$236',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: SpringColors.shadeColorTwo)),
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
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutBack,
          builder: (context, value, _) => SizedBox(
            width: 250,
            height: 165,
            child: CustomPaint(
              painter: _GaugePainter(value),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${(value * 100).round()}',
                        style: const TextStyle(
                            fontSize: 40, fontWeight: FontWeight.w900)),
                    const Text('ON-TIME %',
                        style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w900,
                            color: SpringColors.subFontColor)),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: SpringColors.accentYellow,
            thumbColor: SpringColors.shadeColorTwo,
          ),
          child: Slider(
            value: _value,
            onChanged: (v) => setState(() => _value = v),
          ),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.value);

  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height - 12);
    final radius = size.width / 2 - 16;
    final rect = Rect.fromCircle(center: centre, radius: radius);
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = SpringColors.listCardBGColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 17
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      rect,
      math.pi,
      math.pi * value.clamp(0.0, 1.0),
      false,
      Paint()
        ..shader = Glass.flood.createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 17
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i <= 10; i++) {
      final angle = math.pi + i / 10 * math.pi;
      final outer = centre +
          Offset(math.cos(angle) * (radius + 13),
              math.sin(angle) * (radius + 13));
      final inner = centre +
          Offset(math.cos(angle) * (radius + 5),
              math.sin(angle) * (radius + 5));
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = SpringColors.subFontColor.withValues(alpha: 0.4)
          ..strokeWidth = 2,
      );
    }
    final needleAngle = math.pi + value.clamp(0.0, 1.0) * math.pi;
    final tip = centre +
        Offset(math.cos(needleAngle) * (radius - 24),
            math.sin(needleAngle) * (radius - 24));
    canvas.drawLine(
      centre,
      tip,
      Paint()
        ..color = SpringColors.accentYellow
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(centre, 11, Paint()..color = SpringColors.subFontColor);
    canvas.drawCircle(centre, 5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.value != value;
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
    final minutes = (_seconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_seconds % 60).toString().padLeft(2, '0');
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _digit(minutes[0]),
            const SizedBox(width: 8),
            _digit(minutes[1]),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 9),
              child: Text(':',
                  style: TextStyle(
                      fontSize: 38, fontWeight: FontWeight.w900)),
            ),
            _digit(seconds[0]),
            const SizedBox(width: 8),
            _digit(seconds[1]),
          ],
        ),
        const SizedBox(height: 13),
        const Text('UNTIL YOUR RIDE ARRIVES',
            style: TextStyle(
                fontSize: 10,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w900,
                color: SpringColors.subFontColor)),
      ],
    );
  }

  Widget _digit(String digit) {
    return Container(
      width: 58,
      height: 76,
      decoration: BoxDecoration(
        color: SpringColors.subFontColor,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: SpringColors.subFontColor.withValues(alpha: 0.32),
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
        child: Opacity(opacity: animation.value, child: child),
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
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 230,
                  height: 104,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                        color: SpringColors.subFontColor.withValues(alpha: 0.35),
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
                              SpringColors.accentYellow,
                            ]),
                          ),
                        ),
                      ),
                      const Center(
                        child: Icon(Icons.bolt_rounded,
                            color: Colors.white, size: 42),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 12,
                  height: 44,
                  decoration: BoxDecoration(
                    color: SpringColors.subFontColor.withValues(alpha: 0.35),
                    borderRadius:
                        const BorderRadius.horizontal(right: Radius.circular(7)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('${(value * 100).round()}% Charging',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w900)),
          ],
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
            const Text('\$',
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900)),
            const SizedBox(width: 8),
            for (var i = 0; i < digits.length; i++)
              SizedBox(
                width: 43,
                height: 66,
                child: AnimatedSwitcher(
                  duration: Duration(milliseconds: 520 + i * 90),
                  transitionBuilder: (child, animation) => ClipRect(
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, -0.9),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                          parent: animation, curve: Curves.easeOutBack)),
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                  ),
                  child: Text(digits[i],
                      key: ValueKey<String>('${digits[i]}-$i-$_value'),
                      style: const TextStyle(
                          fontSize: 52, fontWeight: FontWeight.w900)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 15),
        SizedBox(
          width: 220,
          child: AppButton(
            label: '+ Add \$25',
            icon: Icons.add_rounded,
            onTap: () => setState(() => _value += 1250),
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
    ('Trips', 0.46, SpringColors.primaryColor),
    ('Pass', 0.31, SpringColors.accentYellow),
    ('Extra', 0.23, Color(0xFF7C5CFF)),
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => _c.forward(from: 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => SizedBox(
              width: 190,
              height: 190,
              child: CustomPaint(
                painter: _DonutPainter(
                    Curves.easeOutCubic.transform(_c.value), _parts),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('\$842',
                          style: TextStyle(
                              fontSize: 25, fontWeight: FontWeight.w900)),
                      Text('TOTAL',
                          style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.w900,
                              color: SpringColors.subFontColor)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final part in _parts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: part.$3,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${part.$1}  ${(part.$2 * 100).round()}%',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.t, this.parts);

  final double t;
  final List<(String, double, Color)> parts;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
        center: Offset(size.width / 2, size.height / 2),
        radius: size.width / 2 - 17);
    var start = -math.pi / 2;
    for (final part in parts) {
      final sweep = part.$2 * math.pi * 2 * t;
      canvas.drawArc(
        rect,
        start + 0.035,
        (sweep - 0.07).clamp(0.0, math.pi * 2),
        false,
        Paint()
          ..color = part.$3
          ..style = PaintingStyle.stroke
          ..strokeWidth = 30
          ..strokeCap = StrokeCap.round,
      );
      start += part.$2 * math.pi * 2;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.t != t;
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
              const Expanded(
                child: Text('Trips this week',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text('${_values[_selected]} trips',
                    key: ValueKey<int>(_selected),
                    style: const TextStyle(
                        color: SpringColors.shadeColorTwo,
                        fontSize: 17,
                        fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 165,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < _values.length; i++)
                  Expanded(
                    child: PressScale(
                      onTap: () => setState(() => _selected = i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AnimatedOpacity(
                            opacity: i == _selected ? 1 : 0,
                            duration: const Duration(milliseconds: 300),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: SpringColors.subFontColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text('${_values[i]}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900)),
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
                                  ? Glass.flood
                                  : LinearGradient(colors: [
                                      SpringColors.primaryColor
                                          .withValues(alpha: 0.42),
                                      SpringColors.primaryColor
                                          .withValues(alpha: 0.22),
                                    ]),
                            ),
                          ),
                          const SizedBox(height: 9),
                          Text(_days[i],
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: i == _selected
                                      ? FontWeight.w900
                                      : FontWeight.w600,
                                  color: SpringColors.subFontColor)),
                        ],
                      ),
                    ),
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
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('December activity',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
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
                duration: Duration(milliseconds: 420 + i * 28),
                curve: Curves.easeOutBack,
                builder: (context, value, child) =>
                    Transform.scale(scale: value, child: child),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: i == 24
                        ? SpringColors.accentYellow
                        : SpringColors.primaryColor
                            .withValues(alpha: 0.12 + level * 0.78),
                  ),
                  child: i == 24
                      ? const Center(
                          child: Text('25',
                              style: TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w900)))
                      : null,
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          const Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Less  ',
                  style: TextStyle(fontSize: 11, color: SpringColors.subFontColor)),
              _HeatDot(0.15),
              _HeatDot(0.4),
              _HeatDot(0.65),
              _HeatDot(0.95),
              Text('  More',
                  style: TextStyle(fontSize: 11, color: SpringColors.subFontColor)),
            ],
          ),
        ],
      ),
    );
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
        color: SpringColors.primaryColor.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}
