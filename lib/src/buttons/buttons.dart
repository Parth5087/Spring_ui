import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/glass.dart';
import '../theme/spring_colors.dart';
import '../theme/spring_palettes.dart';

// ===========================================================================
// 11) SPLIT CONFIRM
// ===========================================================================
/// A button that splits into Cancel / Confirm to prevent mistakes.
class SplitConfirm extends StatefulWidget {
  const SplitConfirm({super.key, this.onConfirm});

  final VoidCallback? onConfirm;

  @override
  State<SplitConfirm> createState() => _SplitConfirmState();
}

class _SplitConfirmState extends State<SplitConfirm> {
  int _stage = 0; // 0 = button, 1 = split, 2 = success

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, animation) => ScaleTransition(
            scale: Tween(begin: 0.88, end: 1.0).animate(animation),
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.18), end: Offset.zero)
                  .animate(animation),
              child: child,
            ),
          ),
          child: switch (_stage) {
            0 => PressScale(
                key: ValueKey(0),
                onTap: () => setState(() => _stage = 1),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 17),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: context.springFlood,
                    boxShadow: [
                      BoxShadow(
                        color: context.springDeep.withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Text('Confirm pickup',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900)),
                ),
              ),
            1 => Row(
                key: const ValueKey(1),
                children: [
                  Expanded(
                    child: PressScale(
                      onTap: () => setState(() => _stage = 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 17),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: context.springSurface,
                          border: Border.all(
                              color: context.springSubInk
                                  .withValues(alpha: 0.12),
                              width: 0.8),
                        ),
                        child: Text('Cancel',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: context.springSubInk,
                                fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: PressScale(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        setState(() => _stage = 2);
                        widget.onConfirm?.call();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 17),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: context.springFlood,
                        ),
                        child: const Text('Confirm pickup',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                ],
              ),
            _ => PressScale(
                key: const ValueKey(2),
                onTap: () => setState(() => _stage = 0),
                child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 17),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: LinearGradient(colors: [
                    _springLighten(SpringColors.success),
                    SpringColors.success,
                  ]),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35), width: 0.8),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_rounded, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Pickup confirmed',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900)),
                  ],
                ),
                ),
              ),
          },
        ),
        SizedBox(height: 10),
        Text(
          'Pick up Emma at the main gate',
          style: TextStyle(color: context.springSubInk, fontSize: 12),
        ),
      ],
    );
  }
}

// ===========================================================================
// 19) SLIDE TO CONFIRM
// ===========================================================================
/// Slide-to-confirm control for safe, deliberate actions.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({super.key, this.onConfirmed});

  final VoidCallback? onConfirmed;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> {
  double _drag = 0; // 0..1
  bool _done = false;
  bool _dragging = false;
  bool _pastThreshold = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const thumb = 56.0;
        final maxX = c.maxWidth - thumb - 8;
        final x = 4 + maxX * _drag;
        return Container(
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: context.springSurface,
            border: Border.all(color: context.springPrimary.withValues(alpha: 0.15)),
          ),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: x + thumb,
                child: AnimatedContainer(
                  duration: _drag == 0 || _done
                      ? Duration(milliseconds: 420)
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: _done
                        ? LinearGradient(colors: [
                            _springLighten(SpringColors.success),
                            SpringColors.success,
                          ])
                        : context.springFlood,
                  ),
                ),
              ),
              Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  transitionBuilder: (child, animation) => SlideTransition(
                    position: Tween(
                            begin: const Offset(0, 0.5), end: Offset.zero)
                        .animate(animation),
                    child: child,
                  ),
                  child: Text(
                    _done
                        ? 'Safe handoff confirmed ✓'
                        : 'Slide to confirm handoff',
                    key: ValueKey<bool>(_done),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _drag > 0.45 || _done
                          ? Colors.white
                          : context.springSubInk,
                    ),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: _drag == 0 || _done
                    ? const Duration(milliseconds: 420)
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                left: x,
                top: 4,
                child: GestureDetector(
                  onHorizontalDragStart: (_) =>
                      setState(() => _dragging = true),
                  onHorizontalDragUpdate: (d) {
                    if (_done) return;
                    setState(() => _drag = (_drag + d.delta.dx / maxX).clamp(0.0, 1.0));
                    final past = _drag > 0.82;
                    if (past != _pastThreshold) {
                      _pastThreshold = past;
                      if (past) HapticFeedback.selectionClick();
                    }
                  },
                  onHorizontalDragEnd: (_) {
                    setState(() => _dragging = false);
                    if (_drag > 0.82) {
                      HapticFeedback.mediumImpact();
                      setState(() {
                        _drag = 1;
                        _done = true;
                      });
                      widget.onConfirmed?.call();
                    } else {
                      setState(() => _drag = 0);
                    }
                  },
                  child: AnimatedScale(
                    scale: _dragging ? 1.08 : 1,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutBack,
                    child: Container(
                    width: thumb,
                    height: thumb,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                          color: context.springPrimary
                              .withValues(alpha: 0.18),
                          width: 0.8),
                      boxShadow: [
                        BoxShadow(
                          color: context.springDeep.withValues(alpha: 0.30),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      _done ? Icons.check_rounded : Icons.chevron_right_rounded,
                      color: _done ? SpringColors.success : context.springDeep,
                      size: 30,
                    ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Press-and-hold to confirm a destructive action.
class HoldToConfirm extends StatefulWidget {
  const HoldToConfirm({super.key, this.onConfirmed});

  final VoidCallback? onConfirmed;

  @override
  State<HoldToConfirm> createState() => _HoldToConfirmState();
}

class _HoldToConfirmState extends State<HoldToConfirm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _fill.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_done && mounted) {
        HapticFeedback.mediumImpact();
        setState(() => _done = true);
        widget.onConfirmed?.call();
      }
    });
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        if (!_done) _fill.forward();
      },
      onTapUp: (_) {
        if (_done) {
          return;
        } else {
          _fill.animateBack(0,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic);
        }
      },
      onTapCancel: () {
        if (_done) return;
        _fill.animateBack(0,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic);
      },
      child: AnimatedBuilder(
        animation: _fill,
        builder: (context, _) => AnimatedScale(
          scale: _fill.value > 0 && !_done ? 0.985 : 1,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: Container(
          height: 62,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: SpringColors.danger.withValues(alpha: 0.55), width: 1.6),
            color: SpringColors.danger.withValues(alpha: 0.06),
          ),
          child: Stack(
            children: [
              FractionallySizedBox(
                widthFactor: _done ? 1 : _fill.value,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(19),
                    color: _done
                        ? SpringColors.success
                        : SpringColors.danger.withValues(alpha: 0.85),
                  ),
                ),
              ),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_done ? Icons.check_rounded : Icons.delete_rounded,
                        color: _fill.value > 0.4 || _done
                            ? Colors.white
                            : SpringColors.danger),
                    const SizedBox(width: 8),
                    Text(
                      _done
                          ? 'Trip Deleted'
                          : (_fill.value > 0
                              ? 'Keep holding… ${(_fill.value * 100).round()}%'
                              : 'Hold to Delete'),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: _fill.value > 0.4 || _done
                            ? Colors.white
                            : SpringColors.danger,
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
  }
}

