import 'dart:ui' show FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

/// Rendering and animation quality tier for Spring UI widgets.
///
/// [premium] is the full designed motion and glass recipe,
/// [balanced] keeps the same look with cheaper blur and shader
/// work, and [lite] favours smooth scrolling on low-end devices
/// by dropping to the cheapest glass tier and, for shader glass,
/// the non-shader fallback surface.
enum SpringMotionQuality {
  /// Full motion and full glass quality.
  premium,

  /// Same look, cheaper rendering work.
  balanced,

  /// Cheapest rendering path for low-end devices.
  lite,
}

/// How Spring UI widgets treat reduced-motion preferences.
enum SpringReducedMotionBehavior {
  /// Follow the platform accessibility setting
  /// ([MediaQueryData.disableAnimations]).
  respectSystem,

  /// Always reduce motion, whatever the platform says.
  alwaysReduce,

  /// Always play full motion, even if the platform asks to
  /// reduce it. Use sparingly; the platform setting usually
  /// reflects a real user need.
  fullMotion,
}

/// Named spring feels for [SpringMotionTheme.preset].
enum SpringSpringPreset {
  /// Slow, gentle settle with almost no overshoot.
  soft,

  /// The default Spring UI feel.
  standard,

  /// Fast, crisp settle for controls that must feel immediate.
  snappy,

  /// Loose spring with a visible overshoot and bounce.
  playful,
}

/// Immutable motion settings shared by Spring UI widgets.
///
/// Wrap a subtree in [SpringMotionScope] to apply a theme, or
/// read the ambient one with `context.springMotion`. Without a
/// scope every widget uses the default theme, which matches the
/// package's original designed motion, so adding a scope is
/// fully opt-in.
@immutable
class SpringMotionTheme {
  /// Creates a motion theme.
  const SpringMotionTheme({
    this.quality = SpringMotionQuality.premium,
    this.durationScale = 1.0,
    this.stiffness = 180,
    this.damping = 18,
    this.curve = Curves.easeOutCubic,
    this.reducedMotion = SpringReducedMotionBehavior.respectSystem,
  });

  /// Quality tier widgets render at unless they override it.
  final SpringMotionQuality quality;

  /// Multiplier applied to every widget duration through
  /// [durationFor]. 1 is the designed timing, 0.5 is twice as
  /// fast, 2 is twice as slow.
  final double durationScale;

  /// Base spring stiffness used by [springDescription].
  final double stiffness;

  /// Base spring damping used by [springDescription].
  final double damping;

  /// Default easing curve for tween-based widget motion.
  final Curve curve;

  /// How reduced-motion preferences are honoured.
  final SpringReducedMotionBehavior reducedMotion;

  /// Slow, gentle spring: stiffness 120, damping 20.
  static const SpringMotionTheme soft = SpringMotionTheme(
    stiffness: 120,
    damping: 20,
  );

  /// The default Spring UI spring: stiffness 180, damping 18.
  static const SpringMotionTheme standard = SpringMotionTheme();

  /// Fast, crisp spring: stiffness 320, damping 26.
  static const SpringMotionTheme snappy = SpringMotionTheme(
    stiffness: 320,
    damping: 26,
  );

  /// Loose, bouncy spring: stiffness 140, damping 11.
  static const SpringMotionTheme playful = SpringMotionTheme(
    stiffness: 140,
    damping: 11,
  );

  /// The theme for a named [SpringSpringPreset].
  static SpringMotionTheme preset(SpringSpringPreset preset) {
    return switch (preset) {
      SpringSpringPreset.soft => soft,
      SpringSpringPreset.standard => standard,
      SpringSpringPreset.snappy => snappy,
      SpringSpringPreset.playful => playful,
    };
  }

  /// Returns a copy with the given fields replaced.
  SpringMotionTheme copyWith({
    SpringMotionQuality? quality,
    double? durationScale,
    double? stiffness,
    double? damping,
    Curve? curve,
    SpringReducedMotionBehavior? reducedMotion,
  }) {
    return SpringMotionTheme(
      quality: quality ?? this.quality,
      durationScale: durationScale ?? this.durationScale,
      stiffness: stiffness ?? this.stiffness,
      damping: damping ?? this.damping,
      curve: curve ?? this.curve,
      reducedMotion: reducedMotion ?? this.reducedMotion,
    );
  }

