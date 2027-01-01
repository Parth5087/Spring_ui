// 11 premium toggles. Vapar: SymbioteToggle(value: on, onChanged: (v) {})
// value na aapo to toggle potani state pote sachve che.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/micro.dart';
import '../core/pen.dart';

part 'art.dart';
part 'toggles.dart';

class _PremiumToggle extends StatefulWidget {
  const _PremiumToggle({
    required this.art,
    required this.seconds,
    required this.name,
    required this.value,
    required this.onChanged,
    required this.width,
  });

  final String art, name;
  final double seconds, width;
  final bool? value;
  final ValueChanged<bool>? onChanged;

  @override
  State<_PremiumToggle> createState() => _PremiumState();
}

class _PremiumState extends State<_PremiumToggle> {
  late final _ToggleSim _sim =
      _ToggleSim(widget.art, widget.seconds, widget.value ?? false);

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) _sim.on = value;
    _sim.tap = () {
      final next = !_sim.on;
      // controlled hoy to parent value badle tyare j khase
      if (widget.value == null) _sim.on = next;
      HapticFeedback.mediumImpact();
      widget.onChanged?.call(next);
    };
    return Semantics(
      toggled: _sim.on,
      button: true,
      onTap: _sim.tap,
      child: SizedBox(
        width: widget.width,
        height: widget.width * 184 / 300,
        child: FittedBox(
          child: MicroCanvas(
              sim: _sim, size: const Size(300, 184), label: widget.name),
        ),
      ),
    );
  }
}

class _ToggleSim extends MicroSim {
  _ToggleSim(this.key, this.seconds, this.on) : progress = on ? 1.0 : 0.0;

  final String key;
  final double seconds;
  bool on;
  double progress;
  VoidCallback? tap;
  final _art = _Art();

  @override
  void up(Offset p) => tap?.call();

  @override
  void step(double dt) {
    final d = dt / seconds;
    progress = (progress + (on ? d : -d)).clamp(0.0, 1.0);
  }

  @override
  bool get busy => true; // nani halchal satat chalu

  @override
  void paint(Canvas c, Size size) {
    _art
      ..canvas = c
      ..p = progress
      ..t = time
      ..on = on
      ..dark = style.dark
      ..draw(key);
  }
}