// ===========================================================================
// ===========================================================================
/// A button that leans toward your finger as you drag.
class MagneticButton extends StatefulWidget {
  const MagneticButton({super.key});

  @override
  State<MagneticButton> createState() => _MagneticButtonState();
}

class _MagneticButtonState extends State<MagneticButton> {
  Offset _lean = Offset.zero;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onPanUpdate: (d) => setState(() {
          _lean = Offset(
            (_lean.dx + d.delta.dx * 0.35).clamp(-16.0, 16.0),
            (_lean.dy + d.delta.dy * 0.35).clamp(-10.0, 10.0),
          );
        }),
        onPanEnd: (_) => setState(() => _lean = Offset.zero),
        onPanCancel: () => setState(() => _lean = Offset.zero),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          transform: Matrix4.translationValues(_lean.dx, _lean.dy, 0),
          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: context.springFlood,
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.35), width: 0.8),
            boxShadow: [
              BoxShadow(
                color: context.springDeep.withValues(alpha: 0.32),
                blurRadius: 20,
                offset: Offset(_lean.dx * 0.6, 12 + _lean.dy * 0.6),
              ),
            ],
          ),
          child: Transform.translate(
            offset: _lean * 0.45,
            child: const Text('Get Started →',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900)),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// 33) BUTTON TO PROGRESS + COPY-TO-CHECK
// ===========================================================================
/// A button that morphs into a progress bar, then success.
class ButtonToProgress extends StatefulWidget {
  const ButtonToProgress({super.key});

  @override
  State<ButtonToProgress> createState() => _ButtonToProgressState();
}

class _ButtonToProgressState extends State<ButtonToProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _p = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  int _stage = 0; // 0 button, 1 progress, 2 done

  @override
  void dispose() {
    _p.dispose();
    super.dispose();
  }

  void _start() {
    if (_stage == 1) return;
    if (_stage == 2) {
      setState(() => _stage = 0);
      _p.reset();
      return;
    }
    setState(() => _stage = 1);
    _p.forward(from: 0).whenComplete(() {
      if (mounted) {
        HapticFeedback.mediumImpact();
        setState(() => _stage = 2);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedBuilder(
          animation: _p,
          builder: (context, _) => Column(
            children: [
              PressScale(
                onTap: _start,
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 480),
                  curve: Curves.easeOutCubic,
                  width: double.infinity,
                  height: _stage == 1 ? 36 : 58,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: context.springSurface,
                  ),
                  child: Stack(
                    children: [
                      FractionallySizedBox(
                        widthFactor: _stage == 0
                            ? 1
                            : (_stage == 2 ? 1 : _p.value.clamp(0.04, 1.0)),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: _stage == 2
                                ? LinearGradient(colors: [
                                    _springLighten(SpringColors.success),
                                    SpringColors.success,
                                  ])
                                : context.springFlood,
                          ),
                        ),
                      ),
                      // Label stays for the whole morph: it rolls to the
                      // live percentage inside the progress pill.
                      Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          transitionBuilder: (child, animation) =>
                              SlideTransition(
                            position: Tween(
                                    begin: const Offset(0, 0.5),
                                    end: Offset.zero)
                                .animate(animation),
                            child: child,
                          ),
                          child: Text(
                            _stage == 2
                                ? '✓ Deployed'
                                : _stage == 1
                                    ? 'Preparing your pass… ${(_p.value * 100).round()}%'
                                    : 'Deploy Build',
                            key: ValueKey<int>(_stage),
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: _stage == 1 ? 13 : 16,
                                fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A copy button that flips to a check when copied.
class CopyToCheck extends StatefulWidget {
  const CopyToCheck({super.key});

  @override
  State<CopyToCheck> createState() => _CopyToCheckState();
}

class _CopyToCheckState extends State<CopyToCheck> {
  bool _copied = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text('springui.dev/track/route-4',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: context.springSubInk)),
          ),
          PressScale(
            onTap: () {
              Clipboard.setData(
                  const ClipboardData(text: 'springui.dev/track/route-4'));
              setState(() => _copied = true);
              _timer?.cancel();
              _timer = Timer(const Duration(seconds: 2), () {
                if (mounted) setState(() => _copied = false);
              });
            },
            child: AnimatedContainer(
              duration: Duration(milliseconds: 360),
              curve: Curves.easeOutBack,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: _copied
                    ? LinearGradient(colors: [
                        _springLighten(SpringColors.success),
                        SpringColors.success,
                      ])
                    : context.springFlood,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: Tween(begin: 0.82, end: 1.0).animate(animation),
                  child: SlideTransition(
                    position: Tween(
                            begin: const Offset(0, 0.35), end: Offset.zero)
                        .animate(animation),
                    child: child,
                  ),
                ),
                child: Row(
                  key: ValueKey<bool>(_copied),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_copied ? Icons.check_rounded : Icons.copy_rounded,
                        color: Colors.white, size: 17),
                    const SizedBox(width: 6),
                    Text(_copied ? 'Copied!' : 'Copy',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900)),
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

/// A save/bookmark button with a magnetic tag.
class MagneticSave extends StatefulWidget {
  const MagneticSave({super.key});

  @override
  State<MagneticSave> createState() => _MagneticSaveState();
}

class _MagneticSaveState extends State<MagneticSave> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        PressScale(
          onTap: () => setState(() => _saved = !_saved),
          child: AnimatedContainer(
            duration: Duration(milliseconds: 460),
            curve: Curves.easeOutBack,
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: _saved
                  ? context.springFlood
                  : LinearGradient(colors: [
                      context.springSurface,
                      context.springSurface,
                    ]),
              boxShadow: _saved
                  ? [
                      BoxShadow(
                        color: context.springDeep.withValues(alpha: 0.40),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ]
                  : const [BoxShadow(color: Colors.transparent)],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: _saved ? 1.25 : 1,
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    _saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: _saved
                        ? context.springAccent
                        : context.springSubInk,
                  ),
                ),
                SizedBox(width: 9),
                Text(_saved ? 'Saved' : 'Save',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _saved ? Colors.white : context.springSubInk)),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 460),
          curve: Curves.easeOutCubic,
          child: _saved
              ? Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    decoration: BoxDecoration(
                      color: context.springSurface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle,
                            size: 9, color: context.springAccent),
                        const SizedBox(width: 7),
                        Text('Route 4',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: context.springInk)),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

// ===========================================================================
// ===========================================================================
/// A button with a snow cap that shakes off on tap.
class SnowCapButton extends StatefulWidget {
  const SnowCapButton({super.key});

  @override
  State<SnowCapButton> createState() => _SnowCapButtonState();
}

class _SnowCapButtonState extends State<SnowCapButton> {
  bool _snow = true;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PressScale(
        onTap: () => setState(() => _snow = !_snow),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 17),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: context.springFlood,
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.38),
                    blurRadius: 22,
                    offset: const Offset(0, 11),
                  ),
                ],
              ),
              child: const Text('Shop the holidays →',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900)),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 620),
              curve: Curves.easeOutBack,
              top: _snow ? -13 : -4,
              child: TweenAnimationBuilder<double>(
                // Melts flat against the pill; never fades away.
                tween: Tween<double>(end: _snow ? 1 : 0),
                duration: const Duration(milliseconds: 520),
                curve: Curves.easeOutCubic,
                builder: (context, melt, child) => Transform.scale(
                  scaleX: 0.86 + 0.14 * melt,
                  scaleY: 0.22 + 0.78 * melt,
                  alignment: Alignment.bottomCenter,
                  child: child,
                ),
                child: CustomPaint(
                  size: const Size(190, 24),
                  painter: _SnowCapPainter(
                      rim: context.springPrimary.withValues(alpha: 0.22)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SnowCapPainter extends CustomPainter {
  const _SnowCapPainter({required this.rim});

  /// Palette-tinted rim colour for the cap edge.
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(4, size.height);
    for (var x = 4.0; x <= size.width - 4; x += 8) {
      final y = 7 + math.sin(x / 17) * 5 + math.cos(x / 29) * 3;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width - 4, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = rim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(_SnowCapPainter old) => old.rim != rim;
}

// 49) SPRING ACTION BUTTON
/// Visual state of an [SpringActionButton].
enum SpringActionButtonState { idle, loading, success }

/// A production primary button with loading and success states.
class SpringActionButton extends StatelessWidget {
  const SpringActionButton({
    super.key,
    required this.label,
    this.onTap,
    this.state = SpringActionButtonState.idle,
    this.icon,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onTap;
  final SpringActionButtonState state;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && state == SpringActionButtonState.idle;
    return PressScale(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        height: 58,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: state == SpringActionButtonState.success
              ? LinearGradient(colors: [
                  _springLighten(SpringColors.success),
                  SpringColors.success,
                ])
              : danger
                  ? LinearGradient(colors: [
                      _springLighten(SpringColors.danger),
                      SpringColors.danger,
                    ])
                  : enabled
                      ? context.springFlood
                      : LinearGradient(colors: [
                          context.springSubInk.withValues(alpha: 0.18),
                          context.springSubInk.withValues(alpha: 0.18),
                        ]),
          border: Border.all(
              color: Colors.white.withValues(alpha: 0.30), width: 0.8),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: (danger
                            ? SpringColors.danger
                            : context.springDeep)
                        .withValues(alpha: 0.38),
                    blurRadius: 22,
                    offset: const Offset(0, 11),
                  ),
                ]
              : const [BoxShadow(color: Colors.transparent)],
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.3), end: Offset.zero)
                    .animate(animation),
                child: child,
              ),
            ),
            child: switch (state) {
              SpringActionButtonState.loading => const SizedBox(
                  key: ValueKey<String>('loading'),
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                      strokeWidth: 3, color: Colors.white),
                ),
              SpringActionButtonState.success => const Row(
                  key: ValueKey<String>('success'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, color: Colors.white),
                    SizedBox(width: 9),
                    Text('Done',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900)),
                  ],
                ),
              SpringActionButtonState.idle => Row(
                  key: const ValueKey<String>('idle'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon,
                          color: enabled || danger
                              ? Colors.white
                              : context.springMutedIcon,
                          size: 20),
                      const SizedBox(width: 9),
                    ],
                    Text(label,
                        style: TextStyle(
                            color: enabled || danger
                                ? Colors.white
                                : context.springMutedIcon,
                            fontSize: 16,
                            fontWeight: FontWeight.w900)),
                  ],
                ),
            },
          ),
        ),
      ),
    );
  }
}