  /// Scales a designed [base] duration by [durationScale].
  ///
  /// Returns [Duration.zero] when [reducedMotion] is
  /// [SpringReducedMotionBehavior.alwaysReduce], so tween-based
  /// widgets settle instantly. The system setting cannot be read
  /// without a context; widgets that need it combine this with
  /// [shouldReduceMotion].
  Duration durationFor(Duration base) {
    if (reducedMotion == SpringReducedMotionBehavior.alwaysReduce) {
      return Duration.zero;
    }
    final scale = durationScale < 0 ? 0.0 : durationScale;
    return Duration(
      microseconds: (base.inMicroseconds * scale).round(),
    );
  }

  /// A spring description from [stiffness] and [damping],
  /// optionally scaled for stiffer or softer widget-local feels
  /// while still following the theme. Mass is always 1.
  SpringDescription springDescription({
    double stiffnessScale = 1,
    double dampingScale = 1,
  }) {
    final scaledStiffness = stiffness * stiffnessScale;
    final scaledDamping = damping * dampingScale;
    return SpringDescription(
      mass: 1,
      stiffness: scaledStiffness > 0 ? scaledStiffness : 1,
      damping: scaledDamping > 0 ? scaledDamping : 0.1,
    );
  }

  /// Whether motion should be reduced for [context] under this
  /// theme's [reducedMotion] behaviour.
  bool shouldReduceMotion(BuildContext context) {
    return switch (reducedMotion) {
      SpringReducedMotionBehavior.alwaysReduce => true,
      SpringReducedMotionBehavior.fullMotion => false,
      SpringReducedMotionBehavior.respectSystem =>
        MediaQuery.disableAnimationsOf(context),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SpringMotionTheme &&
            other.quality == quality &&
            other.durationScale == durationScale &&
            other.stiffness == stiffness &&
            other.damping == damping &&
            other.curve == curve &&
            other.reducedMotion == reducedMotion;
  }

  @override
  int get hashCode => Object.hash(
        quality,
        durationScale,
        stiffness,
        damping,
        curve,
        reducedMotion,
      );
}

/// Applies a [SpringMotionTheme] to every Spring UI widget below
/// it in the tree.
///
/// Place it near the app root to set quality, timing and spring
/// feel once, or around one screen to override locally. Widgets
/// outside any scope use the default theme.
class SpringMotionScope extends InheritedWidget {
  /// Creates a motion scope.
  const SpringMotionScope({
    super.key,
    this.theme = const SpringMotionTheme(),
    required super.child,
  });

  /// The theme applied to the subtree.
  final SpringMotionTheme theme;

  /// The ambient theme, or the default theme outside any scope.
  static SpringMotionTheme of(BuildContext context) {
    return maybeOf(context) ?? const SpringMotionTheme();
  }

  /// The ambient theme, or null outside any [SpringMotionScope].
  static SpringMotionTheme? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<SpringMotionScope>()
        ?.theme;
  }

  @override
  bool updateShouldNotify(SpringMotionScope oldWidget) {
    return oldWidget.theme != theme;
  }
}

/// Motion theme accessors on [BuildContext].
extension SpringMotionContext on BuildContext {
  /// The ambient [SpringMotionTheme], or the default theme.
  SpringMotionTheme get springMotion => SpringMotionScope.of(this);

  /// The ambient [SpringMotionQuality].
  SpringMotionQuality get springQuality => springMotion.quality;
}

/// Pauses tickers in its subtree while the child is far outside
/// the viewport, and resumes them as it approaches.
///
/// Wrap expensive animated widgets inside long scrollable lists
/// so off-screen items stop burning frame time. [margin] is how
/// many logical pixels beyond the viewport edge still count as
/// near, so animations are already running by the time the item
/// scrolls into view. Outside a [Scrollable] the gate measures
/// against the screen and stays safe; it never changes layout.
class SpringVisibilityGate extends StatefulWidget {
  /// Creates a visibility gate.
  const SpringVisibilityGate({
    super.key,
    required this.child,
    this.margin = 240,
    this.enabled = true,
  });

  /// The gated subtree.
  final Widget child;

  /// Distance beyond the viewport edge that still counts as
  /// near enough to keep tickers running.
  final double margin;

