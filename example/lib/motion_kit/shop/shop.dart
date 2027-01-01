// 11 e-commerce animations. Tap karo to chale, fari tap karo to reset.
// Vapar: AddToCart(title: 'Studio Buds', price: 'Rs 1,299', onDone: () {})
//        OrderMap(progress: ride.progress)   // live tracking mate 0..1
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/micro.dart';
import '../core/pen.dart';

part 'art.dart';
part 'widgets.dart';

class _ShopSim extends MicroSim {
  _ShopSim(this.art, this.duration, this.on);

  final String art;
  final double duration;
  bool on, reported = false;
  double elapsed = 0;
  double? progress; // OrderMap mate bahar thi
  VoidCallback? onDone;
  ValueChanged<bool>? onChanged;
  final a = _ShopArt();

  @override
  void up(Offset p) {
    if (art == 'wishlist') {
      _set(!on);
      onChanged?.call(on);
    } else if (!on) {
      _set(true);
    } else if (elapsed > duration) {
      final replay = art == 'ordermap' || art == 'truck' || art == 'parcel';
      _set(replay);
    }
  }

  void _set(bool value) {
    on = value;
    elapsed = 0;
    reported = false;
    HapticFeedback.mediumImpact();
    wake?.call();
  }

  @override
  void step(double dt) {
    if (!on) return;
    elapsed += dt;
    if (!reported && elapsed >= duration) {
      reported = true;
      HapticFeedback.lightImpact();
      onDone?.call();
    }
  }

  @override
  bool get busy => true;

  @override
  void paint(Canvas c, Size size) {
    final live = progress;
    final auto = ((elapsed - .6) / 3.4).clamp(0.0, 1.0);
    a
      ..canvas = c
      ..s = elapsed
      ..t = time
      ..on = on
      ..p = live?.clamp(0.0, 1.0) ?? auto * auto * (3 - 2 * auto)
      ..dark = style.dark
      ..draw(art);
  }
}