// 50) SPRING BOTTOM SHEET
/// Shows a modal bottom sheet with drag handle and spring motion.
Future<T?> showSpringSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.springSubInk.withValues(alpha: 0.45),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
        decoration: BoxDecoration(
          color: context.springOpaqueCard,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
              color: context.springIsDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : context.springPrimary.withValues(alpha: 0.10),
              width: 0.8),
          boxShadow: [
            BoxShadow(
              color: Colors.black
                  .withValues(alpha: context.springIsDark ? 0.35 : 0.10),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 46,
                height: 5,
                decoration: BoxDecoration(
                  color: context.springSubInk.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            if (title != null) ...[
              const SizedBox(height: 18),
              Text(title,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: context.springInk)),
            ],
            const SizedBox(height: 14),
            builder(context),
          ],
        ),
      ),
    ),
  );
}

/// Backwards-compatible alias for [SpringActionButton].
typedef AppButton = SpringActionButton;

/// Backwards-compatible alias for [SpringActionButtonState].
typedef AppButtonState = SpringActionButtonState;

/// Backwards-compatible alias for [showSpringSheet].
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
}) =>
    showSpringSheet<T>(context, builder: builder, title: title);

/// Demo of [SpringActionButton] cycling through its states.
class ButtonDemo extends StatefulWidget {
  const ButtonDemo();

  @override
  State<ButtonDemo> createState() => ButtonDemoState();
}

/// State for [ButtonDemo].
class ButtonDemoState extends State<ButtonDemo> {
  SpringActionButtonState _state = SpringActionButtonState.idle;

  void _run() {
    setState(() => _state = SpringActionButtonState.loading);
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() => _state = SpringActionButtonState.success);
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) setState(() => _state = SpringActionButtonState.idle);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SpringActionButton(
            label: 'Log in',
            icon: Icons.login_rounded,
            state: _state,
            onTap: _run),
        const SizedBox(height: 12),
        const SpringActionButton(label: 'Disabled button'),
        const SizedBox(height: 12),
        SpringActionButton(
            label: 'Cancel trip',
            icon: Icons.cancel_rounded,
            danger: true,
            onTap: () {}),
      ],
    );
  }
}



// ===========================================================================
// ===========================================================================

/// A button with an organically morphing blob shape.
class MorphBlobButton extends StatefulWidget {
  const MorphBlobButton({super.key});

  @override
  State<MorphBlobButton> createState() => _MorphBlobButtonState();
}

