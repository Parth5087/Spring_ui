import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spring_ui/spring_ui.dart';

void main() {
  test('Live Widgets category brings the example total to 386 demos', () {
    final example = File('example/lib/main.dart').readAsStringSync();
    final demoCount = RegExp(r"_Demo\('").allMatches(example).length;

    expect(demoCount, 386);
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

    for (final shader in ['chai.frag', 'tide.frag', 'lotus.frag']) {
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
}
