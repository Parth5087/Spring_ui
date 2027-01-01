// Touch ane animation ni state (preview/classic.html ma aa j logic che).
part of 'classic.dart';

double _out(double v) {
  final u = 1 - v.clamp(0.0, 1.0);
  return 1 - u * u * u;
}

abstract class _Sim extends MicroSim {
  _Sim(this.art);
  final String art;
  final a = _Art();
  ValueChanged<int>? onValue;

  void sync() {}

  @override
  bool get busy => true;

  @override
  void paint(Canvas c, Size size) {
    sync();
    a
      ..canvas = c
      ..t = time
      ..dark = style.dark
      ..draw(art);
  }
}

class _ToggleSim extends _Sim {
  _ToggleSim(super.art, this.seconds, this.on) : progress = on ? 1.0 : 0.0;
  final double seconds;
  bool on;
  double progress;
  VoidCallback? tap;

  @override
  void up(Offset p) => tap?.call();

  @override
  void step(double dt) {
    final d = dt / seconds;
    progress = (progress + (on ? d : -d)).clamp(0.0, 1.0);
  }

  @override
  void sync() => a
    ..p = progress
    ..on = on;
}

/// sarakta indicator vali badhi cheez (tabs, presets, unit switch)
abstract class _SlideSim extends _Sim {
  _SlideSim(super.art, this.count, this.index)
      : l = index.toDouble(),
        r = index + 1.0,
        fromL = index.toDouble(),
        fromR = index + 1.0,
        weight = List.generate(8, (i) => i == index ? 1.0 : 0.0);

  final int count;
  int index;
  double l, r, fromL, fromR, slide = 1;
  final List<double> weight;

  void select(int i) {
    final n = i.clamp(0, count - 1);
    if (n == index) return;
    index = n;
    fromL = l;
    fromR = r;
    slide = 0;
    HapticFeedback.selectionClick();
    wake?.call();
    report();
  }

  void report() => onValue?.call(index);

  @override
  void step(double dt) {
    slide = math.min(1, slide + dt / 0.5);
    final right = index > fromL;
    final fast = _out(slide / 0.65), slow = _out((slide - 0.25) / 0.75);
    l = fromL + (index - fromL) * (right ? slow : fast);
    r = fromR + (index + 1 - fromR) * (right ? fast : slow);
    for (var i = 0; i < count; i++) {
      weight[i] = (weight[i] + (i == index ? dt : -dt) / 0.34).clamp(0.0, 1.0);
    }
  }

  List<double> get eased =>
      [for (final v in weight) v * v * (3 - 2 * v)];

  @override
  void sync() => a
    ..xl = l
    ..xr = r
    ..idx = index
    ..w = eased;
}

class _TabSim extends _SlideSim {
  _TabSim(super.art, super.count, super.index);

  @override
  void up(Offset p) {
    final x = p.dx;
    switch (art) {
      case 'underline':
      case 'elasticTabs':
        select(((x - 20) / 100).floor());
      case 'pill':
        select(((x - 14) / 104).floor());
      case 'segmented':
        select(((x - 40) / 86.67).floor());
      case 'iconMorph':
        select(((x - 53) / 78).floor());
      default:
        final w = eased;
        var total = 0.0;
        for (var i = 0; i < 4; i++) {
          total += 46 + 68 * w[i];
        }
        var left = 170 - total / 2;
        for (var i = 0; i < 4; i++) {
          final wd = 46 + 68 * w[i];
          if (x >= left && x < left + wd) select(i);
          left += wd;
        }
    }
  }
}

/// number roll ane button press
mixin _Number on _Sim {
  int value = 0, previous = 0, direction = 1, pressed = 0;
  double roll = 1, press = 1;

  void change(int next) {
    if (next == value) return;
    previous = value;
    direction = next > value ? 1 : -1;
    value = next;
    roll = 0;
    HapticFeedback.selectionClick();
    wake?.call();
    onValue?.call(value);
  }

  void flash(int id) {
    pressed = id;
    press = 0;
    wake?.call();
  }

  void tickNumber(double dt) {
    roll = math.min(1, roll + dt / 0.32);
    press = math.min(1, press + dt / 0.32);
  }

  void syncNumber() => a
    ..val = value
    ..old = previous
    ..dir = direction
    ..np = roll
    ..hit = press < 1 ? pressed : 0
    ..pp = press;
}

class _StepperSim extends _Sim with _Number {
  _StepperSim(int start) : super('stepper') {
    value = previous = start;
  }

  @override
  void up(Offset p) {
    if (p.dx < 72) {
      flash(1);
      change(math.max(1, value - 1));
    } else if (p.dx > 128) {
      flash(2);
      change(math.min(99, value + 1));
    }
  }

  @override
  void step(double dt) => tickNumber(dt);

  @override
  void sync() => syncNumber();
}

class _WheelSim extends _Sim {
  _WheelSim(int start)
      : position = start.toDouble(),
        target = start,
        super('wheel');

  double position, velocity = 0, lastY = 0, moved = 0;
  int target, last = 0;
  bool holding = false;

  @override
  void down(Offset p) {
    holding = true;
    lastY = p.dy;
    moved = 0;
    velocity = 0;
    wake?.call();
  }

  @override
  void move(Offset p) {
    final d = (lastY - p.dy) / 30;
    lastY = p.dy;
    moved += d.abs();
    velocity = d * 60;
    position = (position + d).clamp(0.6, 20.4);
  }