  /// When false, tickers always run and no checks are made.
  final bool enabled;

  @override
  State<SpringVisibilityGate> createState() =>
      _SpringVisibilityGateState();
}

class _SpringVisibilityGateState extends State<SpringVisibilityGate> {
  ScrollPosition? _position;
  BuildContext? _scrollableContext;
  Size _screenSize = Size.zero;
  bool _visible = true;
  bool _checkScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Re-check when the screen size changes.
    _screenSize = MediaQuery.sizeOf(context);
    final scrollable = Scrollable.maybeOf(context);
    _scrollableContext = scrollable?.context;
    final position = scrollable?.position;
    if (position != _position) {
      _position?.removeListener(_scheduleCheck);
      _position = position;
      _position?.addListener(_scheduleCheck);
    }
    _scheduleCheck();
  }

  @override
  void didUpdateWidget(SpringVisibilityGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.margin != widget.margin) {
      _scheduleCheck();
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_scheduleCheck);
    super.dispose();
  }

  void _scheduleCheck() {
    if (!widget.enabled || _checkScheduled) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      _check();
    });
  }

  void _check() {
    if (!mounted || !widget.enabled) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    var viewport = Offset.zero & _screenSize;
    final scrollableBox =
        _scrollableContext?.findRenderObject() as RenderBox?;
    if (scrollableBox != null && scrollableBox.hasSize) {
      final scrollableRect =
          scrollableBox.localToGlobal(Offset.zero) &
              scrollableBox.size;
      viewport = viewport.intersect(scrollableRect);
    }
    final near = viewport.inflate(widget.margin);
    final visible = rect.overlaps(near);
    if (visible != _visible) {
      setState(() => _visible = visible);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TickerMode(
      enabled: !widget.enabled || _visible,
      child: widget.child,
    );
  }
}

/// A compact frame-rate readout overlaid on [child], for
/// checking animation smoothness during development.
///
/// Shows frames per second, average frame time in milliseconds
/// and a running count of jank frames (over 16.7 ms) in a small
/// pill at [alignment]. It only listens to frame timings while
/// [enabled], never intercepts touches, and adds no layout size
/// of its own. Leave it disabled in production builds.
class SpringFrameOverlay extends StatefulWidget {
  /// Creates a frame overlay.
  const SpringFrameOverlay({
    super.key,
    required this.child,
    this.enabled = false,
    this.alignment = Alignment.topRight,
  });

  /// The content under the overlay.
  final Widget child;

  /// Whether the readout is shown and timings are collected.
  final bool enabled;

  /// Where the readout pill sits over [child].
  final Alignment alignment;

  @override
  State<SpringFrameOverlay> createState() => _SpringFrameOverlayState();
}

class _SpringFrameOverlayState extends State<SpringFrameOverlay> {
  bool _listening = false;
  double _fps = 0;
  double _frameMs = 0;
  int _jank = 0;
  DateTime? _lastUpdate;

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _startListening();
  }

  @override
  void didUpdateWidget(SpringFrameOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !_listening) {
      _startListening();
    } else if (!widget.enabled && _listening) {
      _stopListening();
    }
  }

  @override
  void dispose() {
    if (_listening) _stopListening();
    super.dispose();
  }

  void _startListening() {
    _listening = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void _stopListening() {
    _listening = false;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
  }

  void _onTimings(List<FrameTiming> timings) {
    if (!mounted || timings.isEmpty) return;
    var totalMicros = 0;
    for (final timing in timings) {
      totalMicros += timing.totalSpan.inMicroseconds;
      if (timing.totalSpan.inMicroseconds > 16700) _jank++;
    }
    final now = DateTime.now();
    final last = _lastUpdate;
    if (last != null &&
        now.difference(last) < const Duration(milliseconds: 300)) {
      return;
    }
    _lastUpdate = now;
    final averageMs = totalMicros / timings.length / 1000;
    setState(() {
      _frameMs = averageMs;
      _fps = averageMs > 0 ? (1000 / averageMs).clamp(0, 240) : 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.enabled)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Align(
                  alignment: widget.alignment,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            '${_fps.toStringAsFixed(0)} FPS · '
                            '${_frameMs.toStringAsFixed(1)} ms · '
                            'jank $_jank',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
