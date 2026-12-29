import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Every modular entrypoint, imported together with prefixes. The
// point of this file is compile-time: each entrypoint must be
// usable on its own (theme/motion core included) and importing
// several together must not produce conflicting declarations.
// Prefixes also prove which entrypoint owns which declaration.
import 'package:spring_ui/buttons.dart' as buttons;
import 'package:spring_ui/charts.dart' as charts;
import 'package:spring_ui/effects.dart' as effects;
import 'package:spring_ui/feed_motion.dart' as feed;
import 'package:spring_ui/feedback.dart' as feedback;
import 'package:spring_ui/glass.dart' as glass;
import 'package:spring_ui/inputs.dart' as inputs;
import 'package:spring_ui/micro.dart' as micro;
import 'package:spring_ui/motion.dart' as motion;
import 'package:spring_ui/navigation.dart' as navigation;
import 'package:spring_ui/pickers.dart' as pickers;
import 'package:spring_ui/tabs.dart' as tabs;
import 'package:spring_ui/theme.dart' as theme;
import 'package:spring_ui/toggles.dart' as toggles;

// The all-in-one entrypoint must coexist with the modular ones.
import 'package:spring_ui/spring_ui.dart' as spring;

void main() {
  group('theme.dart', () {
    test('exposes colours, palettes and the palette scope type', () {
      expect(theme.SpringColors.primary, const Color(0xFF4584F7));
      expect(theme.AppColor.primary, theme.SpringColors.primary);
      expect(theme.SpringPalettes.springBlue.name, isNotEmpty);
      expect(theme.SpringPalettes.all, isNotEmpty);
      expect(
        theme.SpringPalettes.all.first,
        theme.SpringPalettes.springBlue,
      );
      for (final palette in theme.SpringPalettes.all) {
        expect(palette.shades, hasLength(6), reason: palette.name);
        expect(palette.backgroundDark, palette.shades.first);
        expect(palette.backgroundLight, palette.shades.last);
      }
      const scope = theme.SpringPaletteScope(
        palette: theme.SpringPalettes.springBlue,
        child: SizedBox(),
      );
      expect(scope.palette, theme.SpringPalettes.springBlue);
    });

    test('palette fromColor derives a full palette', () {
      final palette =
          theme.SpringPalette.fromColor(const Color(0xFF7C4DFF));
      expect(palette.primary, const Color(0xFF7C4DFF));
      expect(palette.shades, hasLength(6));
      expect(palette.flood.colors, hasLength(2));
    });
  });

  group('motion.dart', () {
    test('exposes motion, haptics and accessibility primitives', () {
      expect(
        motion.SpringMotionTheme.standard.stiffness,
        spring.SpringMotionTheme.standard.stiffness,
      );
      expect(motion.SpringMotionQuality.values, hasLength(3));
      expect(motion.SpringSpringPreset.values, hasLength(4));
      expect(
        motion.SpringReducedMotionBehavior.values,
        hasLength(3),
      );
      expect(const motion.SpringHapticsConfig().isActive, isTrue);
      expect(motion.SpringHapticIntensity.values, hasLength(4));
      expect(motion.SpringHapticEvent.values, hasLength(4));
      // Same declarations as the all-in-one import, not copies.
      expect(
        motion.SpringMotionTheme.soft,
        spring.SpringMotionTheme.soft,
      );
      expect(
        motion.SpringColors.primary,
        theme.SpringColors.primary,
      );
    });

    testWidgets('motion scopes and helpers build standalone',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: motion.SpringMotionScope(
            theme: motion.SpringMotionTheme.snappy,
            child: motion.SpringHapticsScope(
              config: motion.SpringHapticsConfig(
                intensity: motion.SpringHapticIntensity.off,
              ),
              child: motion.SpringVisibilityGate(
                child: motion.SpringFrameOverlay(
                  child: motion.SpringTouchTarget(
                    child: motion.SpringDecorative(
                      child: Text('motion core'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('motion core'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('glass.dart', () {
    testWidgets('glass surfaces build from the glass entrypoint',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: glass.SpringGlassScope(
              quality: glass.SpringGlassQuality.standard,
              child: Column(
                children: [
                  glass.GlassBox(child: Text('frosted')),
                  glass.SpringLiquidGlass(child: Text('liquid')),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('frosted'), findsOneWidget);
      expect(find.text('liquid'), findsOneWidget);
      expect(glass.SpringGlassQuality.values, hasLength(4));
      expect(tester.takeException(), isNull);
    });
  });

  group('buttons.dart', () {
    testWidgets('button widgets build standalone', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                buttons.SpringButton(
                  label: 'Continue',
                  onTap: () {},
                ),
                buttons.SpringActionButton(
                  label: 'Save',
                  onTap: () {},
                ),
                const buttons.SlideToConfirm(),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(buttons.SpringButtonStyle.values, isNotEmpty);
      expect(
        buttons.SpringActionButtonState.values,
        hasLength(3),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('navigation.dart / tabs.dart', () {
    testWidgets('nav bar, dock and tabs build standalone',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                navigation.LiquidGlassNavBar(
                  items: const [
                    navigation.NavItem(Icons.home_rounded, 'Home'),
                    navigation.NavItem(
                      Icons.person_rounded,
                      'Profile',
                    ),
                  ],
                  index: 0,
                  onChanged: (_) {},
                ),
                const navigation.MagneticDock(),
                tabs.LiquidTabs(
                  labels: const ['One', 'Two'],
                  index: 0,
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byIcon(Icons.home_rounded), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('inputs.dart / toggles.dart / pickers.dart', () {
    testWidgets('input controls build standalone', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  toggles.SpringToggle(
                    value: true,
                    onChanged: (_) {},
                  ),
                  inputs.SpringCheckbox(
                    value: false,
                    label: 'Agree',
                    onChanged: (_) {},
                  ),
                  inputs.QuantityStepper(
                    value: 2,
                    onChanged: (_) {},
                  ),
                  pickers.SpringDateTimePicker(
                    style: pickers.SpringDateTimeStyle.values.first,
                    onChanged: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(toggles.SpringToggle), findsOneWidget);
      expect(toggles.SpringToggleStyle.values, isNotEmpty);
      expect(pickers.SpringDateTimeStyle.values, isNotEmpty);
      // Date/time helpers re-exported by pickers.dart.
      expect(pickers.LiquidGlassCalendar, isNotNull);
      expect(pickers.SchedulePicker, isNotNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('feedback.dart', () {
    testWidgets('feedback and icon widgets build standalone',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                feedback.SpringStatusBanner(
                  title: 'Saved',
                  message: 'Your changes are live.',
                  type: feedback.SpringStatusType.success,
                  onDismiss: () {},
                ),
                feedback.SpringPlayPauseIcon(
                  isPlaying: true,
                  onChanged: (_) {},
                ),
                const feedback.SuccessBadge(),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Saved'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('charts.dart', () {
    testWidgets('chart and card widgets build standalone',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  charts.DonutChart(),
                  charts.TicketStubCard(),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(charts.DonutChart), findsOneWidget);
      expect(find.byType(charts.TicketStubCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('effects.dart', () {
    testWidgets('effect and loader widgets build standalone',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  effects.TypingDots(),
                  effects.CometTrailLoader(label: 'Syncing'),
                  effects.PulseRings(),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(effects.TypingDots), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('micro.dart / feed_motion.dart', () {
    testWidgets('micro scenes and feed widgets build standalone',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  micro.SpringMicroAnimation(
                    scene: micro.SpringMicroScene.values.first,
                  ),
                  micro.SpringLiveWidget(
                    style: micro.SpringLiveWidgetStyle.values.first,
                  ),
                  const feed.SpringTiltShineCard(),
                  const feed.SpringSnackBarView(),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byType(micro.SpringMicroAnimation),
        findsOneWidget,
      );
      expect(find.byType(micro.SpringLiveWidget), findsOneWidget);
      expect(feed.SpringShineStyle.values, isNotEmpty);
      expect(feed.SpringSnackStyle.values, isNotEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('spring_ui.dart (all in one)', () {
    test('core declarations match the modular entrypoints', () {
      // Identical types through every import path: a theme built
      // from motion.dart is accepted where spring_ui.dart's is.
      const fromMotion = motion.SpringMotionTheme.playful;
      const spring.SpringMotionTheme fromAll = fromMotion;
      expect(fromAll, spring.SpringMotionTheme.playful);
      expect(
        spring.SpringPalettes.all.length,
        theme.SpringPalettes.all.length,
      );
      expect(
        spring.SpringColors.primary,
        buttons.SpringColors.primary,
      );
      expect(
        spring.SpringColors.primary,
        navigation.SpringColors.primary,
      );
    });
  });
}
