part of 'inputs.dart';

// ---------------------------------------------------------------------------
// Radio
// ---------------------------------------------------------------------------

/// Visual style for [SpringRadio].
enum SpringRadioStyle {
  /// A satellite dot orbits the ring, then docks in the centre.
  orbit,

  /// A filled disc slides across like an eclipse covering the ring.
  eclipse,

  /// Sonar rings ping outward when the option is selected.
  sonar,

  /// The circle stretches into a pill with a check inside.
  morphPill,

  /// A glossy liquid droplet forms and settles in the ring.
  liquidDropRadio,

  /// The ring stretches like an elastic band, then snaps round.
  elasticBandRadio,

  /// Concentric wave rings ripple through the selected circle.
  waveRingRadio,
}

/// A controlled radio option with seven animation styles.
///
/// Real-use API: pass this option's [value], the group's
/// [groupValue] and [onChanged]; selected when they are equal.
///
/// ```dart
/// SpringRadio<String>(
///   value: 'card',
///   groupValue: method,
///   label: 'Card',
///   style: SpringRadioStyle.orbit,
///   onChanged: (v) => setState(() => method = v),
/// )
/// ```
class SpringRadio<T> extends StatefulWidget {
  /// Creates a radio option.
  const SpringRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.label,
    this.subtitle,
    this.style = SpringRadioStyle.orbit,
    this.color,
  });

  /// This option's value.
  final T value;

  /// The group's currently selected value.
  final T? groupValue;

  /// Called with [value] when this option is tapped.
  final ValueChanged<T> onChanged;

  /// Optional label shown beside the indicator.
  final String? label;

  /// Optional secondary line under [label].
  final String? subtitle;

  /// Animation style.
  final SpringRadioStyle style;

  /// Recolors the selected state; null uses the active palette.
  final Color? color;

  @override
  State<SpringRadio<T>> createState() => _SpringRadioState<T>();
}

