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

  testWidgets('LiquidGlassNavBar lens stays inside bar at both ends',
      (tester) async {
    var index = 0;
    Widget bar() => MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: LiquidGlassNavBar(
                  items: const [
                    NavItem(Icons.home_rounded, 'Home'),
                    NavItem(Icons.route_rounded, 'Route'),
                    NavItem(Icons.location_on_rounded, 'Track'),
                    NavItem(Icons.notifications_rounded, 'Alerts'),
                    NavItem(Icons.person_rounded, 'Profile'),
                  ],
                  index: index,
                  onChanged: (i) => index = i,
                ),
              ),
            ),
          ),
        );
    await tester.pumpWidget(bar());

    // Travel to the last item and check mid-flight (lens widest):
    // the lens must not overflow the bar's right end, and the
    // Profile icon must sit at the clamped lens centre.
    await tester.tap(find.text('Profile'));
    await tester.pumpWidget(bar());
    await tester.pump(const Duration(milliseconds: 170));
    var glasses = find.byType(SpringLiquidGlass);
    expect(glasses, findsNWidgets(2)); // bar + travelling lens
    var barRect = tester.getRect(glasses.first);
    var lensRect = tester.getRect(glasses.last);
    expect(lensRect.left, greaterThanOrEqualTo(barRect.left + 5.9));
    expect(lensRect.right, lessThanOrEqualTo(barRect.right - 5.9));
    await tester.pumpAndSettle();
    // At rest the pill is clamped too, icon centred in it: Profile
    // icon centre sits inward of its slot centre (bar right - 43).
    final profileCentre =
        tester.getCenter(find.byIcon(Icons.person_rounded)).dx;
    expect(profileCentre, lessThan(barRect.right - 43));

    // Same at the start end travelling back to Home.
    await tester.tap(find.text('Home'));
    await tester.pumpWidget(bar());
    await tester.pump(const Duration(milliseconds: 170));
    glasses = find.byType(SpringLiquidGlass);
    barRect = tester.getRect(glasses.first);
    lensRect = tester.getRect(glasses.last);
    expect(lensRect.left, greaterThanOrEqualTo(barRect.left + 5.9));
    expect(lensRect.right, lessThanOrEqualTo(barRect.right - 5.9));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'LiquidGlassNavBar geometry is identical at every quality',
      (tester) async {
    // Real phone geometry: 390 wide, 20 page padding each side,
    // 4 bar margin each side -> 342 bar, 64.4 slot, 68 height.
    for (final quality in SpringMotionQuality.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: SpringMotionScope(
              theme: SpringMotionTheme(quality: quality),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: LiquidGlassNavBar(
                  items: [
                    NavItem(Icons.home_outlined, 'Home'),
                    NavItem(Icons.alt_route_rounded, 'Route'),
                    NavItem(Icons.place_outlined, 'Track'),
                    NavItem(
                      Icons.notifications_none_rounded,
                      'Alerts',
                      badge: 3,
                    ),
                    NavItem(Icons.person_outline_rounded, 'Profile'),
                  ],
                  index: 0,
                  onChanged: _ignoreIndex,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final bar = tester.getRect(find.byType(SpringLiquidGlass).first);
      expect(bar.width, closeTo(342, 0.1), reason: '$quality width');
      expect(bar.height, closeTo(68, 0.1), reason: '$quality height');
      // Every icon centre sits inside the bar vertically, and the
      // selected Home icon sits at the clamped pill centre
      // (left 6 + pill width 80.5 / 2 = 46.25 from the bar edge).
      for (final icon in [
        Icons.home_outlined,
        Icons.alt_route_rounded,
        Icons.place_outlined,
        Icons.notifications_none_rounded,
        Icons.person_outline_rounded,
      ]) {
        final centre = tester.getCenter(find.byIcon(icon));
        expect(centre.dy, greaterThan(bar.top), reason: '$quality $icon');
        expect(centre.dy, lessThan(bar.bottom), reason: '$quality $icon');
      }
      final home = tester.getCenter(find.byIcon(Icons.home_outlined));
      expect(home.dx - bar.left, closeTo(46.25, 1.5),
          reason: '$quality home centre');
      // Badge fully inside the bar bounds.
      final badge = tester.getRect(find.text('3'));
      expect(badge.top, greaterThanOrEqualTo(bar.top));
      expect(badge.right, lessThanOrEqualTo(bar.right));
    }
  });

  glassTests();
}

void _ignoreIndex(int _) {}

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
