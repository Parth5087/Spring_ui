import 'package:flutter/material.dart';

import 'spring_chai_live_widget.dart';
import 'spring_lotus_live_widget.dart';
import 'spring_tide_live_widget.dart';

export 'spring_chai_live_widget.dart';
export 'spring_lotus_live_widget.dart';
export 'spring_tide_live_widget.dart';

/// The live shader scenes available through [SpringLiveWidget].
enum SpringLiveWidgetStyle {
  /// Night-time cutting-chai stall: pour, dip the biscuit, sip.
  chai,

  /// Moonlit sea and lantern boat: touch the water, move the moon.
  tide,

  /// A 3D lotus blooming on dark water.
  lotus,
}

/// A live, shader-rendered scene with custom Dart physics.
///
/// Choose a scene with [style], or use [SpringChaiLiveWidget],
/// [SpringTideLiveWidget] and [SpringLotusLiveWidget] directly. No extra
/// package is required. Chai and Tide can use phone tilt when the host app
/// provides the native `app/tilt` accelerometer channel; without that
/// channel they run normally without tilt.
class SpringLiveWidget extends StatelessWidget {
  /// Creates a live shader scene.
  const SpringLiveWidget({
    super.key,
    required this.style,
    this.height = 560,
    this.borderRadius = 24,
    this.enableTilt = true,
    this.enableHaptics = true,
    this.showCaption = true,
  });

  /// Which live scene to show.
  final SpringLiveWidgetStyle style;

  /// Height of the scene in logical pixels.
  final double height;

  /// Corner radius used to clip the scene.
  final double borderRadius;

  /// Whether Chai and Tide listen to the optional native `app/tilt`
  /// channel. Lotus does not use phone tilt.
  final bool enableTilt;

  /// Whether scene interactions may trigger haptic feedback.
  final bool enableHaptics;

  /// Whether to show the scene title and interaction caption.
  final bool showCaption;

  @override
  Widget build(BuildContext context) {
    return switch (style) {
      SpringLiveWidgetStyle.chai => SpringChaiLiveWidget(
          height: height,
          borderRadius: borderRadius,
          enableTilt: enableTilt,
          enableHaptics: enableHaptics,
          showCaption: showCaption,
        ),
      SpringLiveWidgetStyle.tide => SpringTideLiveWidget(
          height: height,
          borderRadius: borderRadius,
          enableTilt: enableTilt,
          enableHaptics: enableHaptics,
          showCaption: showCaption,
        ),
      SpringLiveWidgetStyle.lotus => SpringLotusLiveWidget(
          height: height,
          borderRadius: borderRadius,
          enableHaptics: enableHaptics,
          showCaption: showCaption,
        ),
    };
  }
}
