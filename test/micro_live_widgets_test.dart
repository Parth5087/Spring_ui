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
      // Coding only: the scene is custom-painted, with no image
      // widget or asset anywhere in the card.
      expect(find.byType(CustomPaint), findsWidgets);
      expect(find.byType(Image), findsNothing);
      await tester.tap(find.byType(SpringLiveWidget));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  }
}