  @override
  void up(Offset p) {
    holding = false;
    if (moved < 0.15) {
      target = (position + (p.dy - 85) / 30).round().clamp(1, 20);
      velocity = 0;
    } else {
      target = (position + velocity * 0.12).round().clamp(1, 20);
    }
  }

  @override
  void cancel() {
    holding = false;
    target = position.round().clamp(1, 20);
  }

  @override
  void step(double dt) {
    if (!holding) {
      velocity += ((target - position) * 160 - velocity * 20) * dt;
      position += velocity * dt;
    }
    final now = position.round();
    if (now != last && now >= 1 && now <= 20) {
      if (last != 0) {
        HapticFeedback.selectionClick();
        onValue?.call(now);
      }
      last = now;
    }
  }

  @override
  void sync() => a.pos = position;
}

class _PresetSim extends _SlideSim {
  _PresetSim(int i) : super('presets', 4, i);
  static const sizes = [1, 3, 6, 12];

  @override
  void report() => onValue?.call(sizes[index]);

  @override
  void up(Offset p) => select(((p.dx - 16) / 42).floor());

  @override
  void sync() {
    super.sync();
    a.val = sizes[index];
  }
}

class _EntrySim extends _Sim with _Number {
  _EntrySim(int start)
      : text = '$start',
        super('entry') {
    value = start;
  }

  String text;
  bool opened = false, fresh = true;
  double amount = 0;

  @override
  void up(Offset p) {
    if (!opened) {
      opened = true;
      fresh = true;
      HapticFeedback.selectionClick();
      wake?.call();
      return;
    }
    if (p.dy < 62) {
      _close();
      return;
    }
    final col = ((p.dx - 30) / 48).floor().clamp(0, 2);
    final row = ((p.dy - 66) / 26).floor().clamp(0, 3);
    final i = row * 3 + col;
    flash(i + 10);
    HapticFeedback.selectionClick();
    if (i == 11) {
      _close();
    } else if (i == 9) {
      text = text.isEmpty ? '' : text.substring(0, text.length - 1);
      fresh = false;
    } else {
      final digit = i == 10 ? '0' : '${i + 1}';
      text = fresh ? digit : (text.length < 3 ? text + digit : text);
      fresh = false;
    }
  }

  void _close() {
    opened = false;
    final n = int.tryParse(text) ?? 0;
    text = '${n < 1 ? 1 : n}';
    change(int.parse(text));
    wake?.call();
  }

  @override
  void step(double dt) {
    amount = (amount + (opened ? dt : -dt) / 0.4).clamp(0.0, 1.0);
    tickNumber(dt);
  }

  @override
  void sync() {
    syncNumber();
    a
      ..open = amount
      ..entry = text;
  }
}

class _StockSim extends _Sim with _Number {
  _StockSim(int start)
      : bubble = start.toDouble(),
        fill = List.generate(8, (i) => i < start ? 1.0 : 0.0),
        super('stock') {
    value = previous = start;
  }

  double bubble;
  final List<double> fill;

  void _pick(Offset p) => change(((p.dx - 17) / 21).floor().clamp(0, 7) + 1);

  @override
  void down(Offset p) => _pick(p);
  @override
  void move(Offset p) => _pick(p);

  @override
  void step(double dt) {
    tickNumber(dt);
    bubble += (value - bubble) * math.min(1, dt * 14);
    for (var i = 0; i < 8; i++) {
      final speed = dt / (0.22 + i * 0.012);
      fill[i] = (fill[i] + (i < value ? speed : -speed)).clamp(0.0, 1.0);
    }
  }

  @override
  void sync() {
    syncNumber();
    a
      ..pos = bubble
      ..w = fill;
  }
}

class _UnitSim extends _SlideSim {
  _UnitSim(int pieces) : super('unit', 2, 0) {
    value = previous = pieces;
  }

  // Cases par jaay tyare pan pieces j report thay
  @override
  void report() => onValue?.call(index == 0 ? value : value * 12);

  int value = 0, previous = 0, direction = 1, pressed = 0;
  double roll = 1, press = 1;

  void _number(int next) {
    if (next == value) return;
    previous = value;
    direction = next > value ? 1 : -1;
    value = next;
    roll = 0;
    wake?.call();
  }

  @override
  void up(Offset p) {
    if (p.dy < 76) {
      final next = ((p.dx - 34) / 66).floor().clamp(0, 1);
      if (next == index) return;
      _number(next == 1 ? math.max(1, (value / 12).round()) : value * 12);
      select(next);
      return;
    }
    if (p.dx < 130) return;
    final up = p.dy < 110;
    pressed = up ? 1 : 2;
    press = 0;
    HapticFeedback.selectionClick();
    _number((value + (up ? 1 : -1)).clamp(1, 999));
    onValue?.call(index == 0 ? value : value * 12);
    wake?.call();
  }

  @override
  void step(double dt) {
    super.step(dt);
    roll = math.min(1, roll + dt / 0.32);
    press = math.min(1, press + dt / 0.32);
  }

  @override
  void sync() {
    super.sync();
    a
      ..val = value
      ..old = previous
      ..dir = direction
      ..np = roll
      ..hit = press < 1 ? pressed : 0
      ..pp = press;
  }
}
