import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spring_ui/spring_ui.dart';
import 'package:spring_ui/src/live/live_scene_shell.dart';

void main() {
  test('glass bars top Navigation Bars, example total 391 demos', () {
    final example = File('example/lib/main.dart').readAsStringSync();
    final demoCount = RegExp(r"_Demo\('").allMatches(example).length;

    expect(demoCount, 391);
    expect(example, contains("name: 'Navigation Bars'"));
    const bars = [
      'Glass Lens Nav Bar',
      'Hop Glass Nav Bar',
      'Liquid Notch Nav Bar',
      'Name Pill Nav Bar',
    ];
    for (final bar in bars) {
      expect(example, contains("_Demo('$bar'"));
      expect(example, contains("'$bar':"));
    }
    // The four bars are demos 01-04, in order, before the previous
    // first demo, which shifts to 05.
    var previous = -1;
    for (final bar in bars) {
      final at = example.indexOf("_Demo('$bar'");
      expect(at, greaterThan(previous));
      previous = at;
    }
    expect(
      previous,
      lessThan(example.indexOf("_Demo('Liquid Glass Nav Bar'")),
    );
    // The full scene demo is gone.
    expect(example, isNot(contains('SpringGlassNavigation')));
    // Liquid Tab Bar sits in Navigation Bars as demo 05, after the
    // four glass bars and before the previous first demo.
    expect(example, contains("_Demo('Liquid Tab Bar'"));
    expect(example, contains("'Liquid Tab Bar':"));
    expect(
      example.indexOf("_Demo('Name Pill Nav Bar'"),
      lessThan(example.indexOf("_Demo('Liquid Tab Bar'")),
    );
    expect(
      example.indexOf("_Demo('Liquid Tab Bar'"),
      lessThan(example.indexOf("_Demo('Liquid Glass Nav Bar'")),
    );
    // Tabs is back to its previous order, Liquid Tabs first.
    expect(
      example.indexOf("name: 'Tabs'"),
      lessThan(example.indexOf("_Demo('Liquid Tabs'")),
    );
    expect(
      example.indexOf("_Demo('Liquid Tab Bar'"),
      lessThan(example.indexOf("name: 'Tabs'")),
    );
    expect(example, contains("name: 'Live Widgets'"));
    expect(example, contains("_Demo('Cutting Chai'"));
    expect(example, contains("_Demo('Tide'"));
    expect(example, contains("_Demo('Lotus'"));
    expect(example, contains("'Cutting Chai':"));
    expect(example, contains("'Tide':"));
    expect(example, contains("'Lotus':"));
  });

  test('live scene shaders are bundled and registered', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();

    for (final shader in [
      'chai.frag',
      'tide.frag',
      'lotus.frag',
    ]) {
      expect(pubspec, contains('- shaders/$shader'));
      expect(File('shaders/$shader').existsSync(), isTrue);
    }
    // The Liquid Tab Bar and the four glass bars are shader-free Dart.
    expect(pubspec, isNot(contains('tabbar.frag')));
    expect(File('shaders/tabbar.frag').existsSync(), isFalse);
    expect(pubspec, isNot(contains('nav.frag')));
    expect(File('shaders/nav.frag').existsSync(), isFalse);
    expect(pubspec, isNot(contains('sensors_plus')));
  });

  testWidgets('all three live scenes build with captions or fallback',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                SpringChaiLiveWidget(height: 320, enableTilt: false),
                SpringTideLiveWidget(height: 320, enableTilt: false),
                SpringLotusLiveWidget(height: 320),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.textContaining('Cutting Chai'), findsWidgets);
    expect(find.textContaining('TIDE'), findsWidgets);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data == 'LOTUS' || widget.data == 'Lotus'),
      ),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('missing native tilt channel does not break Tide',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SpringLiveWidget(
            style: SpringLiveWidgetStyle.tide,
            height: 320,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.textContaining('TIDE'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('four glass bars build and report taps', (tester) async {
    const items = [
      NavItem(Icons.home_rounded, 'Home'),
      NavItem(Icons.search_rounded, 'Search'),
      NavItem(Icons.bookmark_rounded, 'Saved'),
      NavItem(Icons.person_rounded, 'Profile'),
    ];
    final tapped = <int>[];
    Widget bar(Widget child) {
      return SizedBox(width: 390, child: child);
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                bar(SpringGlassLensNavBar(
                  items: items,
                  index: 1,
                  onChanged: tapped.add,
                )),
                bar(SpringHopGlassNavBar(
                  items: items,
                  index: 2,
                  onChanged: tapped.add,
                )),
                bar(SpringLiquidNotchNavBar(
                  items: items,
                  index: 3,
                  onChanged: tapped.add,
                )),
                bar(SpringNamePillNavBar(
                  items: items,
                  index: 3,
                  onChanged: tapped.add,
                )),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.byType(SpringGlassLensNavBar), findsOneWidget);
    expect(find.byType(SpringHopGlassNavBar), findsOneWidget);
    expect(find.byType(SpringLiquidNotchNavBar), findsOneWidget);
    expect(find.byType(SpringNamePillNavBar), findsOneWidget);
    expect(find.text('Profile'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Same glass family as the Liquid Tab Bar: 64 bar, heights
    // 84/124/108/84 (ball/bump headroom above), slots centred at
    // x = 8 + 374 * (i + 0.5) / 4 at 390 wide.
    expect(tester.getSize(find.byType(SpringGlassLensNavBar)),
        const Size(390, 84));
    expect(tester.getSize(find.byType(SpringHopGlassNavBar)),
        const Size(390, 124));
    expect(tester.getSize(find.byType(SpringLiquidNotchNavBar)),
        const Size(390, 108));
    expect(tester.getSize(find.byType(SpringNamePillNavBar)),
        const Size(390, 84));

    // Tap the first slot of the lens bar (starts on index 1).
    await tester.tapAt(const Offset(54.75, 42));
    await tester.pump(const Duration(milliseconds: 120));
    expect(tapped.last, 0);

    // Drag the lens across to the last slot.
    await tester.dragFrom(const Offset(54.75, 42), const Offset(280.5, 0));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tapped.last, 3);

    // Hop bar centre is 82 into its band. Tap slot 0 (starts on 2).
    await tester.tapAt(const Offset(54.75, 84 + 82));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tapped.last, 0);

    // Notch bar centre is 66 into its band. Tap slot 1 (starts on 3).
    await tester.tapAt(const Offset(148.25, 84 + 124 + 66));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tapped.last, 1);

    // Name pill: tap the first tab's area (starts on index 3).
    await tester.tapAt(const Offset(45, 84 + 124 + 108 + 42));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tapped.last, 0);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('liquid tab bar builds and reports taps and drags',
      (tester) async {
    const items = [
      NavItem(Icons.chat_bubble_outline_rounded, 'Chat'),
      NavItem(Icons.newspaper_rounded, 'News'),
      NavItem(Icons.lightbulb_outline_rounded, 'Ideas'),
      NavItem(Icons.check_box_outlined, 'Tasks'),
      NavItem(Icons.group_outlined, 'People'),
    ];
    final tapped = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 390,
            child: SpringLiquidTabBar(
              items: items,
              index: 0,
              onChanged: tapped.add,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.byType(SpringLiquidTabBar), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Supplied geometry at 390 wide: 84 tall overall, the 64 bar
    // centred at y = 42 spanning x = 8..382 at rest, five slots
    // centred at about 56.9/125.9/195/264.1/333.1. First and last
    // slots sit inside the bar.
    expect(
        tester.getSize(find.byType(SpringLiquidTabBar)), const Size(390, 84));

    // Tap the last slot (starts on index 0).
    await tester.tapAt(const Offset(333.1, 42));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tapped.last, 4);

    // Drag the lens back across to the first slot.
    await tester.dragFrom(const Offset(333.1, 42), const Offset(-276.2, 0));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tapped.last, 0);
    expect(tester.takeException(), isNull);

    // The supplied settled logic stops the ticker: after the lens
    // settles, no further frame is scheduled.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  livePerformanceTests();
}

void livePerformanceTests() {
  test('render governor drops on slow frames and recovers on fast ones', () {
    final governor = SpringLiveRenderGovernor();
    expect(governor.scale, 1.2);

    for (var i = 0; i < 240; i++) {
      governor.observeFrame(0.030);
    }
    expect(governor.scale, SpringLiveRenderGovernor.minScale);

    for (var i = 0; i < 600; i++) {
      governor.observeFrame(0.008);
    }
    expect(governor.scale, greaterThan(1.2));
    expect(governor.scale, lessThanOrEqualTo(SpringLiveRenderGovernor.maxScale));
  });

  testWidgets('visibility gate runs only the most visible scene',
      (tester) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = ScrollController();
    final active = <String, bool>{};

    Widget scene(String name) {
      return SpringLiveVisibilityGate(
        onActiveChanged: (value) => active[name] = value,
        child: SizedBox(height: 560, child: Text(name)),
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            controller: controller,
            children: [scene('chai'), scene('tide')],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(active['chai'], isTrue);
    expect(active['tide'], isNot(isTrue));

    controller.jumpTo(560);
    await tester.pump();
    await tester.pump();

    expect(active['tide'], isTrue);
    expect(active['chai'], isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}
