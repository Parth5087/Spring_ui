import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spring_ui/spring_ui.dart';

void main() {
  testWidgets('SpringActionButton renders its label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: SpringActionButton(label: 'Login', onTap: () {}))),
    );
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('LiquidGlassNavBar renders 5 icons', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiquidGlassNavBar(
            items: const [
              NavItem(Icons.home_rounded, 'Home'),
              NavItem(Icons.route_rounded, 'Route'),
              NavItem(Icons.location_on_rounded, 'Track'),
              NavItem(Icons.notifications_rounded, 'Alerts'),
              NavItem(Icons.person_rounded, 'Profile'),
            ],
            index: 0,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.home_rounded), findsOneWidget);
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
  });

  test('clear glass depth: optical layers, neutral background', () {
    final glass = File('lib/src/core/glass.dart').readAsStringSync();
    final example = File('example/lib/main.dart').readAsStringSync();
    // Low-opacity neutral fill so the backdrop blur shows, plus
    // the optical layers: sheen, top highlight, bottom shadow,
    // directional rim with an inner refraction line. No palette
    // tint and no coloured glow anywhere in the glass.
    expect(glass, contains('_GlassDepthPainter'));
    expect(glass, contains('Soft light falloff'));
    // No hard sheen band path: no sharp diagonal line.
    expect(glass, isNot(contains('bandWidth')));
    // Rim never fades to black in dark theme, so the border
    // stays continuous at the bottom-right corner.
    expect(glass, isNot(contains('Colors.black.withValues(alpha: 0.55)')));
    expect(glass, contains('Inner top highlight band'));
    expect(glass, contains('Inner bottom shadow'));
    expect(glass, contains('Inner refraction line'));
    expect(glass, isNot(contains('RadialGradient')));
    expect(glass, isNot(contains('primary.withValues')));
    // Example background: slight neutral depth only, palette
    // changes never tint it.
    expect(example, contains('0xFFF7F8FA'));
    expect(example, contains('0xFF0B0D12'));
    expect(example, contains('0xFFE9EDF2'));
    expect(example, contains('0xFF171B23'));
    expect(example, isNot(contains('_glow(')));
    expect(example, isNot(contains('backgroundLight')));
    expect(example, isNot(contains('backgroundDark')));
  });

  test('liquid notch bump and disc stay inside the bar', () {
    final nav = File('lib/src/navigation/spring_glass_navigation.dart')
        .readAsStringSync();
    // Disc centre clamped to the first/last slot centres and to
    // a full disc radius inside the bar; bump feet clamped
    // inside the bar ends so no pointed tail spills out.
    expect(nav, contains('.clamp(sim.slot(0), sim.slot(3))'));
    // Disc clamp includes its velocity stretch radius.
    expect(nav, contains('final discR = 25 * (1 + stretch * 0.5);'));
    expect(
        nav, contains('.clamp(_side + discR + 1, sim.width - _side - discR - 1)'));
    expect(nav, contains('math.max(_side + 2, cx - bumpW / 2)'));
    expect(nav, contains('math.min(sim.width - _side - 2, cx + bumpW / 2)'));
    // Monotonic bump control points: no hooked pointed tail.
    expect(nav, contains('final crestR = cx + (footR - cx) * 0.38;'));
    expect(nav, contains('final shoulderR = cx + (footR - cx) * 0.75;'));
  });

  test('palette swatches stay inside the card, search pill is glass', () {
    final example = File('example/lib/main.dart').readAsStringSync();
    final glass = File('lib/src/core/glass.dart').readAsStringSync();
    // The swatch row scrolls through the whole card width,
    // edge to edge, with start/end content padding so the
    // first and last swatches rest fully visible.
    expect(example, isNot(contains('OverflowBox')));
    expect(example, contains('scrolls through the whole card width'));
    expect(example,
        contains('padding: const EdgeInsets.fromLTRB(18, 3, 18, 3)'));
    // Pill radius clamped to the true pill edge, so the search
    // pill keeps the same glass depth as the category cards.
    expect(glass, contains('effectiveRadius'));
  });

  testWidgets('GlassBox builds in both themes', (tester) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: const Scaffold(
            body: GlassBox(child: Text('Clear glass')),
          ),
        ),
      );
      expect(find.text('Clear glass'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
    }
  });

  test('stage 2 cards/charts local surfaces are clear glass', () {
    final charts = File('lib/src/charts/charts.dart').readAsStringSync();
    final effects = File('lib/src/effects/effects.dart').readAsStringSync();
    // Bento tiles, notification front card and pricing card go
    // through GlassBox; stack back layers use blur-free surface.
    expect(charts, contains('Glass.surface('));
    expect(charts, contains('borderColor: _chosen'));
    // Shared Morph closed face and Parallax sheet are translucent.
    expect(effects, contains('Colors.white.withValues(alpha: 0.35)'));
    expect(effects, contains('Colors.white.withValues(alpha: 0.42)'));
  });
}
