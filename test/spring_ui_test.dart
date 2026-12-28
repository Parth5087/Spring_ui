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

  glassTests();
}

void glassTests() {
  testWidgets('GlassBox renders in every quality, grouped or not',
      (tester) async {
    for (final quality in SpringGlassQuality.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SpringGlassGroup(
              quality: quality,
              child: GlassBox(
                interactive: true,
                padding: const EdgeInsets.all(16),
                child: Text('glass ${quality.name}'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('glass ${quality.name}'), findsOneWidget);
    }
  });

  testWidgets('interactive GlassBox presses and settles', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: GlassBox(
              interactive: true,
              padding: EdgeInsets.all(24),
              child: Text('press me'),
            ),
          ),
        ),
      ),
    );
    await tester.press(find.text('press me'));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    expect(find.text('press me'), findsOneWidget);
  });

  testWidgets('SpringLiquidGlass renders child and merges safely',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SpringLiquidGlass(
              radius: 999,
              interactive: true,
              mergeRect: Rect.fromLTWH(-40, -10, 280, 68),
              mergeStrength: 0.8,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              child: Text('liquid'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('liquid'), findsOneWidget);
    await tester.press(find.text('liquid'));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    expect(find.text('liquid'), findsOneWidget);
  });
}
