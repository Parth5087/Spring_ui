import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

/// How strong Spring UI haptic feedback feels.
enum SpringHapticIntensity {
  /// No haptics at all.
  off,

  /// The lightest tick.
  light,

  /// The default strength.
  medium,

  /// The strongest feedback.
  heavy,
}

/// What happened, so feedback can match the moment instead of
/// every widget inventing its own vibration.
enum SpringHapticEvent {
  /// A value or item was selected, or a drag crossed a step.
  selection,

  /// An action completed successfully.
  success,

  /// Something needs attention or was rejected.
  warning,

  /// A physical-feeling impact, such as a snap or landing.
  impact,
}

/// Immutable haptic settings for Spring UI widgets.
@immutable
class SpringHapticsConfig {
  /// Creates a haptics configuration.
  const SpringHapticsConfig({
    this.enabled = true,
    this.intensity = SpringHapticIntensity.medium,
  });

  /// Master switch. When false, no feedback is played.
  final bool enabled;

  /// Overall strength. [SpringHapticIntensity.off] also
  /// silences feedback, whatever [enabled] says.
  final SpringHapticIntensity intensity;

  /// Whether any feedback can play under this configuration.
  bool get isActive =>
      enabled && intensity != SpringHapticIntensity.off;

  /// Returns a copy with the given fields replaced.
  SpringHapticsConfig copyWith({
    bool? enabled,
    SpringHapticIntensity? intensity,
  }) {
    return SpringHapticsConfig(
      enabled: enabled ?? this.enabled,
      intensity: intensity ?? this.intensity,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SpringHapticsConfig &&
            other.enabled == enabled &&
            other.intensity == intensity;
  }

  @override
  int get hashCode => Object.hash(enabled, intensity);
}

/// Central haptic feedback for Spring UI.
///
/// Widgets call [selection], [success], [warning] or [impact]
/// instead of [HapticFeedback] directly, so one
/// [SpringHapticsConfig] controls the whole package: set it
/// once with [configure], or scope it to a subtree with
/// [SpringHapticsScope]. Rapid repeats are throttled, so a drag
/// crossing many steps ticks at a readable rate instead of
/// vibrating every frame.
class SpringHaptics {
  SpringHaptics._();

  static SpringHapticsConfig _config = const SpringHapticsConfig();
  static DateTime? _lastPlayedAt;
  static String? _lastKey;

  /// The current global configuration.
  static SpringHapticsConfig get config => _config;

  /// Replaces the global configuration.
  static void configure(SpringHapticsConfig config) {
    _config = config;
  }

  /// Restores the default configuration and clears throttling.
  static void reset() {
    _config = const SpringHapticsConfig();
    _lastPlayedAt = null;
    _lastKey = null;
  }

  /// Feedback for a selection change or drag step tick.
  static Future<void> selection() {
    return trigger(SpringHapticEvent.selection);
  }

  /// Feedback for a completed action.
  static Future<void> success() {
    return trigger(SpringHapticEvent.success);
  }

  /// Feedback for a warning or rejected action.
  static Future<void> warning() {
    return trigger(SpringHapticEvent.warning);
  }

  /// Feedback for a snap, landing or other impact.
  static Future<void> impact() {
    return trigger(SpringHapticEvent.impact);
  }

  /// A light tick, capped by the configured intensity.
  static Future<void> light() {
    return _playIntensity(SpringHapticIntensity.light, 'light');
  }

  /// A medium impact, capped by the configured intensity.
  static Future<void> medium() {
    return _playIntensity(SpringHapticIntensity.medium, 'medium');
  }

  /// A heavy impact, capped by the configured intensity.
  static Future<void> heavy() {
    return _playIntensity(SpringHapticIntensity.heavy, 'heavy');
  }

  /// Plays the feedback for [event] at the configured intensity.
  static Future<void> trigger(SpringHapticEvent event) async {
    if (!_config.isActive) return;
    final key = 'event:${event.name}';
    final interval = switch (event) {
      SpringHapticEvent.selection => const Duration(milliseconds: 50),
      SpringHapticEvent.impact => const Duration(milliseconds: 40),
      SpringHapticEvent.success ||
      SpringHapticEvent.warning =>
        const Duration(milliseconds: 150),
    };
    if (!_claimSlot(key, interval)) return;
    final intensity = _config.intensity;
    switch (event) {
      case SpringHapticEvent.selection:
        if (intensity == SpringHapticIntensity.heavy) {
          await HapticFeedback.lightImpact();
        } else {
          await HapticFeedback.selectionClick();
        }
      case SpringHapticEvent.success:
      case SpringHapticEvent.impact:
        await _impactFor(intensity);
      case SpringHapticEvent.warning:
        switch (intensity) {
          case SpringHapticIntensity.light:
            await HapticFeedback.mediumImpact();
          case SpringHapticIntensity.medium:
            await HapticFeedback.heavyImpact();
          case SpringHapticIntensity.heavy:
            await HapticFeedback.vibrate();
          case SpringHapticIntensity.off:
            break;
        }
    }
  }

