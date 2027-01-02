// AA FILE tools/gen.py BANAVE CHE.
part of 'health.dart';

class HeartMonitor extends StatefulWidget {
  const HeartMonitor({
    super.key,
    this.bpm = 72,
    this.message = 'Checking your vitals...',
    this.width = 240,
  });

  final int bpm;
  final String message;
  final double width;

  @override
  State<HeartMonitor> createState() => _HeartMonitorState();
}

class _HeartMonitorState extends State<HeartMonitor> {
  final _sim = _HealthSim('heart');

  @override
  Widget build(BuildContext context) {
    _sim.a.val = widget.bpm;
    _sim.a.t3 = widget.message;
    return SizedBox(
      width: widget.width,
      height: widget.width * 232 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(240, 232), label: 'HeartMonitor'),
      ),
    );
  }
}

class PillPop extends StatefulWidget {
  const PillPop({
    super.key,
    this.message = 'Preparing your medicines...',
    this.width = 240,
  });

  final String message;
  final double width;

  @override
  State<PillPop> createState() => _PillPopState();
}

class _PillPopState extends State<PillPop> {
  final _sim = _HealthSim('pills');

  @override
  Widget build(BuildContext context) {
    _sim.a.t3 = widget.message;
    return SizedBox(
      width: widget.width,
      height: widget.width * 232 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(240, 232), label: 'PillPop'),
      ),
    );
  }
}

class DnaSpin extends StatefulWidget {
  const DnaSpin({
    super.key,
    this.message = 'Analysing your sample...',
    this.width = 240,
  });

  final String message;
  final double width;

  @override
  State<DnaSpin> createState() => _DnaSpinState();
}

class _DnaSpinState extends State<DnaSpin> {
  final _sim = _HealthSim('dna');

  @override
  Widget build(BuildContext context) {
    _sim.a.t3 = widget.message;
    return SizedBox(
      width: widget.width,
      height: widget.width * 232 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(240, 232), label: 'DnaSpin'),
      ),
    );
  }
}

class SyringeFill extends StatefulWidget {
  const SyringeFill({
    super.key,
    this.message = 'Getting your dose ready...',
    this.progress,
    this.width = 240,
  });

  final String message;
  final double? progress;
  final double width;

  @override
  State<SyringeFill> createState() => _SyringeFillState();
}

class _SyringeFillState extends State<SyringeFill> {
  final _sim = _HealthSim('syringe');

  @override
  Widget build(BuildContext context) {
    _sim.a.t3 = widget.message;
    _sim.progress = widget.progress;
    return SizedBox(
      width: widget.width,
      height: widget.width * 232 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(240, 232), label: 'SyringeFill'),
      ),
    );
  }
}

class Thermometer extends StatefulWidget {
  const Thermometer({
    super.key,
    this.reading = '98.6°',
    this.message = 'Taking your temperature...',
    this.progress,
    this.width = 240,
  });

  final String reading;
  final String message;
  final double? progress;
  final double width;

  @override
  State<Thermometer> createState() => _ThermometerState();
}

class _ThermometerState extends State<Thermometer> {
  final _sim = _HealthSim('thermo');

  @override
  Widget build(BuildContext context) {
    _sim.a.t1 = widget.reading;
    _sim.a.t3 = widget.message;
    _sim.progress = widget.progress;
    return SizedBox(
      width: widget.width,
      height: widget.width * 232 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(240, 232), label: 'Thermometer'),
      ),
    );
  }
}

class DoctorCall extends StatefulWidget {
  const DoctorCall({
    super.key,
    this.name = 'Dr. Mehta',
    this.speciality = 'General physician',
    this.message = 'Connecting you...',
    this.width = 240,
  });

  final String name;
  final String speciality;
  final String message;
  final double width;

  @override
  State<DoctorCall> createState() => _DoctorCallState();
}

class _DoctorCallState extends State<DoctorCall> {
  final _sim = _HealthSim('doctor');

  @override
  Widget build(BuildContext context) {
    _sim.a.t1 = widget.name;
    _sim.a.t2 = widget.speciality;
    _sim.a.t3 = widget.message;
    return SizedBox(
      width: widget.width,
      height: widget.width * 232 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(240, 232), label: 'DoctorCall'),
      ),
    );
  }
}

class Centrifuge extends StatefulWidget {
  const Centrifuge({
    super.key,
    this.message = 'Running your tests...',
    this.width = 240,
  });

  final String message;
  final double width;

  @override
  State<Centrifuge> createState() => _CentrifugeState();
}

class _CentrifugeState extends State<Centrifuge> {
  final _sim = _HealthSim('centrifuge');

  @override
  Widget build(BuildContext context) {
    _sim.a.t3 = widget.message;
    return SizedBox(
      width: widget.width,
      height: widget.width * 232 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(240, 232), label: 'Centrifuge'),
      ),
    );
  }
}

class CrossBuild extends StatefulWidget {
  const CrossBuild({
    super.key,
    this.message = 'Loading your records...',
    this.width = 240,
  });

  final String message;
  final double width;

  @override
  State<CrossBuild> createState() => _CrossBuildState();
}

class _CrossBuildState extends State<CrossBuild> {
  final _sim = _HealthSim('cross');

  @override
  Widget build(BuildContext context) {
    _sim.a.t3 = widget.message;
    return SizedBox(
      width: widget.width,
      height: widget.width * 232 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(240, 232), label: 'CrossBuild'),
      ),
    );
  }
}

class BreatheBloom extends StatefulWidget {
  const BreatheBloom({
    super.key,
    this.message = '',
    this.progress,
    this.width = 240,
  });

  final String message;
  final double? progress;
  final double width;

  @override
  State<BreatheBloom> createState() => _BreatheBloomState();
}

class _BreatheBloomState extends State<BreatheBloom> {
  final _sim = _HealthSim('breathe');

  @override
  Widget build(BuildContext context) {
    _sim.a.t3 = widget.message;
    _sim.progress = widget.progress;
    return SizedBox(
      width: widget.width,
      height: widget.width * 232 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(240, 232), label: 'BreatheBloom'),
      ),
    );
  }
}

class WatchRing extends StatefulWidget {
  const WatchRing({
    super.key,
    this.message = 'Counting your steps...',
    this.progress,
    this.width = 240,
  });

  final String message;
  final double? progress;
  final double width;

  @override
  State<WatchRing> createState() => _WatchRingState();
}

class _WatchRingState extends State<WatchRing> {
  final _sim = _HealthSim('watch');

  @override
  Widget build(BuildContext context) {
    _sim.a.t3 = widget.message;
    _sim.progress = widget.progress;
    return SizedBox(
      width: widget.width,
      height: widget.width * 232 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim, size: const Size(240, 232), label: 'WatchRing'),
      ),
    );
  }
}