class _MorphBlobButtonState extends State<MorphBlobButton>
    with SingleTickerProviderStateMixin {
  bool _alt = false;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PressScale(
        onTap: () => setState(() => _alt = !_alt),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 620),
              curve: Curves.easeOutCubic,
              width: 215,
              height: 205,
              decoration: BoxDecoration(
                gradient: _alt
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          context.springAccent,
                          context.springPrimary,
                        ],
                      )
                    : context.springFlood,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(88 + t * 42),
                  topRight: Radius.circular(128 - t * 44),
                  bottomLeft: Radius.circular(122 - t * 38),
                  bottomRight: Radius.circular(84 + t * 46),
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.springDeep.withValues(alpha: 0.42),
                    blurRadius: 34,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedRotation(
                      turns: _alt ? 0.06 : 0,
                      duration: const Duration(milliseconds: 620),
                      curve: Curves.easeOutBack,
                      child: const Icon(Icons.directions_bus_rounded,
                          color: Colors.white, size: 46),
                    ),
                    const SizedBox(height: 9),
                    const Text('Book Trip',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}


// ===========================================================================
// ===========================================================================

/// An add-to-cart button with a fly-to-cart animation.
class AddToCartFly extends StatefulWidget {
  const AddToCartFly({super.key});

  @override
  State<AddToCartFly> createState() => _AddToCartFlyState();
}

class _AddToCartFlyState extends State<AddToCartFly>
    with SingleTickerProviderStateMixin {
  int _count = 2;
  late final AnimationController _fly = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 680),
  );

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: context.springAccent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Center(
                    child: Text('🎧', style: TextStyle(fontSize: 32))),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Wireless Headphones',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: context.springInk)),
                    Text('\$49 · Free delivery',
                        style: TextStyle(color: context.springSubInk)),
                  ],
                ),
              ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: context.springSurface,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Icon(Icons.shopping_cart_rounded,
                        color: context.springSubInk),
                  ),
                  Positioned(
                    top: -8,
                    right: -8,
                    child: AnimatedScale(
                      scale: _fly.isAnimating ? 1.35 : 1,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 25,
                        height: 25,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: SpringColors.danger,
                        ),
                        child: Center(
                          child: Text('$_count',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
            SpringActionButton(
              label: 'Add to Cart',
              icon: Icons.add_shopping_cart_rounded,
              onTap: () {
                setState(() {}); // badge grows while the copy flies
                _fly.forward(from: 0).whenComplete(() {
                  if (mounted) {
                    HapticFeedback.mediumImpact();
                    setState(() => _count++);
                  }
                });
              },
            ),
            ],
          ),
          // Flying copy arcs from the product tile into the cart badge;
          // it exists only mid-flight and reserves no layout space.
          AnimatedBuilder(
            animation: _fly,
            builder: (context, _) {
              if (!_fly.isAnimating) return const SizedBox.shrink();
              final t = Curves.easeInOutCubic.transform(_fly.value);
              final endX = constraints.maxWidth - 62;
              return Positioned(
                left: 16 + t * (endX - 16),
                top: 14 - math.sin(t * math.pi) * 44,
                child: Transform.scale(
                  scale: 1 - t * 0.5,
                  child: const Text('🎧', style: TextStyle(fontSize: 34)),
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

/// A button with a periodic shine sweep.
class ShineSweepButton extends StatefulWidget {
  const ShineSweepButton({super.key});

  @override
  State<ShineSweepButton> createState() => _ShineSweepButtonState();
}

class _ShineSweepButtonState extends State<ShineSweepButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () {},
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            gradient: context.springFlood,
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.30), width: 0.8),
          ),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(
                  (_c.value / 0.45).clamp(0.0, 1.0));
              return Stack(
                children: [
                  Positioned(
                    left: -90 + t * 520,
                    top: -30,
                    child: Transform.rotate(
                      angle: 0.5,
                      child: Container(
                        width: 62,
                        height: 130,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: 0.30),
                            Colors.white.withValues(alpha: 0),
                          ]),
                        ),
                      ),
                    ),
                  ),
                  const Center(
                    child: Text('✨ Unlock Premium',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w900)),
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

// ===========================================================================
// SPRING BUTTON — 2026/27 button styles
// ===========================================================================

/// Visual style for [SpringButton], following the 2026/27 button trends.
enum SpringButtonStyle {
  /// Frosted glass layers over a soft blue tint.
  glass,

  /// Liquid glass: backdrop blur, specular rim and a highlight sweep.
  liquidGlass,

  /// Soft extruded surface with dual light/shadow (neumorphism).
  neumorphic,

  /// Bold border with a hard offset shadow that collapses on press.
  brutalist,

  /// Dark pill with a pulsing aurora glow rim.
  auroraGlow,

  /// Puffy claymorphism with inner highlight and soft drop shadow.
  clay,

  /// Chunky 3D bottom edge that compresses when pressed.
  tactile3d,

  /// Pill morphs into a circle with a check, then back.
  morphing,
}

/// A button in eight 2026/27 styles: glass, liquid glass, neumorphic,
/// brutalist, aurora glow, clay, tactile 3D and morphing.
///
/// Real-use API: [label], [onTap], [style], optional [icon] and [width].
/// Adapts to light and dark themes automatically.
class SpringButton extends StatefulWidget {
  const SpringButton({
    super.key,
    required this.label,
    this.onTap,
    this.style = SpringButtonStyle.liquidGlass,
    this.icon,
    this.width,
  });

  /// Button text.
  final String label;

  /// Called when tapped (after the morph, for [SpringButtonStyle.morphing]).
  final VoidCallback? onTap;

  /// Visual style.
  final SpringButtonStyle style;

  /// Optional leading icon.
  final IconData? icon;

  /// Optional fixed width; defaults to the label size.
  final double? width;

  @override
  State<SpringButton> createState() => _SpringButtonState();
}

