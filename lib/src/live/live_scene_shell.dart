import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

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


/// Adaptive render-resolution governor for the live shader scenes.
///
/// The scenes are fragment-shader heavy, so rendering every pixel of a
/// phone display (devicePixelRatio 3 on many iPhones) is far more work
/// than the soft, glowing artwork needs. The governor starts at a
/// modest scale, drops toward [minScale] when frames run long, and
/// climbs back toward [maxScale] only after sustained fast frames, so
/// quality returns when the device can afford it without oscillation.
class SpringLiveRenderGovernor {
  /// Creates a governor starting at [initialScale].
  SpringLiveRenderGovernor({double initialScale = 1.2})
      : _scale = initialScale.clamp(minScale, maxScale).toDouble();

  /// Lowest render scale, relative to logical pixels.
  static const double minScale = 0.65;

  /// Highest render scale, relative to logical pixels. Capped well
  /// below a 3x display ratio: the scenes stay sharp, at roughly a
  /// quarter of the fragment work.
  static const double maxScale = 1.5;

  double _scale;
  double _emaMs = 16.7;
  int _framesSinceAdjust = 0;

  /// Current render scale relative to logical pixels.
  double get scale => _scale;

  /// Feeds one raw frame interval (seconds) into the governor.
  void observeFrame(double rawDtSeconds) {
    if (rawDtSeconds <= 0 || rawDtSeconds > 0.25) return;
    final ms = rawDtSeconds * 1000;
    _emaMs += (ms - _emaMs) * 0.08;
    _framesSinceAdjust++;
    if (_framesSinceAdjust < 24) return;
    if (_emaMs > 19 && _scale > minScale) {
      _scale = math.max(minScale, _scale * 0.85);
      _framesSinceAdjust = 0;
    } else if (_emaMs < 13.5 && _scale < maxScale) {
      _scale = math.min(maxScale, _scale * 1.08);
      _framesSinceAdjust = 0;
    }
  }
}

/// Paints [shader] at the governor's adaptive resolution and upscales
/// the result across [size], instead of running the fragment shader at
/// full device-pixel resolution.
///
/// [values] receives the render width and height in pixels and returns
/// every shader uniform float in declaration order, starting with the
/// size.
void paintSpringLiveShader({
  required Canvas canvas,
  required Size size,
  required ui.FragmentShader shader,
  required SpringLiveRenderGovernor governor,
  required double devicePixelRatio,
  required List<double> Function(double width, double height) values,
}) {
  final scale = math.min(governor.scale, devicePixelRatio);
  final width = math.max(1, (size.width * scale).round());
  final height = math.max(1, (size.height * scale).round());
  final uniforms = values(width.toDouble(), height.toDouble());
  for (var i = 0; i < uniforms.length; i++) {
    shader.setFloat(i, uniforms[i]);
  }
  final recorder = ui.PictureRecorder();
  final rect = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  Canvas(recorder).drawRect(rect, Paint()..shader = shader);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(width, height);
  canvas.drawImageRect(
    image,
    rect,
    Offset.zero & size,
    Paint()..filterQuality = FilterQuality.medium,
  );
  image.dispose();
  picture.dispose();
}

/// Reports whether a live scene should be animating.
///
/// A scene is active only while a meaningful part of it is on screen
/// and the app is in the foreground. When several scenes share a
/// scrolling list, only the most visible one (plus any scene that is
/// mostly visible, such as two scenes side by side) keeps its ticker
/// running; partially visible neighbours pause instead of competing
/// for the GPU during scroll.
class SpringLiveVisibilityGate extends StatefulWidget {
  /// Creates a visibility gate around [child].
  const SpringLiveVisibilityGate({
    super.key,
    required this.onActiveChanged,
    required this.child,
  });

  /// Called after layout whenever the active state changes.
  final ValueChanged<bool> onActiveChanged;

  /// The scene being gated.
  final Widget child;

  @override
  State<SpringLiveVisibilityGate> createState() =>
      _SpringLiveVisibilityGateState();
}

class _SpringLiveVisibilityGateState extends State<SpringLiveVisibilityGate>
    with WidgetsBindingObserver {
  static final Set<_SpringLiveVisibilityGateState> _gates =
      <_SpringLiveVisibilityGateState>{};

  double _visibleFraction = 0;
  bool _active = false;
  bool _foreground = true;
  ScrollPosition? _scrollPosition;

  @override
  void initState() {
    super.initState();
    _gates.add(this);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (!identical(position, _scrollPosition)) {
      _scrollPosition?.removeListener(_measure);
      _scrollPosition = position;
      _scrollPosition?.addListener(_measure);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _reconcileAll();
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_measure);
    WidgetsBinding.instance.removeObserver(this);
    _gates.remove(this);
    _visibleFraction = 0;
    _reconcileAll();
    super.dispose();
  }

  void _measure() {
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.isEmpty) return;
    final origin = box.localToGlobal(Offset.zero);
    final rect = origin & box.size;
    final view = View.of(context);
    final screen = Offset.zero &
        Size(
          view.physicalSize.width / view.devicePixelRatio,
          view.physicalSize.height / view.devicePixelRatio,
        );
    final visible = rect.intersect(screen);
    final fraction = visible.isEmpty
        ? 0.0
        : (visible.width * visible.height) /
            (box.size.width * box.size.height);
    if ((fraction - _visibleFraction).abs() > 0.01) {
      _visibleFraction = fraction;
    }
    _reconcileAll();
  }

  static void _reconcileAll() {
    var best = 0.0;
    for (final gate in _gates) {
      if (gate._foreground && gate._visibleFraction > best) {
        best = gate._visibleFraction;
      }
    }
    for (final gate in List.of(_gates)) {
      final shouldRun = gate._foreground &&
          gate._visibleFraction >= 0.12 &&
          (gate._visibleFraction >= 0.6 ||
              gate._visibleFraction >= best - 0.01);
      if (shouldRun != gate._active) {
        gate._active = shouldRun;
        final callback = gate.widget.onActiveChanged;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (gate.mounted) callback(shouldRun);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
