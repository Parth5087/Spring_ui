import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Asset key for a shader bundled with the `spring_ui` package.
String springLiveShaderAsset(String fileName) =>
    'packages/spring_ui/shaders/$fileName';

/// Subscribes to the optional native `app/tilt` accelerometer channel.
///
/// The channel is supplied by the host app (see `example/native/` in the
/// repository). When it is absent, [onTilt] is simply never called and the
/// scene keeps running without phone tilt.
StreamSubscription<dynamic>? springLiveTiltSubscription({
  required bool enabled,
  required void Function(double x, double y) onTilt,
}) {
  if (!enabled) return null;
  return const EventChannel('app/tilt').receiveBroadcastStream().listen(
    (dynamic value) {
      if (value is List && value.length >= 2) {
        final x = value[0];
        final y = value[1];
        if (x is num && y is num) {
          onTilt(x.toDouble(), y.toDouble());
        }
      }
    },
    // A missing native handler must never break the scene.
    onError: (Object _) {},
  );
}

/// Rounded, clipped frame shared by the live shader scenes.
class SpringLiveSceneShell extends StatelessWidget {
  /// Creates a live-scene frame.
  const SpringLiveSceneShell({
    super.key,
    required this.height,
    required this.borderRadius,
    required this.semanticLabel,
    required this.child,
  });

  /// Height of the scene in logical pixels.
  final double height;

  /// Corner radius used to clip the scene.
  final double borderRadius;

  /// Accessibility label describing the scene and its interaction.
  final String semanticLabel;

  /// The scene content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: ColoredBox(
            color: Colors.black,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Calm fallback shown while a live-scene shader is loading or if the
/// platform cannot compile it.
class SpringLiveSceneFallback extends StatelessWidget {
  /// Creates a loading or unavailable fallback.
  const SpringLiveSceneFallback({
    super.key,
    required this.title,
    required this.icon,
    required this.colors,
    this.unavailable = false,
  });

  /// Scene title shown in the fallback.
  final String title;

  /// Icon shown above the title.
  final IconData icon;

  /// Gradient colours for the fallback background.
  final List<Color> colors;

  /// Whether shader loading failed instead of still being in progress.
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white70, size: 42),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              unavailable ? 'Live scene unavailable' : 'Loading live scene',
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