class _SpringButtonState extends State<SpringButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  bool _morphed = false;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    HapticFeedback.selectionClick();
    if (widget.style == SpringButtonStyle.morphing) {
      if (_morphed) return;
      setState(() => _morphed = true);
      widget.onTap?.call();
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (mounted) setState(() => _morphed = false);
    } else {
      widget.onTap?.call();
    }
  }

  Widget _content(Color fg) {
    if (widget.style == SpringButtonStyle.morphing && _morphed) {
      return const Icon(Icons.check_rounded, color: Colors.white, size: 26);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 19, color: fg),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.springIsDark;
    final ink = context.springInk;
    const height = 56.0;
    final w = widget.style == SpringButtonStyle.morphing && _morphed
        ? height
        : widget.width;

    Widget button;
    switch (widget.style) {
      case SpringButtonStyle.glass:
        button = ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              height: height,
              width: w,
              padding: const EdgeInsets.symmetric(horizontal: 26),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: dark ? 0.18 : 0.55),
                    context.springPrimary
                        .withValues(alpha: dark ? 0.22 : 0.18),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? 0.30 : 0.65),
                  width: 0.8,
                ),
              ),
              alignment: Alignment.center,
              child: _content(ink),
            ),
          ),
        );
      case SpringButtonStyle.liquidGlass:
        button = ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              height: height,
              width: w,
              padding: const EdgeInsets.symmetric(horizontal: 28),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: dark ? 0.28 : 0.65),
                    Colors.white.withValues(alpha: dark ? 0.06 : 0.25),
                    context.springPrimary
                        .withValues(alpha: dark ? 0.20 : 0.12),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? 0.42 : 0.75),
                  width: 0.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.springPrimary
                        .withValues(alpha: dark ? 0.35 : 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Specular top rim.
                  Positioned(
                    top: 4,
                    left: 30,
                    right: 30,
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: 0.45),
                            Colors.white.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Highlight sweep on press.
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    left: _pressed ? 220 : -70,
                    top: 0,
                    bottom: 0,
                    width: 46,
                    child: Transform.rotate(
                      angle: 0.35,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(alpha: 0.30),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  _content(ink),
                ],
              ),
            ),
          ),
        );
      case SpringButtonStyle.neumorphic:
        final base = dark
            ? context.springOpaqueCard
            : Color.lerp(context.springSurface, context.springPrimary, 0.07)!;
        button = AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          height: height,
          width: w,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          decoration: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(18),
            boxShadow: _pressed
                ? [
                    BoxShadow(
                      color: dark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.white,
                      blurRadius: 6,
                      offset: const Offset(-2, -2),
                    ),
                    BoxShadow(
                      color: dark
                          ? Colors.black.withValues(alpha: 0.7)
                          : context.springSubInk.withValues(alpha: 0.28),
                      blurRadius: 6,
                      offset: const Offset(3, 3),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: dark
                          ? Colors.white.withValues(alpha: 0.09)
                          : Colors.white,
                      blurRadius: 14,
                      offset: const Offset(-6, -6),
                    ),
                    BoxShadow(
                      color: dark
                          ? Colors.black.withValues(alpha: 0.75)
                          : context.springSubInk.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(7, 7),
                    ),
                  ],
          ),
          alignment: Alignment.center,
          child: _content(ink),
        );
      case SpringButtonStyle.brutalist:
        final fg = dark ? Colors.black : ink;
        button = AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(
              _pressed ? 4 : 0, _pressed ? 4 : 0, 0),
          height: height,
          width: w,
          padding: const EdgeInsets.symmetric(horizontal: 26),
          decoration: BoxDecoration(
            color: dark ? context.springAccent : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: dark ? Colors.white : context.springInk, width: 2.4),
            boxShadow: [
              BoxShadow(
                color: dark ? Colors.white : context.springInk,
                offset: Offset(_pressed ? 1 : 6, _pressed ? 1 : 6),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: _content(fg),
        );
      case SpringButtonStyle.auroraGlow:
        button = AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final t = Curves.easeInOut.transform(_pulse.value);
            return Container(
              height: height,
              width: w,
              padding: const EdgeInsets.symmetric(horizontal: 28),
              decoration: BoxDecoration(
                color: dark
                    ? context.springOpaqueCard
                    : _springDeepen(context.springDeep, 0.22),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Color.lerp(context.springPrimary,
                      context.springAccent, t)!,
                  width: 1.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color.lerp(context.springDeep,
                            context.springAccent, t)!
                        .withValues(alpha: 0.35 + 0.30 * t),
                    blurRadius: 22 + 14 * t,
                    spreadRadius: 1,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: child,
            );
          },
          child: _content(Colors.white),
        );
      case SpringButtonStyle.clay:
        button = AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _pressed ? 2 : 0, 0),
          height: height + 4,
          width: w,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _springLighten(context.springPrimary, 0.18),
                context.springPrimary,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: context.springDeep.withValues(alpha: 0.45),
                blurRadius: _pressed ? 10 : 20,
                offset: Offset(0, _pressed ? 5 : 12),
              ),
              // Inner puffy highlight (top) via inset-like light shadow.
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.30),
                blurRadius: 10,
                offset: const Offset(-4, -6),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: _content(Colors.white),
        );
      case SpringButtonStyle.tactile3d:
        final edge = _pressed ? 2.0 : 7.0;
        button = SizedBox(
          height: height + 7,
          width: w,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: height,
                child: Container(
                  decoration: BoxDecoration(
                    color: context.springDeep,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 110),
                curve: Curves.easeOutCubic,
                left: 0,
                right: 0,
                bottom: edge,
                height: height,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  decoration: BoxDecoration(
                    gradient: context.springFlood,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: _content(Colors.white),
                ),
              ),
            ],
          ),
        );
      case SpringButtonStyle.morphing:
        button = AnimatedContainer(
          duration: const Duration(milliseconds: 480),
          curve: Curves.easeOutCubic,
          height: height,
          width: w ?? 210,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            gradient: _morphed
                ? LinearGradient(
                    colors: [_springLighten(SpringColors.success), SpringColors.success])
                : context.springFlood,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: (_morphed
                        ? SpringColors.success
                        : context.springDeep)
                    .withValues(alpha: 0.40),
                blurRadius: 20,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: CurvedAnimation(
                  parent: animation, curve: Curves.easeOutBack),
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.3), end: Offset.zero)
                    .animate(animation),
                child: child,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey<bool>(_morphed),
              child: _content(Colors.white),
            ),
          ),
        );
    }

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: _tap,
      child: AnimatedScale(
        scale: _pressed &&
                widget.style != SpringButtonStyle.brutalist &&
                widget.style != SpringButtonStyle.tactile3d
            ? 0.965
            : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: button,
      ),
    );
  }
}


// ===========================================================================
// SPRING BUTTONS — orbit / ripple / split / stepper / speed-dial / ring
// ===========================================================================

/// Darkens [color] for gradient ends and pressed states.
Color _springDeepen(Color color, [double amount = 0.16]) {
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
      .toColor();
}

/// Lightens [color] for gradient starts and highlights.
Color _springLighten(Color color, [double amount = 0.14]) {
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
      .toColor();
}

/// A pill button whose satellite dot orbits the rim when tapped.
///
/// The dot sweeps once around an elliptical track while the label stays
/// put, then settles back — a small "launch" moment for primary actions.
///
/// Controlled API: [label], [onTap], optional [icon] and [color]
/// (defaults to the ambient [SpringPalette] primary). Works in both
/// light and dark themes.
///
/// ```dart
/// SpringOrbitButton(label: 'Launch', icon: Icons.rocket_launch_rounded,
///     onTap: () {})
/// ```
class SpringOrbitButton extends StatefulWidget {
  /// Creates an orbit button.
  const SpringOrbitButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.color,
  });

  /// Button text.
  final String label;

  /// Called on tap; null disables the button.
  final VoidCallback? onTap;

  /// Optional leading icon.
  final IconData? icon;

  /// Brand colour; defaults to the ambient palette primary.
  final Color? color;

  @override
  State<SpringOrbitButton> createState() => _SpringOrbitButtonState();
}

