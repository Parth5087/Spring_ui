// AA FILE tools/gen.py BANAVE CHE.
part of 'classic.dart';

class _Frame extends StatelessWidget {
  const _Frame(this.sim, this.size, this.width, this.label);
  final MicroSim sim;
  final Size size;
  final double width;
  final String label;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: width * size.height / size.width,
        child: FittedBox(
            child: MicroCanvas(
                sim: sim,
                size: size,
                drag: sim is _WheelSim || sim is _StockSim,
                label: label)),
      );
}

class ElasticSwitch extends StatefulWidget {
  const ElasticSwitch({super.key, this.value, this.onChanged, this.width = 200});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  State<ElasticSwitch> createState() => _ElasticSwitchState();
}

class _ElasticSwitchState extends State<ElasticSwitch> {
  late final _ToggleSim _sim =
      _ToggleSim('elastic', 0.55, widget.value ?? false);

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) _sim.on = value;
    _sim.tap = () {
      final next = !_sim.on;
      if (widget.value == null) _sim.on = next;
      HapticFeedback.mediumImpact();
      _sim.wake?.call();
      widget.onChanged?.call(next);
    };
    return _Frame(_sim, const Size(200, 100), widget.width, 'Elastic Switch');
  }
}

class LiquidMorph extends StatefulWidget {
  const LiquidMorph({super.key, this.value, this.onChanged, this.width = 200});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  State<LiquidMorph> createState() => _LiquidMorphState();
}

class _LiquidMorphState extends State<LiquidMorph> {
  late final _ToggleSim _sim =
      _ToggleSim('morph', 0.7, widget.value ?? false);

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) _sim.on = value;
    _sim.tap = () {
      final next = !_sim.on;
      if (widget.value == null) _sim.on = next;
      HapticFeedback.mediumImpact();
      _sim.wake?.call();
      widget.onChanged?.call(next);
    };
    return _Frame(_sim, const Size(200, 100), widget.width, 'Liquid Morph');
  }
}

class DayNight extends StatefulWidget {
  const DayNight({super.key, this.value, this.onChanged, this.width = 200});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  State<DayNight> createState() => _DayNightState();
}

class _DayNightState extends State<DayNight> {
  late final _ToggleSim _sim =
      _ToggleSim('daynight', 0.8, widget.value ?? true);

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) _sim.on = value;
    _sim.tap = () {
      final next = !_sim.on;
      if (widget.value == null) _sim.on = next;
      HapticFeedback.mediumImpact();
      _sim.wake?.call();
      widget.onChanged?.call(next);
    };
    return _Frame(_sim, const Size(200, 100), widget.width, 'Day Night');
  }
}

class Rocker3D extends StatefulWidget {
  const Rocker3D({super.key, this.value, this.onChanged, this.width = 200});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  State<Rocker3D> createState() => _Rocker3DState();
}

class _Rocker3DState extends State<Rocker3D> {
  late final _ToggleSim _sim =
      _ToggleSim('rocker', 0.3, widget.value ?? false);

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) _sim.on = value;
    _sim.tap = () {
      final next = !_sim.on;
      if (widget.value == null) _sim.on = next;
      HapticFeedback.mediumImpact();
      _sim.wake?.call();
      widget.onChanged?.call(next);
    };
    return _Frame(_sim, const Size(200, 100), widget.width, '3D Rocker');
  }
}

class ViewSwitch extends StatefulWidget {
  const ViewSwitch({super.key, this.value, this.onChanged, this.width = 200});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  State<ViewSwitch> createState() => _ViewSwitchState();
}

class _ViewSwitchState extends State<ViewSwitch> {
  late final _ToggleSim _sim =
      _ToggleSim('view', 0.5, widget.value ?? false);

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) _sim.on = value;
    _sim.tap = () {
      final next = !_sim.on;
      if (widget.value == null) _sim.on = next;
      HapticFeedback.mediumImpact();
      _sim.wake?.call();
      widget.onChanged?.call(next);
    };
    return _Frame(_sim, const Size(200, 100), widget.width, 'View Switch');
  }
}

class LockToggle extends StatefulWidget {
  const LockToggle({super.key, this.value, this.onChanged, this.width = 200});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  State<LockToggle> createState() => _LockToggleState();
}

class _LockToggleState extends State<LockToggle> {
  late final _ToggleSim _sim =
      _ToggleSim('lock', 0.6, widget.value ?? true);

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) _sim.on = value;
    _sim.tap = () {
      final next = !_sim.on;
      if (widget.value == null) _sim.on = next;
      HapticFeedback.mediumImpact();
      _sim.wake?.call();
      widget.onChanged?.call(next);
    };
    return _Frame(_sim, const Size(200, 100), widget.width, 'Lock');
  }
}

class SoundToggle extends StatefulWidget {
  const SoundToggle({super.key, this.value, this.onChanged, this.width = 200});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  State<SoundToggle> createState() => _SoundToggleState();
}

class _SoundToggleState extends State<SoundToggle> {
  late final _ToggleSim _sim =
      _ToggleSim('sound', 0.45, widget.value ?? false);

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) _sim.on = value;
    _sim.tap = () {
      final next = !_sim.on;
      if (widget.value == null) _sim.on = next;
      HapticFeedback.mediumImpact();
      _sim.wake?.call();
      widget.onChanged?.call(next);
    };
    return _Frame(_sim, const Size(200, 100), widget.width, 'Sound');
  }
}

