// Touch ane spring (preview/rating.html ma aa j logic che).
part of 'rating.dart';

class _RateSim extends MicroSim {
  _RateSim(this.art, int start) {
    value = start;
    if (art == 'gauge') {
      position = target = start / 100;
    } else {
      position = target = (start < 0 ? 0 : start).toDouble();
    }
    // pehlethi value hoy to animation vagar dekhay
    elapsed = 9;
  }

  final String art;
  final a = _RateArt();
  int value = 0, mask = 0, lastZone = -1;
  double elapsed = 9, position = 0, target = 0, velocity = 0;
  double lastY = 0, moved = 0;
  bool holding = false;
  ValueChanged<int>? onValue;
  ValueChanged<List<String>>? onTags;
  final chosen = List<double>.filled(8, 0);

  void _report(int v) {
    HapticFeedback.selectionClick();
    wake?.call();
    onValue?.call(v);
  }

  void _stars(int v) {
    value = v;
    elapsed = 0;
    _report(v);
  }

  void _gauge(Offset p) {
    var angle = math.atan2(p.dy - 124, p.dx - 88);
    if (angle > 0) angle = p.dx < 88 ? -math.pi : 0.0;
    target = (angle / math.pi + 1).clamp(0.0, 1.0);
    wake?.call();
  }

  @override
  void down(Offset p) {
    holding = true;
    lastY = p.dy;
    moved = 0;
    velocity = 0;
    if (art == 'gauge') _gauge(p);
  }

  @override
  void move(Offset p) {
    if (art == 'gauge') {
      _gauge(p);
    } else if (art == 'scorewheel') {
      final d = (lastY - p.dy) / 26;
      lastY = p.dy;
      moved += d.abs();
      velocity = d * 60;
      position = (position + d).clamp(0.6, 10.4);
    }
  }

  @override
  void up(Offset p) {
    holding = false;
    switch (art) {
      case 'bounce':
        if (p.dy > 66 && p.dy < 128) {
          _stars(((p.dx - 25) / 38).floor().clamp(0, 4) + 1);
        }
      case 'fly':
        if (p.dy > 86 && p.dx > 68) {
          _stars(((p.dx - 68) / 32).floor().clamp(0, 4) + 1);
        }
      case 'tags':
        if (p.dy < 60) {
          _stars(((p.dx - 60) / 24).floor().clamp(0, 4) + 1);
        } else if (value > 0 && p.dy > 88 && p.dy < 124) {
          for (var i = 0; i < a.tags.length; i++) {
            if (p.dx >= a.hits[i] && p.dx <= a.hits[i + 1]) {
              mask ^= 1 << i;
              HapticFeedback.selectionClick();
              wake?.call();
              onTags?.call([
                for (var j = 0; j < a.tags.length; j++)
                  if (mask & (1 << j) != 0) a.tags[j]
              ]);
              break;
            }
          }
        }
      case 'scorepill':
        final v = ((p.dx - 15) / 19).floor().clamp(0, 10);
        if (value < 0) position = v.toDouble();
        value = v;
        target = v.toDouble();
        velocity = 0;
        elapsed = 0;
        _report(v);
      case 'scorewheel':
        if (moved < 0.15) {
          target = (position + (p.dy - 85) / 28).round().clamp(1, 10).toDouble();
          velocity = 0;
        } else {
          target =
              (position + velocity * 0.12).round().clamp(1, 10).toDouble();
        }
      case 'gauge':
        _report((target * 100).round());
    }
  }

  @override
  void cancel() {
    holding = false;
    if (art == 'scorewheel') {
      target = position.round().clamp(1, 10).toDouble();
    }
  }

  @override
  void step(double dt) {
    elapsed += dt;
    for (var i = 0; i < 8; i++) {
      final on = mask & (1 << i) != 0;
      chosen[i] = (chosen[i] + (on ? dt : -dt) / 0.28).clamp(0.0, 1.0);
    }
    if (art == 'scorepill' || art == 'gauge' || art == 'scorewheel') {
      if (!(holding && art == 'scorewheel')) {
        velocity += ((target - position) * 190 - velocity * 19) * dt;
        position += velocity * dt;
      }
    }
    if (art == 'scorewheel') {
      final now = position.round().clamp(1, 10);
      if (now != value) {
        value = now;
        HapticFeedback.selectionClick();
        onValue?.call(now);
      }
    }
    if (art == 'gauge') {
      final zone = (position * 5).floor().clamp(0, 4);
      if (lastZone >= 0 && zone != lastZone) HapticFeedback.selectionClick();
      lastZone = zone;
    }
  }

  @override
  bool get busy => true;

  @override
  void paint(Canvas c, Size size) {
    a
      ..canvas = c
      ..t = time
      ..s = elapsed
      ..val = value
      ..pos = position
      ..w = chosen
      ..dark = style.dark
      ..draw(art);
  }
}