class _SpringOrbitButtonState extends State<SpringOrbitButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void dispose() {
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? context.springPrimary;
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: PressScale(
        onTap: enabled
            ? () {
                _orbit.forward(from: 0);
                widget.onTap!.call();
              }
            : null,
        child: AnimatedBuilder(
          animation: _orbit,
          builder: (context, child) {
            final t = Curves.easeInOutCubic.transform(_orbit.value);
            final angle = -math.pi / 2 + t * math.pi * 2;
            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Elliptical orbit track: faint at rest, brighter in
                // flight, never fully gone.
                Positioned.fill(
                  child: CustomPaint(
                    painter: _OrbitTrackPainter(
                      color: context.springAccent.withValues(
                          alpha: _orbit.isAnimating
                              ? 0.20 + 0.35 * (1 - t)
                              : 0.20),
                    ),
                  ),
                ),
                child!,
                // Satellite dot parks at the top when idle.
                Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final rx = c.maxWidth / 2 + 7;
                        final ry = c.maxHeight / 2 + 7;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: c.maxWidth / 2 + math.cos(angle) * rx - 6,
                              top: c.maxHeight / 2 + math.sin(angle) * ry - 6,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutBack,
                                width: _orbit.isAnimating ? 12 : 9,
                                height: _orbit.isAnimating ? 12 : 9,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: context.springAccent,
                                  boxShadow: [
                                    BoxShadow(
                                      color: context.springAccent
                                          .withValues(alpha: 0.50),
                                      blurRadius: 10,
                                      spreadRadius: 2,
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
              ],
            );
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            height: 58,
            padding: const EdgeInsets.symmetric(horizontal: 30),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: enabled
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_springLighten(base), _springDeepen(base)],
                    )
                  : LinearGradient(colors: [
                      context.springSubInk.withValues(alpha: 0.18),
                      context.springSubInk.withValues(alpha: 0.18),
                    ]),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: base.withValues(
                            alpha: context.springIsDark ? 0.5 : 0.38),
                        blurRadius: 24,
                        offset: const Offset(0, 11),
                      ),
                    ]
                  : const [BoxShadow(color: Colors.transparent)],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: Colors.white, size: 20),
                  const SizedBox(width: 9),
                ],
                Text(
                  widget.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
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

class _OrbitTrackPainter extends CustomPainter {
  const _OrbitTrackPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width + 14,
      height: size.height + 14,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_OrbitTrackPainter old) => old.color != color;
}

/// An outlined button that floods with colour from the exact touch point.
///
/// Tap anywhere: a radial fill grows from your finger until the whole
/// pill is solid, the label flips to white, then it drains back.
///
/// Controlled API: [label], [onTap], optional [icon] and [color]
/// (defaults to the ambient palette primary). Both themes supported.
///
/// ```dart
/// SpringRippleFillButton(label: 'Continue', onTap: () {})
/// ```
class SpringRippleFillButton extends StatefulWidget {
  /// Creates a ripple-fill button.
  const SpringRippleFillButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.color,
  });

  /// Button text.
  final String label;

  /// Called on tap; null disables the button.
  final VoidCallback? onTap;

  /// Optional leading icon.
  final IconData? icon;

  /// Fill and border colour; defaults to the ambient palette primary.
  final Color? color;

  @override
  State<SpringRippleFillButton> createState() =>
      _SpringRippleFillButtonState();
}

