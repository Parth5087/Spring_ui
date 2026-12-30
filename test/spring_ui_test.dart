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

  test('clear glass stage 1: no tint gradient, plain example background', () {
    final glass = File('lib/src/core/glass.dart').readAsStringSync();
    final example = File('example/lib/main.dart').readAsStringSync();
    // GlassBox fill is flat and neutral: no palette tint, no glow.
    expect(glass, contains('One flat clear fill'));
    expect(glass, isNot(contains('RadialGradient')));
    expect(glass, isNot(contains('primary.withValues')));
    // Example background is plain and palette-independent.
    expect(example, contains('0xFFF7F8FA'));
    expect(example, contains('0xFF0B0D12'));
    expect(example, isNot(contains('_glow(')));
    expect(example, isNot(contains('backgroundLight')));
    expect(example, isNot(contains('backgroundDark')));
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
}