class PowerDial extends StatefulWidget {
  const PowerDial({super.key, this.value, this.onChanged, this.width = 200});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  State<PowerDial> createState() => _PowerDialState();
}

class _PowerDialState extends State<PowerDial> {
  late final _ToggleSim _sim =
      _ToggleSim('power', 0.8, widget.value ?? false);

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) _sim.on = value;
    _sim.tap = () {
      final next = !_sim.on;
      if (widget.value == null) _sim.on = next;
      HapticFeedback.mediumImpact();
      _sim.wake?.call();
      widget.onChanged?.call(next);
    };
    return _Frame(_sim, const Size(200, 100), widget.width, 'Power');
  }
}

class UnderlineTabs extends StatefulWidget {
  const UnderlineTabs({super.key, this.initial = 0, this.onChanged, this.width = 340});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<UnderlineTabs> createState() => _UnderlineTabsState();
}

class _UnderlineTabsState extends State<UnderlineTabs> {
  late final _TabSim _sim = _TabSim('underline', 3, widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(340, 72), widget.width, 'Sliding Underline');
  }
}

class PillTabs extends StatefulWidget {
  const PillTabs({super.key, this.initial = 0, this.onChanged, this.width = 340});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<PillTabs> createState() => _PillTabsState();
}

class _PillTabsState extends State<PillTabs> {
  late final _TabSim _sim = _TabSim('pill', 3, widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(340, 72), widget.width, 'Floating Pill');
  }
}

class ElasticTabs extends StatefulWidget {
  const ElasticTabs({super.key, this.initial = 1, this.onChanged, this.width = 340});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<ElasticTabs> createState() => _ElasticTabsState();
}

class _ElasticTabsState extends State<ElasticTabs> {
  late final _TabSim _sim = _TabSim('elasticTabs', 3, widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(340, 72), widget.width, 'Elastic Indicator');
  }
}

class SegmentedTabs extends StatefulWidget {
  const SegmentedTabs({super.key, this.initial = 1, this.onChanged, this.width = 340});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<SegmentedTabs> createState() => _SegmentedTabsState();
}

class _SegmentedTabsState extends State<SegmentedTabs> {
  late final _TabSim _sim = _TabSim('segmented', 3, widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(340, 72), widget.width, 'Segmented Control');
  }
}

class ExpandingTabs extends StatefulWidget {
  const ExpandingTabs({super.key, this.initial = 1, this.onChanged, this.width = 340});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<ExpandingTabs> createState() => _ExpandingTabsState();
}

class _ExpandingTabsState extends State<ExpandingTabs> {
  late final _TabSim _sim = _TabSim('expanding', 4, widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(340, 72), widget.width, 'Expanding Tab');
  }
}

class IconMorphTabs extends StatefulWidget {
  const IconMorphTabs({super.key, this.initial = 1, this.onChanged, this.width = 340});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<IconMorphTabs> createState() => _IconMorphTabsState();
}

class _IconMorphTabsState extends State<IconMorphTabs> {
  late final _TabSim _sim = _TabSim('iconMorph', 3, widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(340, 72), widget.width, 'Icon Morph');
  }
}

class TactileStepper extends StatefulWidget {
  const TactileStepper({super.key, this.initial = 1, this.onChanged, this.width = 200});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<TactileStepper> createState() => _TactileStepperState();
}

class _TactileStepperState extends State<TactileStepper> {
  late final _StepperSim _sim = _StepperSim(widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(200, 170), widget.width, 'Tactile Stepper');
  }
}

class ScrollPicker extends StatefulWidget {
  const ScrollPicker({super.key, this.initial = 5, this.onChanged, this.width = 200});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<ScrollPicker> createState() => _ScrollPickerState();
}

class _ScrollPickerState extends State<ScrollPicker> {
  late final _WheelSim _sim = _WheelSim(widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(200, 170), widget.width, 'Scroll Picker');
  }
}

class QuickPresets extends StatefulWidget {
  const QuickPresets({super.key, this.initial = 1, this.onChanged, this.width = 200});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<QuickPresets> createState() => _QuickPresetsState();
}

class _QuickPresetsState extends State<QuickPresets> {
  late final _PresetSim _sim = _PresetSim(widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(200, 170), widget.width, 'Quick Presets');
  }
}

class DirectEntry extends StatefulWidget {
  const DirectEntry({super.key, this.initial = 12, this.onChanged, this.width = 200});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<DirectEntry> createState() => _DirectEntryState();
}

class _DirectEntryState extends State<DirectEntry> {
  late final _EntrySim _sim = _EntrySim(widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(200, 170), widget.width, 'Direct Entry');
  }
}

class StockSelector extends StatefulWidget {
  const StockSelector({super.key, this.initial = 3, this.onChanged, this.width = 200});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<StockSelector> createState() => _StockSelectorState();
}

class _StockSelectorState extends State<StockSelector> {
  late final _StockSim _sim = _StockSim(widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(200, 170), widget.width, 'Stock Selector');
  }
}

class CaseUnit extends StatefulWidget {
  const CaseUnit({super.key, this.initial = 24, this.onChanged, this.width = 200});
  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<CaseUnit> createState() => _CaseUnitState();
}

class _CaseUnitState extends State<CaseUnit> {
  late final _UnitSim _sim = _UnitSim(widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return _Frame(_sim, const Size(200, 170), widget.width, 'Case and Unit');
  }
}