class _SpringRippleFillButtonState extends State<SpringRippleFillButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  Offset _origin = const Offset(0.5, 0.5);

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  void _tap(TapDownDetails details, Size size) {
    if (widget.onTap == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _origin = Offset(
        (details.localPosition.dx / size.width).clamp(0.0, 1.0),
        (details.localPosition.dy / size.height).clamp(0.0, 1.0),
      );
    });
    _fill.forward(from: 0).whenComplete(() {
      if (mounted) {
        _fill.animateBack(0,
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic);
      }
    });
    widget.onTap!.call();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? context.springPrimary;
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width =
              constraints.hasBoundedWidth ? constraints.maxWidth : 240.0;
          final size = Size(width, 58);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: enabled ? (d) => _tap(d, size) : null,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: AnimatedBuilder(
                animation: _fill,
                builder: (context, _) {
                  final t = Curves.easeOutCubic.transform(_fill.value);
                  final filled = t > 0.45;
                  final fg = Color.lerp(
                      enabled ? context.springInk : context.springMutedIcon,
                      Colors.white,
                      (t * 1.6).clamp(0.0, 1.0))!;
                  return Container(
                    width: width,
                    height: 58,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: context.springCard,
                      border: Border.all(
                        color: enabled
                            ? base.withValues(alpha: 0.65)
                            : context.springSubInk.withValues(alpha: 0.25),
                        width: 1.6,
                      ),
                    ),
                    child: Stack(
                      children: [
                        if (t > 0)
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _RippleFillPainter(
                                origin: _origin,
                                progress: t,
                                color: base,
                                deep: _springDeepen(base),
                              ),
                            ),
                          ),
                        Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.icon != null) ...[
                                Icon(
                                  widget.icon,
                                  size: 20,
                                  color: filled ? fg : (enabled ? base : fg),
                                ),
                                const SizedBox(width: 9),
                              ],
                              Text(
                                widget.label,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: fg,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RippleFillPainter extends CustomPainter {
  const _RippleFillPainter({
    required this.origin,
    required this.progress,
    required this.color,
    required this.deep,
  });

  final Offset origin;
  final double progress;
  final Color color;
  final Color deep;

  @override
  void paint(Canvas canvas, Size size) {
    final centre =
        Offset(origin.dx * size.width, origin.dy * size.height);
    final maxRadius = math.max(
      math.max(centre.dx, size.width - centre.dx),
      math.max(centre.dy, size.height - centre.dy),
    );
    final radius = maxRadius * 1.45 * progress;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [_springLighten(color), color, deep],
        stops: const [0, 0.55, 1],
      ).createShader(Rect.fromCircle(center: centre, radius: radius));
    canvas.drawCircle(centre, radius, paint);
  }

  @override
  bool shouldRepaint(_RippleFillPainter old) =>
      old.progress != progress ||
      old.origin != origin ||
      old.color != color ||
      old.deep != deep;
}

/// One secondary action inside a [SpringSplitActionButton] or
/// [SpringExpandFabButton].
class SpringButtonAction {
  /// Creates an action with an [icon] and a [label].
  const SpringButtonAction({required this.icon, required this.label});

  /// Action icon.
  final IconData icon;

  /// Action label, also reported to `onSelected`.
  final String label;
}

/// A split button: main action on the left, chevron segment on the right
/// that unfolds secondary actions inline below it.
///
/// Controlled API: [label] and [onTap] for the main action, [actions]
/// plus [onSelected] for the unfolded choices, optional [icon]/[color].
/// Expansion is internal; selection always reports through [onSelected].
///
/// ```dart
/// SpringSplitActionButton(
///   label: 'Save',
///   onTap: () {},
///   actions: const [
///     SpringButtonAction(icon: Icons.copy_rounded, label: 'Save a copy'),
///   ],
///   onSelected: (label) {},
/// )
/// ```
class SpringSplitActionButton extends StatefulWidget {
  /// Creates a split action button.
  const SpringSplitActionButton({
    super.key,
    required this.label,
    required this.actions,
    this.onTap,
    this.onSelected,
    this.icon,
    this.color,
  });

  /// Main action text.
  final String label;

  /// Secondary actions shown when the chevron segment is tapped.
  final List<SpringButtonAction> actions;

  /// Called when the main segment is tapped; null disables it.
  final VoidCallback? onTap;

  /// Called with the chosen action's label.
  final ValueChanged<String>? onSelected;

  /// Optional icon for the main segment.
  final IconData? icon;

  /// Brand colour; defaults to the ambient palette primary.
  final Color? color;

  @override
  State<SpringSplitActionButton> createState() =>
      _SpringSplitActionButtonState();
}

class _SpringSplitActionButtonState extends State<SpringSplitActionButton> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? context.springPrimary;
    final enabled = widget.onTap != null;
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [_springLighten(base), _springDeepen(base)],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: PressScale(
                onTap: widget.onTap,
                child: Container(
                  height: 58,
                  decoration: BoxDecoration(
                    gradient: enabled
                        ? gradient
                        : LinearGradient(colors: [
                            context.springSubInk.withValues(alpha: 0.18),
                            context.springSubInk.withValues(alpha: 0.18),
                          ]),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                      topRight: Radius.circular(6),
                      bottomRight: Radius.circular(6),
                    ),
                    boxShadow: enabled
                        ? [
                            BoxShadow(
                              color: base.withValues(alpha: 0.35),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ]
                        : const [BoxShadow(color: Colors.transparent)],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.icon != null) ...[
                        Icon(widget.icon, color: Colors.white, size: 20),
                        const SizedBox(width: 9),
                      ],
                      Text(
                        widget.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Semantics(
              button: true,
              label: _open ? 'Hide more actions' : 'Show more actions',
              child: PressScale(
                onTap: widget.actions.isEmpty
                    ? null
                    : () => setState(() => _open = !_open),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  width: 56,
                  height: 58,
                  decoration: BoxDecoration(
                    gradient: _open
                        ? LinearGradient(colors: [
                            context.springSurface,
                            context.springSurface,
                          ])
                        : gradient,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                      topLeft: Radius.circular(6),
                      bottomLeft: Radius.circular(6),
                    ),
                    border: Border.all(
                        color: base.withValues(alpha: _open ? 0.4 : 0),
                        width: 0.8),
                  ),
                  child: AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutBack,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _open ? base : Colors.white,
                      size: 26,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 460),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: context.springCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: context.springSubInk.withValues(alpha: 0.12),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                              alpha: context.springIsDark ? 0.4 : 0.08),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < widget.actions.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 56,
                              color: context.springSubInk
                                  .withValues(alpha: 0.1),
                            ),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration:
                                Duration(milliseconds: 340 + i * 70),
                            curve: Curves.easeOutCubic,
                            builder: (context, v, child) =>
                                Transform.translate(
                              offset: Offset(0, 10 * (1 - v)),
                              child: child,
                            ),
                            child: PressScale(
                            onTap: () {
                              setState(() => _open = false);
                              widget.onSelected
                                  ?.call(widget.actions[i].label);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: base.withValues(alpha: 0.13),
                                      borderRadius:
                                          BorderRadius.circular(12),
                                    ),
                                    child: Icon(widget.actions[i].icon,
                                        color: base, size: 19),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      widget.actions[i].label,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: context.springInk,
                                      ),
                                    ),
                                  ),
                                  Icon(Icons.chevron_right_rounded,
                                      color: context.springMutedIcon,
                                      size: 20),
                                ],
                              ),
                            ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity, height: 0),
        ),
      ],
    );
  }
}

/// A quantity stepper button: minus, rolling count, plus in one pill.
///
/// Fully controlled: the parent owns [value] and updates it from
/// [onChanged]. Buttons disable at [min]/[max] and the count rolls
/// like an odometer. Optional [color] and [label] prefix.
///
/// ```dart
/// SpringCountStepperButton(value: qty, onChanged: (v) => setState(() => qty = v))
/// ```
class SpringCountStepperButton extends StatelessWidget {
  /// Creates a count stepper button.
  const SpringCountStepperButton({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 99,
    this.color,
    this.label,
  });

  /// Current count, owned by the parent.
  final int value;

  /// Called with the requested new count; null disables the stepper.
  final ValueChanged<int>? onChanged;

  /// Lowest allowed count.
  final int min;

  /// Highest allowed count.
  final int max;

  /// Brand colour; defaults to the ambient palette primary.
  final Color? color;

  /// Optional small caption shown above the count, e.g. `Guests`.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final base = color ?? context.springPrimary;
    final canMinus = onChanged != null && value > min;
    final canPlus = onChanged != null && value < max;
    Widget stepButton(IconData icon, bool enabled, VoidCallback onTap) {
      return PressScale(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: enabled
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_springLighten(base), _springDeepen(base)],
                  )
                : LinearGradient(colors: [
                    context.springSubInk.withValues(alpha: 0.14),
                    context.springSubInk.withValues(alpha: 0.14),
                  ]),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: base.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : const [BoxShadow(color: Colors.transparent)],
          ),
          child: Icon(
            icon,
            color: enabled ? Colors.white : context.springMutedIcon,
            size: 22,
          ),
        ),
      );
    }

    return Semantics(
      label: '${label ?? 'Count'} $value',
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: context.springCard,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: context.springSubInk.withValues(alpha: 0.12),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black
                  .withValues(alpha: context.springIsDark ? 0.35 : 0.07),
              blurRadius: 20,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            stepButton(Icons.remove_rounded, canMinus,
                () => onChanged!.call(value - 1)),
            SizedBox(
              width: 76,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (label != null)
                    Text(
                      label!.toUpperCase(),
                      style: TextStyle(
                        fontSize: 9,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                        color: context.springMutedIcon,
                      ),
                    ),
                  RollingNumber(
                    value: value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: context.springInk,
                    ),
                  ),
                ],
              ),
            ),
            stepButton(
                Icons.add_rounded, canPlus, () => onChanged!.call(value + 1)),
          ],
        ),
      ),
    );
  }
}

