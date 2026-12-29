import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spring_ui/spring_ui.dart';

/// Motion theme, haptics, visibility gate and frame overlay tests.
///
/// These are behaviour tests, not golden tests: there are no golden
/// files in this package yet, and pixel goldens for spring/glass
/// motion would be brittle across Flutter versions, fonts and
/// devices. Geometry/semantics assertions below pin the behaviour
/// that matters without freezing pixels.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SpringMotionTheme presets', () {
    test('preset constants carry their documented spring values', () {
      expect(SpringMotionTheme.soft.stiffness, 120);
      expect(SpringMotionTheme.soft.damping, 20);
      expect(SpringMotionTheme.standard.stiffness, 180);
      expect(SpringMotionTheme.standard.damping, 18);
      expect(SpringMotionTheme.snappy.stiffness, 320);
      expect(SpringMotionTheme.snappy.damping, 26);
      expect(SpringMotionTheme.playful.stiffness, 140);
      expect(SpringMotionTheme.playful.damping, 11);
    });

    test('preset() maps every SpringSpringPreset to its theme', () {
      expect(
        SpringMotionTheme.preset(SpringSpringPreset.soft),
        SpringMotionTheme.soft,
      );
      expect(
        SpringMotionTheme.preset(SpringSpringPreset.standard),
        SpringMotionTheme.standard,
      );
      expect(
        SpringMotionTheme.preset(SpringSpringPreset.snappy),
        SpringMotionTheme.snappy,
      );
      expect(
        SpringMotionTheme.preset(SpringSpringPreset.playful),
        SpringMotionTheme.playful,
      );
      // First and last presets are genuinely different feels.
      expect(
        SpringMotionTheme.preset(SpringSpringPreset.values.first),
        isNot(SpringMotionTheme.preset(SpringSpringPreset.values.last)),
      );
    });

    test('defaults are premium quality, scale 1, respect-system', () {
      const theme = SpringMotionTheme();
      expect(theme.quality, SpringMotionQuality.premium);
      expect(theme.durationScale, 1.0);
      expect(theme.curve, Curves.easeOutCubic);
      expect(
        theme.reducedMotion,
        SpringReducedMotionBehavior.respectSystem,
      );
      expect(SpringMotionQuality.values, hasLength(3));
    });
  });

  group('SpringMotionTheme.copyWith / equality', () {
    test('copyWith replaces only the named fields', () {
      const base = SpringMotionTheme();
      final copy = base.copyWith(
        quality: SpringMotionQuality.lite,
        durationScale: 0.5,
      );
      expect(copy.quality, SpringMotionQuality.lite);
      expect(copy.durationScale, 0.5);
      expect(copy.stiffness, base.stiffness);
      expect(copy.damping, base.damping);
      expect(copy.curve, base.curve);
      expect(copy.reducedMotion, base.reducedMotion);
      // The original is immutable.
      expect(base.quality, SpringMotionQuality.premium);
    });

    test('copyWith can change every field', () {
      final copy = const SpringMotionTheme().copyWith(
        quality: SpringMotionQuality.balanced,
        durationScale: 2,
        stiffness: 90,
        damping: 9,
        curve: Curves.linear,
        reducedMotion: SpringReducedMotionBehavior.alwaysReduce,
      );
      expect(copy.quality, SpringMotionQuality.balanced);
      expect(copy.durationScale, 2);
      expect(copy.stiffness, 90);
      expect(copy.damping, 9);
      expect(copy.curve, Curves.linear);
      expect(
        copy.reducedMotion,
        SpringReducedMotionBehavior.alwaysReduce,
      );
    });

    test('equal themes are == with equal hashCodes', () {
      const a = SpringMotionTheme(stiffness: 200, damping: 20);
      const b = SpringMotionTheme(stiffness: 200, damping: 20);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(a.copyWith(stiffness: 201)));
      expect(a.copyWith(), a);
    });
  });

  group('SpringMotionTheme.durationFor', () {
    const base = Duration(milliseconds: 400);

    test('scale 1 keeps the designed duration', () {
      expect(const SpringMotionTheme().durationFor(base), base);
    });

    test('durationScale multiplies the duration', () {
      expect(
        const SpringMotionTheme(durationScale: 0.5).durationFor(base),
        const Duration(milliseconds: 200),
      );
      expect(
        const SpringMotionTheme(durationScale: 2).durationFor(base),
        const Duration(milliseconds: 800),
      );
    });

    test('zero and negative scales settle instantly', () {
      expect(
        const SpringMotionTheme(durationScale: 0).durationFor(base),
        Duration.zero,
      );
      expect(
        const SpringMotionTheme(durationScale: -1).durationFor(base),
        Duration.zero,
      );
    });

    test('alwaysReduce returns zero whatever the scale', () {
      const theme = SpringMotionTheme(
        durationScale: 3,
        reducedMotion: SpringReducedMotionBehavior.alwaysReduce,
      );
      expect(theme.durationFor(base), Duration.zero);
    });

    test('fullMotion and respectSystem still scale (no context here)',
        () {
      for (final behavior in [
        SpringReducedMotionBehavior.fullMotion,
        SpringReducedMotionBehavior.respectSystem,
      ]) {
        final theme = SpringMotionTheme(
          durationScale: 0.5,
          reducedMotion: behavior,
        );
        expect(
          theme.durationFor(base),
          const Duration(milliseconds: 200),
        );
      }
    });
  });

  group('SpringMotionTheme.springDescription', () {
    test('uses theme stiffness/damping with mass 1', () {
      final description = SpringMotionTheme.snappy.springDescription();
      expect(description.mass, 1);
      expect(description.stiffness, 320);
      expect(description.damping, 26);
    });

    test('local scales multiply the theme values', () {
      final description = const SpringMotionTheme().springDescription(
        stiffnessScale: 0.5,
        dampingScale: 2,
      );
      expect(description.stiffness, 90);
      expect(description.damping, 36);
    });

    test('non-positive results are clamped to a usable spring', () {
      final description = const SpringMotionTheme(
        stiffness: 0,
        damping: 0,
      ).springDescription();
      expect(description.stiffness, greaterThan(0));
      expect(description.damping, greaterThan(0));
    });
  });

  group('reduced motion + SpringMotionScope', () {
    Future<bool> reduceFor(
      WidgetTester tester,
      SpringReducedMotionBehavior behavior, {
      required bool disableAnimations,
    }) async {
      late bool result;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              disableAnimations: disableAnimations,
            ),
            child: Builder(
              builder: (context) {
                result = SpringMotionTheme(reducedMotion: behavior)
                    .shouldReduceMotion(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      return result;
    }

    testWidgets('respectSystem follows MediaQuery.disableAnimations',
        (tester) async {
      expect(
        await reduceFor(
          tester,
          SpringReducedMotionBehavior.respectSystem,
          disableAnimations: true,
        ),
        isTrue,
      );
      expect(
        await reduceFor(
          tester,
          SpringReducedMotionBehavior.respectSystem,
          disableAnimations: false,
        ),
        isFalse,
      );
    });

    testWidgets('alwaysReduce / fullMotion ignore the system setting',
        (tester) async {
      expect(
        await reduceFor(
          tester,
          SpringReducedMotionBehavior.alwaysReduce,
          disableAnimations: false,
        ),
        isTrue,
      );
      expect(
        await reduceFor(
          tester,
          SpringReducedMotionBehavior.fullMotion,
          disableAnimations: true,
        ),
        isFalse,
      );
    });

    testWidgets('scope provides theme; no scope means the default',
        (tester) async {
      SpringMotionTheme? ambient;
      SpringMotionTheme? maybe;
      SpringMotionQuality? quality;
      Widget probe() {
        return Builder(
          builder: (context) {
            ambient = context.springMotion;
            maybe = SpringMotionScope.maybeOf(context);
            quality = context.springQuality;
            return const SizedBox();
          },
        );
      }

      await tester.pumpWidget(MaterialApp(home: probe()));
      expect(ambient, const SpringMotionTheme());
      expect(maybe, isNull);
      expect(quality, SpringMotionQuality.premium);

      await tester.pumpWidget(
        MaterialApp(
          home: SpringMotionScope(
            theme: SpringMotionTheme.playful.copyWith(
              quality: SpringMotionQuality.lite,
            ),
            child: probe(),
          ),
        ),
      );
      expect(ambient!.stiffness, SpringMotionTheme.playful.stiffness);
      expect(maybe, ambient);
      expect(quality, SpringMotionQuality.lite);
    });

    testWidgets('nested scope overrides the outer theme',
        (tester) async {
      late SpringMotionTheme seen;
      await tester.pumpWidget(
        MaterialApp(
          home: SpringMotionScope(
            theme: SpringMotionTheme.soft,
            child: SpringMotionScope(
              theme: SpringMotionTheme.snappy,
              child: Builder(
                builder: (context) {
                  seen = SpringMotionScope.of(context);
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      expect(seen, SpringMotionTheme.snappy);
    });

    testWidgets('changing the scope theme rebuilds dependents',
        (tester) async {
      late SpringMotionTheme seen;
      Widget host(SpringMotionTheme theme) {
        return MaterialApp(
          home: SpringMotionScope(
            theme: theme,
            child: Builder(
              builder: (context) {
                seen = context.springMotion;
                return const SizedBox();
              },
            ),
          ),
        );
      }

      await tester.pumpWidget(host(SpringMotionTheme.soft));
      expect(seen, SpringMotionTheme.soft);
      await tester.pumpWidget(host(SpringMotionTheme.playful));
      expect(seen, SpringMotionTheme.playful);
    });

    testWidgets('every quality tier is readable through the scope',
        (tester) async {
      for (final quality in SpringMotionQuality.values) {
        late SpringMotionQuality seen;
        await tester.pumpWidget(
          MaterialApp(
            home: SpringMotionScope(
              theme: SpringMotionTheme(quality: quality),
              child: Builder(
                builder: (context) {
                  seen = context.springQuality;
                  return const SizedBox();
                },
              ),
            ),
          ),
        );
        expect(seen, quality);
      }
    });
  });

  group('SpringHapticsConfig', () {
    test('defaults are enabled at medium intensity', () {
      const config = SpringHapticsConfig();
      expect(config.enabled, isTrue);
      expect(config.intensity, SpringHapticIntensity.medium);
      expect(config.isActive, isTrue);
    });

    test('off intensity or disabled switch silences feedback', () {
      expect(
        const SpringHapticsConfig(
          intensity: SpringHapticIntensity.off,
        ).isActive,
        isFalse,
      );
      expect(
        const SpringHapticsConfig(enabled: false).isActive,
        isFalse,
      );
      expect(
        const SpringHapticsConfig(
          enabled: false,
          intensity: SpringHapticIntensity.off,
        ).isActive,
        isFalse,
      );
      for (final intensity in [
        SpringHapticIntensity.light,
        SpringHapticIntensity.medium,
        SpringHapticIntensity.heavy,
      ]) {
        expect(
          SpringHapticsConfig(intensity: intensity).isActive,
          isTrue,
        );
      }
    });

    test('copyWith and equality', () {
      const base = SpringHapticsConfig();
      final copy = base.copyWith(
        intensity: SpringHapticIntensity.heavy,
      );
      expect(copy.intensity, SpringHapticIntensity.heavy);
      expect(copy.enabled, isTrue);
      expect(base.copyWith(enabled: false).enabled, isFalse);
      expect(base.copyWith(), base);
      expect(base.hashCode, const SpringHapticsConfig().hashCode);
      expect(base, isNot(copy));
    });
  });

  group('SpringHaptics platform calls (mocked channel)', () {
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      SpringHaptics.reset();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform,
              (call) async {
        calls.add(call);
        return null;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
      SpringHaptics.reset();
    });

    test('selection at medium plays one selection click', () async {
      await SpringHaptics.selection();
      expect(calls, hasLength(1));
      expect(calls.single.method, 'HapticFeedback.vibrate');
      expect(
        calls.single.arguments.toString(),
        contains('selectionClick'),
      );
    });

    test('intensity off plays nothing for any event', () async {
      SpringHaptics.configure(
        const SpringHapticsConfig(
          intensity: SpringHapticIntensity.off,
        ),
      );
      for (final event in SpringHapticEvent.values) {
        await SpringHaptics.trigger(event);
      }
      await SpringHaptics.light();
      await SpringHaptics.medium();
      await SpringHaptics.heavy();
      expect(calls, isEmpty);
    });

    test('enabled: false plays nothing', () async {
      SpringHaptics.configure(
        const SpringHapticsConfig(enabled: false),
      );
      await SpringHaptics.success();
      await SpringHaptics.impact();
      expect(calls, isEmpty);
      expect(SpringHaptics.config.enabled, isFalse);
    });

    test('heavy selection upgrades to a light impact', () async {
      SpringHaptics.configure(
        const SpringHapticsConfig(
          intensity: SpringHapticIntensity.heavy,
        ),
      );
      await SpringHaptics.selection();
      expect(calls, hasLength(1));
      expect(
        calls.single.arguments.toString(),
        contains('lightImpact'),
      );
    });

    test('warning strength follows the configured intensity',
        () async {
      const expected = {
        SpringHapticIntensity.light: 'mediumImpact',
        SpringHapticIntensity.medium: 'heavyImpact',
        SpringHapticIntensity.heavy: 'vibrate',
      };
      for (final entry in expected.entries) {
        calls.clear();
        SpringHaptics.reset();
        SpringHaptics.configure(
          SpringHapticsConfig(intensity: entry.key),
        );
        await SpringHaptics.warning();
        expect(calls, hasLength(1), reason: '${entry.key}');
        expect(
          calls.single.arguments.toString(),
          contains(entry.value),
          reason: '${entry.key}',
        );
      }
    });

    test('requested intensity is capped by the configuration',
        () async {
      SpringHaptics.configure(
        const SpringHapticsConfig(
          intensity: SpringHapticIntensity.light,
        ),
      );
      await SpringHaptics.heavy();
      expect(calls, hasLength(1));
      expect(
        calls.single.arguments.toString(),
        contains('lightImpact'),
      );
    });

    test('rapid repeats of the same event are throttled', () async {
      await SpringHaptics.selection();
      await SpringHaptics.selection();
      await SpringHaptics.selection();
      expect(calls, hasLength(1));
    });

    test('reset restores the default configuration', () async {
      SpringHaptics.configure(
        const SpringHapticsConfig(enabled: false),
      );
      SpringHaptics.reset();
      expect(SpringHaptics.config, const SpringHapticsConfig());
      await SpringHaptics.selection();
      expect(calls, hasLength(1));
    });
  });

  group('SpringHapticsScope', () {
    setUp(SpringHaptics.reset);
    tearDown(SpringHaptics.reset);

    testWidgets('scope config is readable and syncs globally',
        (tester) async {
      SpringHapticsConfig? ambient;
      SpringHapticsConfig? maybe;
      const config = SpringHapticsConfig(
        intensity: SpringHapticIntensity.heavy,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: SpringHapticsScope(
            config: config,
            child: Builder(
              builder: (context) {
                ambient = context.springHapticsConfig;
                maybe = SpringHapticsScope.maybeOf(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      expect(ambient, config);
      expect(maybe, config);
      expect(SpringHaptics.config, config);

      // Leaving the tree restores the previous global config.
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      expect(SpringHaptics.config, const SpringHapticsConfig());
    });

    testWidgets('outside a scope, of() falls back to the global',
        (tester) async {
      SpringHapticsConfig? ambient;
      SpringHapticsConfig? maybe;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ambient = SpringHapticsScope.of(context);
              maybe = SpringHapticsScope.maybeOf(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(ambient, const SpringHapticsConfig());
      expect(maybe, isNull);
    });

    testWidgets('innermost nested scope wins, then restores outer',
        (tester) async {
      const outer = SpringHapticsConfig(
        intensity: SpringHapticIntensity.light,
      );
      const inner = SpringHapticsConfig(
        intensity: SpringHapticIntensity.off,
      );
      Widget host({required bool withInner}) {
        final probe = Builder(
          builder: (context) {
            return Text(
              context.springHapticsConfig.intensity.name,
              textDirection: TextDirection.ltr,
            );
          },
        );
        return MaterialApp(
          home: SpringHapticsScope(
            config: outer,
            child: withInner
                ? SpringHapticsScope(config: inner, child: probe)
                : probe,
          ),
        );
      }

      await tester.pumpWidget(host(withInner: true));
      expect(find.text('off'), findsOneWidget);
      expect(SpringHaptics.config, inner);

      await tester.pumpWidget(host(withInner: false));
      expect(find.text('light'), findsOneWidget);
    });
  });

  group('SpringVisibilityGate', () {
    bool tickerEnabled(WidgetTester tester) {
      final finder = find.descendant(
        of: find.byType(SpringVisibilityGate),
        matching: find.byType(TickerMode),
      );
      return tester.widget<TickerMode>(finder.first).enabled;
    }

    Widget scrollHost(
      ScrollController controller, {
      bool gateEnabled = true,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: ListView(
            controller: controller,
            // Build far items too, so the gate itself decides.
            cacheExtent: 4000,
            children: [
              const SizedBox(height: 2000),
              SpringVisibilityGate(
                enabled: gateEnabled,
                child: const SizedBox(
                  height: 100,
                  child: Text('gated child'),
                ),
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      );
    }

    testWidgets('far off-screen child has tickers paused, '
        'scrolling near resumes them', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(scrollHost(controller));
      await tester.pump();
      await tester.pump();
      expect(find.text('gated child'), findsOneWidget);
      expect(tickerEnabled(tester), isFalse);

      controller.jumpTo(1700);
      await tester.pump();
      await tester.pump();
      expect(tickerEnabled(tester), isTrue);

      // Scrolling far away again pauses them again.
      controller.jumpTo(0);
      await tester.pump();
      await tester.pump();
      expect(tickerEnabled(tester), isFalse);
    });

    testWidgets('disabled gate never pauses tickers', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        scrollHost(controller, gateEnabled: false),
      );
      await tester.pump();
      await tester.pump();
      expect(tickerEnabled(tester), isTrue);
    });

    testWidgets('gate outside a scrollable keeps tickers running',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SpringVisibilityGate(child: Text('plain child')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('plain child'), findsOneWidget);
      expect(tickerEnabled(tester), isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('SpringFrameOverlay', () {
    Widget host({required bool enabled}) {
      return MaterialApp(
        home: Scaffold(
          body: SpringFrameOverlay(
            enabled: enabled,
            child: const Center(child: Text('app content')),
          ),
        ),
      );
    }

    testWidgets('disabled shows only the child, no readout',
        (tester) async {
      await tester.pumpWidget(host(enabled: false));
      await tester.pump();
      expect(find.text('app content'), findsOneWidget);
      expect(find.textContaining('FPS'), findsNothing);
    });

    testWidgets('enabled shows the FPS readout over the child',
        (tester) async {
      await tester.pumpWidget(host(enabled: true));
      await tester.pump();
      expect(find.text('app content'), findsOneWidget);
      expect(find.textContaining('FPS'), findsOneWidget);
      expect(find.textContaining('jank'), findsOneWidget);
    });

    testWidgets('readout never intercepts touches', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SpringFrameOverlay(
              enabled: true,
              alignment: Alignment.center,
              child: Center(
                child: GestureDetector(
                  onTap: () => taps++,
                  child: const SizedBox(
                    width: 200,
                    height: 200,
                    child: Text('tap target'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('tap target'));
      expect(taps, 1);
    });

    testWidgets('toggling enabled adds and removes the readout',
        (tester) async {
      await tester.pumpWidget(host(enabled: false));
      expect(find.textContaining('FPS'), findsNothing);
      await tester.pumpWidget(host(enabled: true));
      await tester.pump();
      expect(find.textContaining('FPS'), findsOneWidget);
      await tester.pumpWidget(host(enabled: false));
      await tester.pump();
      expect(find.textContaining('FPS'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
