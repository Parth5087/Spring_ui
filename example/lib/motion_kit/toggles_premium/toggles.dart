// AA FILE tools/gen.py BANAVE CHE.
part of 'premium_toggle.dart';

/// Symbiote
class SymbioteToggle extends StatelessWidget {
  const SymbioteToggle({super.key, this.value, this.onChanged, this.width = 300});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: 'symbiote',
      seconds: 1.5,
      name: 'Symbiote',
      value: value,
      onChanged: onChanged,
      width: width);
}

/// Snow Globe
class SnowGlobeToggle extends StatelessWidget {
  const SnowGlobeToggle({super.key, this.value, this.onChanged, this.width = 300});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: 'snowglobe',
      seconds: 1.6,
      name: 'Snow Globe',
      value: value,
      onChanged: onChanged,
      width: width);
}

/// Mercury
class MercuryToggle extends StatelessWidget {
  const MercuryToggle({super.key, this.value, this.onChanged, this.width = 300});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: 'mercury',
      seconds: 1.3,
      name: 'Mercury',
      value: value,
      onChanged: onChanged,
      width: width);
}

/// Dot Matrix
class DotMatrixToggle extends StatelessWidget {
  const DotMatrixToggle({super.key, this.value, this.onChanged, this.width = 300});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: 'dotmatrix',
      seconds: 1.4,
      name: 'Dot Matrix',
      value: value,
      onChanged: onChanged,
      width: width);
}

/// Boulder Run
class BoulderRunToggle extends StatelessWidget {
  const BoulderRunToggle({super.key, this.value, this.onChanged, this.width = 300});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: 'boulder',
      seconds: 2.4,
      name: 'Boulder Run',
      value: value,
      onChanged: onChanged,
      width: width);
}

/// Tide
class TideToggle extends StatelessWidget {
  const TideToggle({super.key, this.value, this.onChanged, this.width = 300});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: 'tide',
      seconds: 1.6,
      name: 'Tide',
      value: value,
      onChanged: onChanged,
      width: width);
}

/// Neon Sign
class NeonSignToggle extends StatelessWidget {
  const NeonSignToggle({super.key, this.value, this.onChanged, this.width = 300});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: 'neon',
      seconds: 1.1,
      name: 'Neon Sign',
      value: value,
      onChanged: onChanged,
      width: width);
}

/// Arc Reactor
class ArcReactorToggle extends StatelessWidget {
  const ArcReactorToggle({super.key, this.value, this.onChanged, this.width = 300});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: 'arc',
      seconds: 2.6,
      name: 'Arc Reactor',
      value: value,
      onChanged: onChanged,
      width: width);
}

/// Origami
class OrigamiToggle extends StatelessWidget {
  const OrigamiToggle({super.key, this.value, this.onChanged, this.width = 300});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: 'origami',
      seconds: 1.8,
      name: 'Origami',
      value: value,
      onChanged: onChanged,
      width: width);
}

/// Eclipse
class EclipseToggle extends StatelessWidget {
  const EclipseToggle({super.key, this.value, this.onChanged, this.width = 300});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: 'eclipse',
      seconds: 2.2,
      name: 'Eclipse',
      value: value,
      onChanged: onChanged,
      width: width);
}

/// Sleepy Blob
class SleepyBlobToggle extends StatelessWidget {
  const SleepyBlobToggle({super.key, this.value, this.onChanged, this.width = 300});
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => _PremiumToggle(
      art: 'blob',
      seconds: 2.2,
      name: 'Sleepy Blob',
      value: value,
      onChanged: onChanged,
      width: width);
}
