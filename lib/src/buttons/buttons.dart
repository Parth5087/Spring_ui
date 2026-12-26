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
            scale: animation,
            child: FadeTransition(opacity: animation, child: child),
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
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.35),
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
            _ => Container(
                key: const ValueKey(2),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 17),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: SpringColors.successGreen,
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
            border: Border.all(color: SpringColors.primaryColor.withValues(alpha: 0.15)),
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
                    gradient: _done ? null : context.springFlood,
                    color: _done ? SpringColors.successGreen : null,
                  ),
                ),
              ),
              Center(
                child: Text(
                  _done ? 'Safe handoff confirmed ✓' : 'Slide to confirm handoff',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: _drag > 0.45 || _done
                        ? Colors.white
                        : context.springSubInk,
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
                  onHorizontalDragUpdate: (d) {
                    if (_done) return;
                    setState(() => _drag = (_drag + d.delta.dx / maxX).clamp(0.0, 1.0));
                  },
                  onHorizontalDragEnd: (_) {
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
                  child: Container(
                    width: thumb,
                    height: thumb,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: SpringColors.shadeColorTwo.withValues(alpha: 0.30),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      _done ? Icons.check_rounded : Icons.chevron_right_rounded,
                      color: _done ? SpringColors.successGreen : SpringColors.shadeColorTwo,
                      size: 30,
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
        if (_fill.value >= 1) {
          HapticFeedback.mediumImpact();
          setState(() => _done = true);
          widget.onConfirmed?.call();
        } else {
          _fill.animateBack(0,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic);
        }
      },
      onTapCancel: () => _fill.animateBack(0,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic),
      child: AnimatedBuilder(
        animation: _fill,
        builder: (context, _) => Container(
          height: 62,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: SpringColors.dangerRed.withValues(alpha: 0.55), width: 1.6),
            color: SpringColors.dangerRed.withValues(alpha: 0.06),
          ),
          child: Stack(
            children: [
              FractionallySizedBox(
                widthFactor: _done ? 1 : _fill.value,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(19),
                    color: _done
                        ? SpringColors.successGreen
                        : SpringColors.dangerRed.withValues(alpha: 0.85),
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
                            : SpringColors.dangerRed),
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
                            : SpringColors.dangerRed,
                      ),
                    ),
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
            boxShadow: [
              BoxShadow(
                color: SpringColors.shadeColorTwo.withValues(alpha: 0.40),
                blurRadius: 24,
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
              if (_stage == 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Preparing your pass…',
                          style: TextStyle(color: context.springSubInk)),
                      Text('${(_p.value * 100).round()}%',
                          style: const TextStyle(fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              PressScale(
                onTap: _start,
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 480),
                  curve: Curves.easeOutCubic,
                  width: double.infinity,
                  height: _stage == 1 ? 16 : 58,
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
                            gradient: _stage == 2 ? null : context.springFlood,
                            color: _stage == 2 ? SpringColors.successGreen : null,
                          ),
                        ),
                      ),
                      if (_stage != 1)
                        Center(
                          child: Text(
                            _stage == 2 ? '✓ Deployed' : 'Deploy Build',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w900),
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
                gradient: _copied ? null : context.springFlood,
                color: _copied ? SpringColors.successGreen : null,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: FadeTransition(opacity: animation, child: child),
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
              gradient: _saved ? context.springFlood : null,
              color: _saved ? null : context.springSurface,
              boxShadow: _saved
                  ? [
                      BoxShadow(
                        color: SpringColors.shadeColorTwo.withValues(alpha: 0.40),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ]
                  : null,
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
                        ? SpringColors.accentYellow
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
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle,
                            size: 9, color: SpringColors.accentYellow),
                        SizedBox(width: 7),
                        Text('Route 4',
                            style: TextStyle(fontWeight: FontWeight.w800)),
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
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.38),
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
              top: _snow ? -13 : -30,
              child: AnimatedOpacity(
                opacity: _snow ? 1 : 0,
                duration: const Duration(milliseconds: 350),
                child: CustomPaint(
                  size: const Size(190, 24),
                  painter: _SnowCapPainter(),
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
        ..color = SpringColors.primaryColor.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(_SnowCapPainter old) => false;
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
          gradient: state == SpringActionButtonState.success || danger
              ? null
              : (enabled ? context.springFlood : null),
          color: state == SpringActionButtonState.success
              ? SpringColors.successGreen
              : (danger
                  ? SpringColors.dangerRed
                  : (enabled
                      ? null
                      : context.springSubInk.withValues(alpha: 0.18))),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: (danger
                            ? SpringColors.dangerRed
                            : SpringColors.shadeColorTwo)
                        .withValues(alpha: 0.38),
                    blurRadius: 22,
                    offset: const Offset(0, 11),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: FadeTransition(opacity: animation, child: child),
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
                      Icon(icon, color: Colors.white, size: 20),
                      const SizedBox(width: 9),
                    ],
                    Text(label,
                        style: const TextStyle(
                            color: Colors.white,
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
          color: context.springCard,
          borderRadius: BorderRadius.circular(32),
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
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w900)),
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
                    ? LinearGradient(colors: [
                        Color(0xFF7C5CFF),
                        Color(0xFFFF8FA3),
                      ])
                    : context.springFlood,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(88 + t * 42),
                  topRight: Radius.circular(128 - t * 44),
                  bottomLeft: Radius.circular(122 - t * 38),
                  bottomRight: Radius.circular(84 + t * 46),
                ),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.shadeColorTwo.withValues(alpha: 0.42),
                    blurRadius: 34,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.directions_bus_rounded,
                        color: Colors.white, size: 46),
                    SizedBox(height: 9),
                    Text('Book Trip',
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
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: SpringColors.accentYellow.withValues(alpha: 0.2),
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
                            fontSize: 16, fontWeight: FontWeight.w900)),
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
                          color: SpringColors.dangerRed,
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
          AnimatedBuilder(
            animation: _fly,
            builder: (context, _) {
              if (!_fly.isAnimating) return const SizedBox.shrink();
              final t = Curves.easeInOutCubic.transform(_fly.value);
              return Positioned(
                left: 30 + t * 235,
                top: 16 - math.sin(t * math.pi) * 58,
                child: Transform.scale(
                  scale: 1 - t * 0.55,
                  child: const Text('🎧', style: TextStyle(fontSize: 34)),
                ),
              );
            },
          ),
          const SizedBox(height: 84),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SpringActionButton(
              label: 'Add to Cart',
              icon: Icons.add_shopping_cart_rounded,
              onTap: () {
                _fly.forward(from: 0).whenComplete(() {
                  if (mounted) {
                    HapticFeedback.mediumImpact();
                    setState(() => _count++);
                  }
                });
              },
            ),
          ),
        ],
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
          decoration: BoxDecoration(gradient: context.springFlood),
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
                            Colors.white.withValues(alpha: 0.55),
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
                    SpringColors.primary
                        .withValues(alpha: dark ? 0.22 : 0.18),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? 0.35 : 0.8),
                  width: 1.2,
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
                    SpringColors.primary
                        .withValues(alpha: dark ? 0.20 : 0.12),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? 0.55 : 0.9),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: SpringColors.primary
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
                    top: 5,
                    left: 24,
                    right: 24,
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: 0.85),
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
                              Colors.white.withValues(alpha: 0.55),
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
        final base = dark ? const Color(0xFF141B2E) : const Color(0xFFE8EDF5);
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
                          : const Color(0xFFB9C4D8),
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
                          : const Color(0xFFB9C4D8),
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
            color: dark ? SpringColors.accent : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: dark ? Colors.white : Colors.black, width: 2.4),
            boxShadow: [
              BoxShadow(
                color: dark ? Colors.white : Colors.black,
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
                color: const Color(0xFF0A1120),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Color.lerp(const Color(0xFF38BDF8),
                      const Color(0xFF818CF8), t)!,
                  width: 1.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color.lerp(const Color(0xFF2563EB),
                            const Color(0xFF7C3AED), t)!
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
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7FB2FF), SpringColors.primary],
            ),
            boxShadow: [
              BoxShadow(
                color: SpringColors.deep.withValues(alpha: 0.45),
                blurRadius: _pressed ? 10 : 20,
                offset: Offset(0, _pressed ? 5 : 12),
              ),
              // Inner puffy highlight (top) via inset-like light shadow.
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.55),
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
                    color: SpringColors.deep,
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
                    colors: [Color(0xFF34C759), SpringColors.success])
                : context.springFlood,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: (_morphed
                        ? SpringColors.success
                        : SpringColors.primary)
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
              child: FadeTransition(opacity: animation, child: child),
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
