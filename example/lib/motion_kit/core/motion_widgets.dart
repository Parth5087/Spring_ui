import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'motion_theme.dart';

const kDur = Duration(milliseconds: 350);

/// Press karta nano thay (tactile feel)
class Press extends StatefulWidget {
  const Press({super.key, required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) => _set(false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _down ? 0.9 : 1,
          duration: const Duration(milliseconds: 100),
          child: widget.child,
        ),
      );
}

/// Sliding indicator vado segmented control (tabs, presets, view switch)
class SlidingSegment extends StatelessWidget {
  const SlidingSegment({
    super.key,
    required this.count,
    required this.index,
    required this.onChanged,
    required this.itemBuilder,
    required this.indicator,
    this.height = 48,
    this.padding = 4,
    this.decoration,
    this.curve = Curves.easeOutCubic,
  });

  final int count, index;
  final ValueChanged<int> onChanged;
  final Widget Function(int i, bool selected) itemBuilder;
  final Widget indicator;
  final double height, padding;
  final BoxDecoration? decoration;
  final Curve curve;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        padding: EdgeInsets.all(padding),
        decoration: decoration ?? context.motion.box(),
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth / count;
          return Stack(children: [
            AnimatedPositioned(
              duration: kDur,
              curve: curve,
              left: w * index,
              width: w,
              top: 0,
              bottom: 0,
              child: indicator,
            ),
            Row(children: [
              for (var i = 0; i < count; i++)
                Expanded(
                  child: Press(
                    onTap: () => onChanged(i),
                    child: SizedBox.expand(
                      child: Center(child: itemBuilder(i, i == index)),
                    ),
                  ),
                ),
            ]),
          ]);
        }),
      );
}

/// Text color smooth rite badlay
Widget label(String text, bool selected,
        {Color? on, Color? off, double size = 14}) =>
    Builder(
      builder: (context) => AnimatedDefaultTextStyle(
        duration: kDur,
        style: TextStyle(
            color: selected
                ? (on ?? context.motion.onThumb)
                : (off ?? context.motion.muted),
            fontSize: size,
            fontWeight: FontWeight.w600),
        child: Text(text),
      ),
    );

/// Liquid effect: aagal ni edge jaldi jay, pachal ni modi aave
class StretchIndicator extends StatefulWidget {
  const StretchIndicator({
    super.key,
    required this.index,
    required this.count,
    required this.child,
  });
  final int index, count;
  final Widget child;
  @override
  State<StretchIndicator> createState() => _StretchState();
}

class _StretchState extends State<StretchIndicator>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500), value: 1);
  late double _fromL = widget.index.toDouble();
  late double _fromR = _fromL + 1;
  late double _l = _fromL, _r = _fromR;

  @override
  void didUpdateWidget(StretchIndicator old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _fromL = _l;
      _fromR = _r;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final w = box.maxWidth / widget.count;
            final right = widget.index > _fromL;
            final fast = const Interval(0, .65, curve: Curves.easeOutCubic)
                .transform(_c.value);
            final slow = const Interval(.25, 1, curve: Curves.easeOutCubic)
                .transform(_c.value);
            _l = _fromL + (widget.index - _fromL) * (right ? slow : fast);
            _r = _fromR + (widget.index + 1 - _fromR) * (right ? fast : slow);
            return Stack(children: [
              Positioned(
                left: _l * w,
                width: (_r - _l) * w,
                top: 0,
                bottom: 0,
                child: widget.child,
              ),
            ]);
          },
        ),
      );
}
