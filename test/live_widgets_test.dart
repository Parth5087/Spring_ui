import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spring_ui/spring_ui.dart';
import 'package:spring_ui/src/live/live_scene_shell.dart';

void main() {
  test('Glass Navigation tops Navigation Bars, example total 387 demos',
      () {
    final example = File('example/lib/main.dart').readAsStringSync();
    final demoCount = RegExp(r"_Demo\('").allMatches(example).length;

    expect(demoCount, 387);
    expect(example, contains("name: 'Navigation Bars'"));
    expect(example, contains("_Demo('Glass Navigation'"));
    expect(example, contains("'Glass Navigation':"));
    // Glass Navigation is demo 01: it comes before the previous first
    // demo, which shifts to 02.
    expect(
      example.indexOf("_Demo('Glass Navigation'"),
      lessThan(example.indexOf("_Demo('Liquid Glass Nav Bar'")),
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

    for (final shader in ['nav.frag', 'chai.frag', 'tide.frag', 'lotus.frag']) {
      expect(pubspec, contains('- shaders/$shader'));
      expect(File('shaders/$shader').existsSync(), isTrue);
    }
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

  testWidgets('Glass Navigation builds with caption or fallback',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SpringGlassNavigation(height: 720),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.byType(SpringGlassNavigation), findsOneWidget);
    expect(tester.takeException(), isNull);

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