  static Future<void> _playIntensity(
    SpringHapticIntensity requested,
    String key,
  ) async {
    if (!_config.isActive) return;
    if (!_claimSlot(key, const Duration(milliseconds: 40))) return;
    final capped = requested.index <= _config.intensity.index
        ? requested
        : _config.intensity;
    await _impactFor(capped);
  }

  static Future<void> _impactFor(
    SpringHapticIntensity intensity,
  ) async {
    switch (intensity) {
      case SpringHapticIntensity.light:
        await HapticFeedback.lightImpact();
      case SpringHapticIntensity.medium:
        await HapticFeedback.mediumImpact();
      case SpringHapticIntensity.heavy:
        await HapticFeedback.heavyImpact();
      case SpringHapticIntensity.off:
        break;
    }
  }

  /// Throttling and de-duplication: the same feedback cannot
  /// replay inside [interval], and different feedback cannot
  /// stack within 25 ms, so drag ticks stay readable.
  static bool _claimSlot(String key, Duration interval) {
    final now = DateTime.now();
    final last = _lastPlayedAt;
    if (last != null) {
      final elapsed = now.difference(last);
      if (key == _lastKey && elapsed < interval) return false;
      if (key != _lastKey &&
          elapsed < const Duration(milliseconds: 25)) {
        return false;
      }
    }
    _lastPlayedAt = now;
    _lastKey = key;
    return true;
  }
}

/// Applies a [SpringHapticsConfig] to a subtree.
///
/// Widgets below read the configuration from the scope, and the
/// scope also syncs it into [SpringHaptics] while mounted so
/// context-free calls such as `SpringHaptics.selection()` inside
/// the subtree follow it too. The previous global configuration
/// is restored when the scope leaves the tree. When scopes nest,
/// the innermost mounted scope wins.
class SpringHapticsScope extends StatefulWidget {
  /// Creates a haptics scope.
  const SpringHapticsScope({
    super.key,
    this.config = const SpringHapticsConfig(),
    required this.child,
  });

  /// The configuration applied to the subtree.
  final SpringHapticsConfig config;

  /// The scoped subtree.
  final Widget child;

  /// The ambient configuration, or the global
  /// [SpringHaptics.config] outside any scope.
  static SpringHapticsConfig of(BuildContext context) {
    return maybeOf(context) ?? SpringHaptics.config;
  }

  /// The ambient configuration, or null outside any scope.
  static SpringHapticsConfig? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_SpringHapticsScopeData>()
        ?.config;
  }

  @override
  State<SpringHapticsScope> createState() => _SpringHapticsScopeState();
}

class _SpringHapticsScopeState extends State<SpringHapticsScope> {
  late SpringHapticsConfig _previous;

  @override
  void initState() {
    super.initState();
    _previous = SpringHaptics.config;
    SpringHaptics.configure(widget.config);
  }

  @override
  void didUpdateWidget(SpringHapticsScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config != widget.config) {
      SpringHaptics.configure(widget.config);
    }
  }

  @override
  void dispose() {
    // Restore only if nothing else replaced the configuration
    // while this scope was mounted.
    if (SpringHaptics.config == widget.config) {
      SpringHaptics.configure(_previous);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SpringHapticsScopeData(
      config: widget.config,
      child: widget.child,
    );
  }
}

class _SpringHapticsScopeData extends InheritedWidget {
  const _SpringHapticsScopeData({
    required this.config,
    required super.child,
  });

  final SpringHapticsConfig config;

  @override
  bool updateShouldNotify(_SpringHapticsScopeData oldWidget) {
    return oldWidget.config != config;
  }
}

/// Haptics configuration access on [BuildContext].
extension SpringHapticsContext on BuildContext {
  /// The ambient [SpringHapticsConfig], falling back to the
  /// global [SpringHaptics.config] outside any scope.
  SpringHapticsConfig get springHapticsConfig {
    return SpringHapticsScope.of(this);
  }
}
