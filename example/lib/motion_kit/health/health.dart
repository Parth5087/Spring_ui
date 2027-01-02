// 10 healthcare loaders. Badha potani mele loop thay che.
// Vapar: HeartMonitor(bpm: 78)   WatchRing(progress: steps / goal)
//        DoctorCall(name: 'Dr. Shah')   PillPop(message: '')
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/micro.dart';
import '../core/pen.dart';

part 'art.dart';
part 'widgets.dart';

class _HealthSim extends MicroSim {
  _HealthSim(this.art);
  final String art;
  double? progress; // null hoy to loop chale
  final a = _HealthArt();

  @override
  void step(double dt) {}

  @override
  bool get busy => true;

  @override
  void paint(Canvas c, Size size) {
    a
      ..canvas = c
      ..t = time
      ..p = progress?.clamp(0.0, 1.0) ?? -1.0
      ..dark = style.dark
      ..draw(art);
  }
}
