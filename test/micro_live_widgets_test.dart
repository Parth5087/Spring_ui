import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spring_ui/spring_ui.dart';

void main() {
  for (final style in SpringLiveWidgetStyle.values) {
    testWidgets('SpringLiveWidget $style renders and replays',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SpringLiveWidget(style: style)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SpringLiveWidget), findsOneWidget);
      await tester.tap(find.byType(SpringLiveWidget));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  }
}
