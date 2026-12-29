import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spring_ui/spring_ui.dart';

/// Representative widgets from every category (Buttons, Icons,
/// Dock & Toolbar, Lists, Feedback, Charts, Cards, Loaders,
/// Effects, Micro Animations, Feed Motion) rendered in dark and
/// light theme, with a non-default palette, at a narrow 320px
/// width and at 1.6x text scale.
///
/// Deliberately no golden tests: the package has no golden files,
/// and pixel goldens of spring/glass animation would be brittle
/// across Flutter versions, fonts and devices. These tests pin
/// "renders without exception/overflow and stays interactive",
/// which is the regression that actually reaches users. Entrance
/// animations are advanced with fixed pumps, never pumpAndSettle:
/// several representatives loop forever by design.
Widget _host(
  Widget child, {
  bool dark = false,
  double width = 358,
  double textScale = 1,
  SpringPalette? palette,
}) {
  return SpringPaletteScope(
    palette: palette ?? SpringPalettes.rosewood,
    child: MaterialApp(
      theme: ThemeData(
        brightness: dark ? Brightness.dark : Brightness.light,
      ),
      builder: (context, appChild) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: appChild!,
        );
      },
      home: Scaffold(
        body: SingleChildScrollView(
          child: Center(
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    ),
  );
}

Future<void> _pumpClean(
  WidgetTester tester,
  Widget child, {
  bool dark = false,
  double width = 358,
  double textScale = 1,
  SpringPalette? palette,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _host(
      child,
      dark: dark,
      width: width,
      textScale: textScale,
      palette: palette,
    ),
  );
  await tester.pump(const Duration(milliseconds: 700));
  expect(tester.takeException(), isNull);
}

/// One or more representatives per category. Builders (not widget
/// instances) so each condition gets a fresh state.
final Map<String, Widget Function()> _representatives = {
  // Buttons
  'Buttons/SpringButton': () => SpringButton(
        label: 'Continue',
        onTap: () {},
      ),
  'Buttons/SpringActionButton': () => SpringActionButton(
        label: 'Save',
        onTap: () {},
      ),
  'Buttons/SlideToConfirm': () => const SlideToConfirm(),
  // Icons (feedback library icon set)
  'Icons/SpringPlayPauseIcon': () => SpringPlayPauseIcon(
        isPlaying: true,
        onChanged: (_) {},
      ),
  'Icons/SpringHeartBurstIcon': () => SpringHeartBurstIcon(
        isLiked: false,
        onChanged: (_) {},
      ),
  'Icons/SpringSunMoonIcon': () => SpringSunMoonIcon(
        isDark: true,
        onChanged: (_) {},
      ),
  // Dock & Toolbar
  'Dock/MagneticDock': () => const MagneticDock(),
  'Dock/CoverflowDock': () => CoverflowDock(onChanged: (_) {}),
  'Dock/MorphingToolbar': () => MorphingToolbar(
        onAction: (_, __) {},
      ),
  // Lists & Rows
  'Lists/SwipeActionRow': () => SwipeActionRow(onAction: (_) {}),
  'Lists/MultiSelectList': () => MultiSelectList(
        onChanged: (_) {},
      ),
  'Lists/SwipeDeleteRow': () => const SwipeDeleteRow(
        title: 'Morning route',
        subtitle: 'Route 4 · 7:30 AM',
      ),
  // Feedback
  'Feedback/SpringStatusBanner': () => SpringStatusBanner(
        title: 'Saved',
        message: 'Your changes are live.',
        type: SpringStatusType.success,
        onDismiss: () {},
      ),
  'Feedback/SuccessBadge': () => const SuccessBadge(),
  'Feedback/SpringCircularProgress': () =>
      const SpringCircularProgress(
        value: 0.72,
        label: 'Storage used',
      ),
  // Charts & Numbers
  'Charts/DonutChart': () => const DonutChart(),
  'Charts/BarChartGrow': () => const BarChartGrow(),
  'Charts/SparklineTile': () => const SparklineTile(
        title: 'Trips',
        value: '1,248',
        change: '+12%',
        points: [4, 6, 5, 8, 7, 10],
      ),
  // Cards
  'Cards/TicketStubCard': () => const TicketStubCard(),
  'Cards/PricingPlanCard': () => PricingPlanCard(
        onChoose: (_) {},
      ),
  'Cards/GuardianProfileCard': () => GuardianProfileCard(
        onCallProfile: () {},
      ),
  // Loaders
  'Loaders/TypingDots': () => const TypingDots(),
  'Loaders/CometTrailLoader': () => const CometTrailLoader(
        label: 'Syncing your trips',
      ),
  'Loaders/LoaderPack': () => const LoaderPack(),
  // Effects
  'Effects/PulseRings': () => const PulseRings(),
  'Effects/TextScramble': () => const TextScramble(),
  'Effects/RippleTapSurface': () => const RippleTapSurface(),
  // Micro Animations
  'Micro/SpringMicroAnimation': () => SpringMicroAnimation(
        scene: SpringMicroScene.values.first,
      ),
  'Micro/SpringLiveWidget': () => SpringLiveWidget(
        style: SpringLiveWidgetStyle.values.first,
      ),
  // Feed Motion
  'Feed/SpringTiltShineCard': () => const SpringTiltShineCard(),
  'Feed/SpringClipChart': () => const SpringClipChart(),
  'Feed/SpringSnackBarView': () => SpringSnackBarView(
        onAction: () {},
      ),
  'Feed/SpringExpandableCard': () => const SpringExpandableCard(),
};

void main() {
  group('representatives render clean in every condition', () {
    for (final entry in _representatives.entries) {
      testWidgets(
        '${entry.key}: light, dark, narrow 320, text 1.6',
        (tester) async {
          await _pumpClean(tester, entry.value());
          await _pumpClean(tester, entry.value(), dark: true);
          await _pumpClean(tester, entry.value(), width: 320);
          await _pumpClean(
            tester,
            entry.value(),
            width: 320,
            textScale: 1.6,
          );
          // Dispose so looping tickers/timers end with the test.
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  });

  group('palette coverage', () {
    testWidgets('first and last palettes recolor a representative',
        (tester) async {
      for (final palette in [
        SpringPalettes.all.first,
        SpringPalettes.all.last,
      ]) {
        await _pumpClean(
          tester,
          SpringButton(label: palette.name, onTap: () {}),
          palette: palette,
        );
        expect(find.text(palette.name), findsOneWidget);
        await _pumpClean(
          tester,
          SpringButton(label: palette.name, onTap: () {}),
          dark: true,
          palette: palette,
        );
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('every palette preset renders a button cleanly',
        (tester) async {
      for (final palette in SpringPalettes.all) {
        await _pumpClean(
          tester,
          SpringButton(label: 'Go', onTap: () {}),
          palette: palette,
        );
      }
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('first / last item behaviour', () {
    testWidgets('CoverflowDock clamps at the first tile',
        (tester) async {
      int? settled;
      await _pumpClean(
        tester,
        CoverflowDock(
          initialIndex: 0,
          onChanged: (index) => settled = index,
        ),
      );
      // Drag right, trying to move before the first tile.
      await tester.drag(
        find.byType(CoverflowDock),
        const Offset(240, 0),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(settled, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CoverflowDock clamps at the last tile',
        (tester) async {
      int? settled;
      await _pumpClean(
        tester,
        CoverflowDock(
          initialIndex: 4,
          onChanged: (index) => settled = index,
        ),
      );
      // Drag left, trying to move past the last tile.
      await tester.drag(
        find.byType(CoverflowDock),
        const Offset(-240, 0),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(settled, 4);
      expect(tester.takeException(), isNull);
    });

    testWidgets('first and last micro scenes / live styles render',
        (tester) async {
      for (final scene in [
        SpringMicroScene.values.first,
        SpringMicroScene.values.last,
      ]) {
        await _pumpClean(
          tester,
          SpringMicroAnimation(scene: scene),
          width: 320,
        );
      }
      for (final style in [
        SpringLiveWidgetStyle.values.first,
        SpringLiveWidgetStyle.values.last,
      ]) {
        await _pumpClean(
          tester,
          SpringLiveWidget(style: style),
          width: 320,
        );
      }
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('drag cancel and settled behaviour', () {
    testWidgets(
        'SlideToConfirm short drag settles back without confirming',
        (tester) async {
      var confirmed = 0;
      await _pumpClean(
        tester,
        SlideToConfirm(onConfirmed: () => confirmed++),
      );
      final rect = tester.getRect(find.byType(SlideToConfirm));
      final start = Offset(rect.left + 32, rect.center.dy);
      // Well short of the confirm threshold, then release.
      await tester.dragFrom(start, const Offset(70, 0));
      await tester.pump(const Duration(milliseconds: 700));
      expect(confirmed, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SlideToConfirm full drag confirms exactly once',
        (tester) async {
      var confirmed = 0;
      await _pumpClean(
        tester,
        SlideToConfirm(onConfirmed: () => confirmed++),
      );
      final rect = tester.getRect(find.byType(SlideToConfirm));
      final start = Offset(rect.left + 32, rect.center.dy);
      await tester.dragFrom(
        start,
        Offset(rect.width - 40, 0),
      );
      await tester.pump(const Duration(milliseconds: 700));
      expect(confirmed, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CoverflowDock drag-cancel settles on a tile',
        (tester) async {
      int? settled;
      await _pumpClean(
        tester,
        CoverflowDock(
          initialIndex: 2,
          onChanged: (index) => settled = index,
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(CoverflowDock)),
      );
      await gesture.moveBy(const Offset(-80, 0));
      await tester.pump();
      await gesture.cancel();
      await tester.pump(const Duration(milliseconds: 500));
      // Cancel still settles (onHorizontalDragCancel) and reports
      // a valid in-range tile instead of leaving the dock mid-drag.
      expect(settled, isNotNull);
      expect(settled, inInclusiveRange(0, 4));
      expect(tester.takeException(), isNull);
    });

    testWidgets('representative tap targets respond after settling',
        (tester) async {
      var taps = 0;
      await _pumpClean(
        tester,
        SpringButton(label: 'Tap me', onTap: () => taps++),
      );
      await tester.tap(find.text('Tap me'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(taps, 1);

      bool? playing;
      await _pumpClean(
        tester,
        SpringPlayPauseIcon(
          isPlaying: true,
          onChanged: (value) => playing = value,
        ),
      );
      await tester.tap(find.byType(SpringPlayPauseIcon));
      await tester.pump(const Duration(milliseconds: 500));
      expect(playing, isFalse);
      expect(tester.takeException(), isNull);
    });
  });
}