/// A floating action button that expands into labelled mini actions.
///
/// The plus rotates into a close cross while actions spring out above
/// it with staggered scale and fade. Selection reports through
/// [onSelected] and the dial closes itself.
///
/// Controlled API: [actions], [onSelected], optional [icon]/[color].
/// Actions grow upward from zero height — no space is reserved while
/// collapsed, so place it where upward growth is welcome.
///
/// ```dart
/// SpringExpandFabButton(
///   actions: const [
///     SpringButtonAction(icon: Icons.photo_rounded, label: 'Photo'),
///   ],
///   onSelected: (label) {},
/// )
/// ```
class SpringExpandFabButton extends StatefulWidget {
  /// Creates an expanding speed-dial button.
  const SpringExpandFabButton({
    super.key,
    required this.actions,
    this.onSelected,
    this.icon = Icons.add_rounded,
    this.color,
  });

  /// Actions revealed when expanded, first action nearest the button.
  final List<SpringButtonAction> actions;

  /// Called with the chosen action's label.
  final ValueChanged<String>? onSelected;

  /// Icon shown while collapsed; rotates 45 degrees when open.
  final IconData icon;

  /// Brand colour; defaults to the ambient palette primary.
  final Color? color;

  @override
  State<SpringExpandFabButton> createState() =>
      _SpringExpandFabButtonState();
}

class _SpringExpandFabButtonState extends State<SpringExpandFabButton> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? context.springPrimary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = widget.actions.length - 1; i >= 0; i--)
          AnimatedSize(
            duration: Duration(milliseconds: 340 + i * 70),
            curve: Curves.easeOutCubic,
            alignment: Alignment.bottomRight,
            child: _open
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AnimatedScale(
                      scale: 1,
                      duration: Duration(milliseconds: 380 + i * 70),
                      curve: Curves.easeOutBack,
                      child: PressScale(
                          onTap: () {
                            setState(() => _open = false);
                            widget.onSelected
                                ?.call(widget.actions[i].label);
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 9),
                                decoration: BoxDecoration(
                                  color: context.springCard,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: context.springSubInk
                                        .withValues(alpha: 0.12),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                          alpha:
                                              context.springIsDark ? 0.4 : 0.1),
                                      blurRadius: 16,
                                      offset: const Offset(0, 7),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  widget.actions[i].label,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: context.springInk,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: [
                                    base.withValues(alpha: 0.20),
                                    base.withValues(alpha: 0.10),
                                  ]),
                                  border: Border.all(
                                      color: base.withValues(alpha: 0.35),
                                      width: 0.8),
                                ),
                                child: Icon(widget.actions[i].icon,
                                    color: base, size: 22),
                              ),
                            ],
                          ),
                        ),
                    ),
                  )
                : const SizedBox(width: 64, height: 0),
          ),
        Semantics(
          button: true,
          label: _open ? 'Close actions' : 'Open actions',
          child: PressScale(
            onTap: () => setState(() => _open = !_open),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _open
                      ? [
                          context.springSubInk,
                          _springDeepen(context.springSubInk),
                        ]
                      : [_springLighten(base), _springDeepen(base)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: (_open ? context.springSubInk : base)
                        .withValues(alpha: 0.42),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: AnimatedRotation(
                turns: _open ? 0.125 : 0,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                child: Icon(widget.icon, color: Colors.white, size: 30),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A circular button wrapped in a progress ring.
///
/// The ring animates to [progress] (0..1) whenever it changes — ideal
/// for downloads, uploads and timed confirmations. At 1.0 the centre
/// flips to a check. Fully controlled by the parent.
///
/// ```dart
/// SpringProgressRingButton(progress: 0.65, icon: Icons.download_rounded,
///     onTap: () {})
/// ```
class SpringProgressRingButton extends StatelessWidget {
  /// Creates a progress ring button.
  const SpringProgressRingButton({
    super.key,
    required this.progress,
    this.onTap,
    this.icon = Icons.download_rounded,
    this.color,
    this.size = 84,
    this.label,
  });

  /// Completion from 0 to 1, owned by the parent.
  final double progress;

  /// Called on tap; null disables the button.
  final VoidCallback? onTap;

  /// Centre icon shown before completion.
  final IconData icon;

  /// Ring colour; defaults to the ambient palette primary.
  final Color? color;

  /// Overall diameter in logical pixels.
  final double size;

  /// Optional caption under the button, e.g. `Downloading`.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final base = color ?? context.springPrimary;
    final value = progress.clamp(0.0, 1.0);
    final done = value >= 1;
    final ringColor = done ? SpringColors.success : base;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          enabled: onTap != null,
          label: label ?? 'Progress ${(value * 100).round()} percent',
          child: PressScale(
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: value),
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutCubic,
                builder: (context, animated, _) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: Size.square(size),
                        painter: _ProgressRingPainter(
                          progress: animated,
                          color: ringColor,
                          track: context.springSubInk
                              .withValues(alpha: 0.14),
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutBack,
                        width: size * 0.68,
                        height: size * 0.68,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: done
                                ? [
                                    _springLighten(SpringColors.success),
                                    SpringColors.success,
                                  ]
                                : [
                                    _springLighten(base),
                                    _springDeepen(base),
                                  ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: ringColor.withValues(alpha: 0.4),
                              blurRadius: 18,
                              offset: const Offset(0, 9),
                            ),
                          ],
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 340),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(
                            scale: CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutBack),
                            child: SlideTransition(
                                position: Tween(
                                        begin: const Offset(0, 0.35),
                                        end: Offset.zero)
                                    .animate(animation),
                                child: child),
                          ),
                          child: Icon(
                            done ? Icons.check_rounded : icon,
                            key: ValueKey<bool>(done),
                            color: Colors.white,
                            size: size * 0.34,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: 10),
          Text(
            done ? 'Complete' : '$label · ${(value * 100).round()}%',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: done ? SpringColors.success : context.springSubInk,
            ),
          ),
        ],
      ],
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = Rect.fromLTWH(
        stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);
    if (progress <= 0) return;
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
        rect, -math.pi / 2, math.pi * 2 * progress, false, arcPaint);
    // Glowing head dot at the leading edge.
    final angle = -math.pi / 2 + math.pi * 2 * progress;
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;
    final head = centre + Offset(math.cos(angle), math.sin(angle)) * radius;
    canvas.drawCircle(
      head,
      stroke * 0.85,
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(head, stroke * 0.55, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ProgressRingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}