class _SpringRadioState<T> extends State<SpringRadio<T>>
    with SingleTickerProviderStateMixin {
  bool get _selected => widget.value == widget.groupValue;

  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: _selected ? 1 : 0,
  );

  @override
  void didUpdateWidget(SpringRadio<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasSelected = oldWidget.value == oldWidget.groupValue;
    if (_selected != wasSelected) {
      _selected ? _anim.forward() : _anim.reverse();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Widget _indicator(BuildContext context, double t, SpringPalette palette) {
    final e = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    final back = Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
    final ring = Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.springOpaqueCard,
        border: Border.all(
          color: Color.lerp(context.springSubInk.withValues(alpha: 0.4),
              palette.primary, e)!,
          width: 2.2,
        ),
      ),
    );
    switch (widget.style) {
      case SpringRadioStyle.orbit:
        final angle = -math.pi / 2 + (1 - e) * math.pi * 1.6;
        final radius = 15 * (1 - e);
        return SizedBox(
          width: 50,
          height: 46,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.hardEdge,
            children: [
              ring,
              Transform.translate(
                offset: Offset(math.cos(angle) * radius,
                    math.sin(angle) * radius),
                child: Container(
                  width: 9 + 5 * e,
                  height: 9 + 5 * e,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: palette.flood,
                    boxShadow: [
                      BoxShadow(
                          color: palette.deep.withValues(alpha: 0.4 * e),
                          blurRadius: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      case SpringRadioStyle.eclipse:
        return SizedBox(
          width: 50,
          height: 46,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ring,
              ClipOval(
                child: SizedBox(
                  width: 26,
                  height: 26,
                  child: Transform.translate(
                    offset: Offset(-27 * (1 - e), 0),
                    child: Container(
                      decoration: BoxDecoration(gradient: palette.flood),
                    ),
                  ),
                ),
              ),
              Opacity(
                opacity: t,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: Colors.white),
                ),
              ),
            ],
          ),
        );
      case SpringRadioStyle.sonar:
        return SizedBox(
          width: 50,
          height: 46,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.hardEdge,
            children: [
              if (t > 0 && t < 1)
                for (var i = 0; i < 2; i++)
                  Container(
                    width: 30 + 16 * ((t + i * 0.35) % 1),
                    height: 30 + 16 * ((t + i * 0.35) % 1),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: palette.primary.withValues(
                            alpha: 0.55 * (1 - ((t + i * 0.35) % 1))),
                        width: 2,
                      ),
                    ),
                  ),
              ring,
              Transform.scale(
                scale: back.clamp(0.0, 1.2),
                child: Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, gradient: palette.flood),
                ),
              ),
            ],
          ),
        );
      case SpringRadioStyle.morphPill:
        return SizedBox(
          width: 50,
          height: 46,
          child: Center(
            child: Container(
          width: 30 + 18 * e,
          height: 30,
          decoration: BoxDecoration(
            gradient: e > 0.02 ? palette.flood : null,
            color: e > 0.02 ? null : context.springOpaqueCard,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Color.lerp(context.springSubInk.withValues(alpha: 0.4),
                  Colors.transparent, e)!,
              width: 2,
            ),
          ),
          child: Center(
            child: Transform.scale(
              scale: back,
              child: Icon(Icons.check_rounded,
                  size: 17,
                  color: Colors.white.withValues(alpha: t.clamp(0.0, 1.0))),
            ),
          ),
            ),
          ),
        );
      case SpringRadioStyle.liquidDropRadio:
        final squash=math.sin(e*math.pi);
        return SizedBox(width:50,height:46,child:Stack(alignment:Alignment.center,clipBehavior:Clip.hardEdge,children:[ring,
            Transform.translate(offset:Offset(0,-6*(1-e)),child:Transform.scale(scaleX:back*(1+.25*squash),scaleY:back*(1-.18*squash),
            child:Container(width:19,height:23,decoration:BoxDecoration(gradient:palette.flood,borderRadius:const BorderRadius.only(topLeft:Radius.circular(19),
            topRight:Radius.circular(19),bottomLeft:Radius.circular(19),bottomRight:Radius.circular(4))),child:Align(alignment:const Alignment(-.35,
            -.35),child:Container(width:5,height:5,decoration:const BoxDecoration(shape:BoxShape.circle,color:Colors.white))))))]));
      case SpringRadioStyle.elasticBandRadio:
        final stretch=math.sin(e*math.pi);
        return SizedBox(width:50,height:46,child:Stack(alignment:Alignment.center,children:[Container(width:30+18*stretch,
            height:30-7*stretch,decoration:BoxDecoration(borderRadius:BorderRadius.circular(999),border:Border.all(color:Color.lerp(context.springSubInk.withValues(alpha:.4),
            palette.primary,e)!,width:2.4))),Transform.scale(scale:back.clamp(0.0,1.2),child:Container(width:15,
            height:15,decoration:BoxDecoration(shape:BoxShape.circle,gradient:palette.flood)))]));
      case SpringRadioStyle.waveRingRadio:
        return SizedBox(width:50,height:46,child:Stack(alignment:Alignment.center,clipBehavior:Clip.hardEdge,children:[CustomPaint(size:const Size(42,
            42),painter:_WaveRingPainter(t,palette.primary)),Transform.scale(scale:back.clamp(0.0,1.2),child:Container(width:14,
            height:14,decoration:BoxDecoration(shape:BoxShape.circle,gradient:palette.flood)))]));

    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context, widget.color);
    return _springA11y(
      label: widget.label ?? 'Radio option',
      hint: widget.subtitle,
      selected: _selected,
      checked: _selected,
      inMutuallyExclusiveGroup: true,
      onActivate: () => widget.onChanged(widget.value),
      touchTarget: true,
      child: PressScale(
        onTap: () => widget.onChanged(widget.value),
        child: AnimatedContainer(
          duration: _motionDuration(
            context,
            const Duration(milliseconds: 320),
          ),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _selected
                ? palette.primary.withValues(alpha: 0.10)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _anim,
                  builder: (context, _) =>
                      _indicator(context, _anim.value, palette),
                ),
              ),
              if (widget.label != null) ...[
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 320),
                      style: TextStyle(
                          fontWeight:
                              _selected ? FontWeight.w800 : FontWeight.w600,
                          color: _selected
                              ? context.springInk
                              : context.springSubInk),
                      child: Text(widget.label!),
                    ),
                    if (widget.subtitle != null)
                      Text(widget.subtitle!,
                          style: TextStyle(
                              fontSize: 12, color: context.springSubInk)),
                  ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

