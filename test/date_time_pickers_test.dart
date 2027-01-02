import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spring_ui/spring_ui.dart';

/// Date & Time Pickers audit tests: every one of the 29 demos renders
/// without overflow/exception at phone and narrow widths in both
/// themes, and the key interactions emit the value they show.
Widget _host(Widget child, {bool dark = false, double width = 358}) {
  return MaterialApp(
    theme: ThemeData(
      brightness: dark ? Brightness.dark : Brightness.light,
    ),
    home: Scaffold(
      body: SingleChildScrollView(
        child: Center(child: SizedBox(width: width, child: child)),
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget child,
    {bool dark = false, double width = 358}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_host(child, dark: dark, width: width));
  // Let entrance animations run; never pumpAndSettle (the clock dial
  // second hand repeats forever by design).
  await tester.pump(const Duration(milliseconds: 900));
  expect(tester.takeException(), isNull);
}

void main() {
  group('every style renders clean', () {
    for (final style in SpringDateTimeStyle.values) {
      testWidgets('$style light + dark + narrow', (tester) async {
        await _pump(
          tester,
          SpringDateTimePicker(style: style, onChanged: (_) {}),
        );
        await _pump(
          tester,
          SpringDateTimePicker(style: style, onChanged: (_) {}),
          dark: true,
        );
        await _pump(
          tester,
          SpringDateTimePicker(style: style, onChanged: (_) {}),
          width: 288,
        );
      });
    }

    testWidgets('LiquidGlassCalendar + SchedulePicker render clean',
        (tester) async {
      await _pump(tester, const LiquidGlassCalendar());
      await _pump(tester, const LiquidGlassCalendar(), dark: true);
      await _pump(tester, const LiquidGlassCalendar(), width: 288);
      await _pump(tester, const SchedulePicker());
      await _pump(tester, const SchedulePicker(), dark: true);
      await _pump(tester, const SchedulePicker(), width: 288);
    });

    testWidgets('color override renders clean', (tester) async {
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.capsuleMorph,
          color: Colors.teal,
          onChanged: (_) {},
        ),
      );
    });
  });

  group('interactions emit what they show', () {
    testWidgets('range tap-tap picks start then end', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.rangeGlass,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.text('20'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Pick end date'), findsOneWidget);
      await tester.tap(find.text('25'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(picked?.day, 25);
      expect(find.text('5 nights'), findsOneWidget);
    });

    testWidgets('slot grid emits the tapped slot time', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.slotGrid,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.text('14:30'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(picked?.hour, 14);
      expect(picked?.minute, 30);
    });

    testWidgets('full slot cannot be picked', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.slotGrid,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.text('09:30')); // full slot
      await tester.pump(const Duration(milliseconds: 400));
      expect(picked, isNull);
    });

    testWidgets('week strip shows real weekdays (Dec 10 2026 = Thu)',
        (tester) async {
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.weekStrip,
          onChanged: (_) {},
        ),
      );
      expect(find.text('Thu'), findsWidgets);
      expect(find.text('10'), findsOneWidget);
    });

    testWidgets('arch week shows real weekdays (Dec 21 2026 = Mon)',
        (tester) async {
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.archWeek,
          onChanged: (_) {},
        ),
      );
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('21'), findsOneWidget);
    });

    testWidgets('schedule shows real weekdays (Dec 22 2026 = Tue)',
        (tester) async {
      await _pump(tester, const SchedulePicker());
      expect(find.text('Tue'), findsOneWidget);
      expect(find.text('22'), findsOneWidget);
    });

    testWidgets('capsule opens, picks a day, Done closes', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.capsuleMorph,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.text('16 December 2026'));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.tap(find.text('31'));
      await tester.pump(const Duration(milliseconds: 400));
      // Dec 31 must emit Dec 31, not clamp to the 28th.
      expect(picked?.day, 31);
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.takeException(), isNull);
    });

    testWidgets('tear-off picks a day then tears to January',
        (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.tearOff,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.text('20').first);
      await tester.pump(const Duration(milliseconds: 400));
      expect(picked?.month, 12);
      expect(picked?.day, 20);
      await tester.tap(find.text('Tear off page'));
      await tester.pump(const Duration(milliseconds: 1100));
      expect(picked?.month, 1);
      expect(picked?.day, 20);
      expect(find.text('January'), findsWidgets);
    });

    testWidgets('sundial tap near dusk emits evening time',
        (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.sundial,
          onChanged: (d) => picked = d,
        ),
      );
      final rect = tester.getRect(find.byType(SpringDateTimePicker));
      await tester.tapAt(
          Offset(rect.right - 52, rect.top + 150));
      await tester.pump(const Duration(milliseconds: 800));
      expect(picked, isNotNull);
      expect(picked!.hour, greaterThanOrEqualTo(15));
      // Quick chip glides the sun to 6 PM and emits 18:00.
      await tester.tap(find.text('6 PM'));
      await tester.pump(const Duration(milliseconds: 800));
      expect(picked!.hour, 18);
      expect(picked!.minute, 0);
      expect(find.textContaining('Sunset'), findsOneWidget);
    });

    testWidgets('spiral flip turns to January', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.spiralFlip,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.text('Flip page'));
      await tester.pump(const Duration(milliseconds: 1300));
      expect(picked?.month, 1);
      expect(find.text('January'), findsWidgets);
    });

    testWidgets('orbit tap flies the day to the front', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.orbitDate,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.text('20'));
      await tester.pump(const Duration(milliseconds: 800));
      expect(picked?.month, 12);
      expect(picked?.day, 20);
    });

    testWidgets('origami unfolds then picks a day', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.origamiMonth,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.text('Unfold month'));
      await tester.pump(const Duration(milliseconds: 1300));
      // The four panels are slices of ONE month grid: day 31 sits
      // far below day 1 (the old slice alignment repeated the
      // weekday header and first week in every panel).
      expect(
        tester.getCenter(find.text('31').at(3)).dy,
        greaterThan(tester.getCenter(find.text('1').at(0)).dy + 150),
      );
      await tester.tap(find.text('20').at(2));
      await tester.pump(const Duration(milliseconds: 400));
      expect(picked?.month, 12);
      expect(picked?.day, 20);
    });

    testWidgets('water clock chip fills to 6 PM', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.waterClock,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.text('6 PM'));
      await tester.pump(const Duration(milliseconds: 800));
      expect(picked?.hour, 18);
      expect(picked?.minute, 0);
      expect(find.textContaining('Evening full'), findsOneWidget);
    });

    testWidgets('flip clock +15 steps and emits', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.flipClock,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.text('+15 min'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(picked?.hour, 10);
      expect(picked?.minute, 45);
    });

    testWidgets('odometer +15 emits end time', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.odometer,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.text('+15'));
      await tester.pump(const Duration(milliseconds: 700));
      // 10:30 + 90 + 15 = 12:15.
      expect(picked?.hour, 12);
      expect(picked?.minute, 15);
    });

    testWidgets('alarm repeat toggle emits', (tester) async {
      var calls = 0;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.alarmRepeat,
          onChanged: (_) => calls++,
        ),
      );
      await tester.tap(find.text('S').first);
      await tester.pump(const Duration(milliseconds: 500));
      expect(calls, 1);
    });

    testWidgets('calendar slide anchors on the finger-down date',
        (tester) async {
      DateTime? start;
      DateTime? end;
      await _pump(
        tester,
        LiquidGlassCalendar(
          onRangeChanged: (s, e) {
            start = s;
            end = e;
          },
        ),
      );
      // Press near the right edge of the 10 cell, then slide two cells
      // right. The drag recogniser only fires after touch slop, by
      // which point the finger is over the 11 cell — the range must
      // still start on the 10 the finger first touched.
      final centre = tester.getCenter(find.text('10'));
      final gesture =
          await tester.startGesture(centre + const Offset(20, 0));
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(62, 0));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(start?.day, 10);
      expect(end?.day, 12);
      expect(tester.takeException(), isNull);
    });


    testWidgets('page curl arrow flips Dec to Jan and emits January',
        (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.pageCurl,
          onChanged: (d) => picked = d,
        ),
      );
      expect(find.text('December 2026'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      // Mid-flip both month pages exist: the turning December sheet
      // over the January page underneath.
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('January 2026'), findsOneWidget);
      expect(find.text('31'), findsWidgets);
      await tester.pump(const Duration(milliseconds: 700));
      expect(picked?.month, 1);
      expect(find.text('Drag the page to flip · 16 Jan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('page curl drag flips, short drag falls back',
        (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.pageCurl,
          onChanged: (d) => picked = d,
        ),
      );
      // Short slow drag on the page: it starts to turn, then falls
      // back to December without emitting.
      var gesture =
          await tester.startGesture(tester.getCenter(find.text('20')));
      for (var i = 0; i < 3; i++) {
        await gesture.moveBy(const Offset(-20, 0));
        await tester.pump(const Duration(milliseconds: 150));
      }
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('December 2026'), findsOneWidget);
      expect(picked, isNull);
      // Long drag across the page commits the flip to January.
      gesture =
          await tester.startGesture(tester.getCenter(find.text('20')));
      for (var i = 0; i < 4; i++) {
        await gesture.moveBy(const Offset(-70, 0));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('January 2026'), findsOneWidget);
      expect(picked?.month, 1);
      expect(tester.takeException(), isNull);
    });



    testWidgets('cylinder drum drag snaps and emits', (tester) async {
      DateTime? picked;
      await _pump(tester, SpringDateTimePicker(style: SpringDateTimeStyle.cylinderDrum, onChanged: (d) => picked = d));
      await tester.drag(find.text('16'), const Offset(0, -120));
      await tester.pump(const Duration(milliseconds: 800));
      expect(picked, isNotNull);
      expect(picked!.day, greaterThan(16));
      expect(tester.takeException(), isNull);
    });

    testWidgets('timeline drag snaps to quarter hour off busy', (tester) async {
      DateTime? picked;
      await _pump(tester, SpringDateTimePicker(style: SpringDateTimeStyle.dragTimeline, onChanged: (d) => picked = d));
      await tester.drag(find.textContaining('Booked'), const Offset(0, 140));
      await tester.pump(const Duration(milliseconds: 700));
      expect(picked, isNotNull);
      expect(picked!.minute % 15, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ruler and sky drags emit snapped times', (tester) async {
      DateTime? picked;
      await _pump(tester, SpringDateTimePicker(style: SpringDateTimeStyle.rulerDial, onChanged: (d) => picked = d));
      await tester.drag(find.byType(CustomPaint).first, const Offset(-120, 0));
      await tester.pump(const Duration(milliseconds: 800));
      expect(picked, isNotNull);
      expect(picked!.minute % 5, 0);
      await _pump(tester, SpringDateTimePicker(style: SpringDateTimeStyle.skyArc, onChanged: (d) => picked = d));
      await tester.drag(find.byType(CustomPaint).last, const Offset(120, 0));
      await tester.pump(const Duration(milliseconds: 800));
      expect(picked!.minute % 5, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hour minute tap morphs to minutes', (tester) async {
      DateTime? picked;
      await _pump(tester, SpringDateTimePicker(style: SpringDateTimeStyle.hourMinuteMorph, onChanged: (d) => picked = d));
      expect(find.text('Pick hour'), findsOneWidget);
      await tester.tap(find.text('10'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Pick minutes'), findsOneWidget);
      // Turning minutes from 30 to 00 carries 10:30 to 11:00; the
      // hour hand creeps one notch while minute hand half-turns.
      await tester.tap(find.text('00'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(picked!.hour, 11);
      expect(picked!.minute, 0);
      expect(find.text('Turn minutes · hour hand creeps slowly'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('flip and odometer repeated steps stay clean', (tester) async {
      await _pump(tester, SpringDateTimePicker(style: SpringDateTimeStyle.flipClock, onChanged: (_) {}));
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text('+15 min'));
        await tester.pump(const Duration(milliseconds: 650));
      }
      expect(find.text('11:30 AM'), findsWidgets);
      await _pump(tester, SpringDateTimePicker(style: SpringDateTimeStyle.odometer, onChanged: (_) {}));
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text('+15'));
        await tester.pump(const Duration(milliseconds: 650));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('range label rolls per token',
        (tester) async {
      await _pump(
        tester,
        SpringDateTimePicker(
            style: SpringDateTimeStyle.rangeGlass, onChanged: (_) {}),
      );
      expect(find.text('nights'), findsOneWidget);
      await tester.tap(find.text('1'));
      await tester.pump(const Duration(milliseconds: 170));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Pick'), findsOneWidget);
      expect(find.text('nights'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('clock dial selects hour then minute on the dial',
        (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
            style: SpringDateTimeStyle.clockDial,
            onChanged: (d) => picked = d),
      );
      expect(find.text('Hour'), findsOneWidget);
      expect(find.text('Minute'), findsOneWidget);
      await tester.tap(find.text('3'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(picked?.hour, 3);
      await tester.tap(find.text('Minute'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('12'));
      await tester.pump(const Duration(milliseconds: 400));
      // Minute hand carries the hour: 3:30 + 30 min = 4:00.
      expect(picked?.hour, 4);
      expect(picked?.minute, 0);
      expect(tester.takeException(), isNull);
    });


    testWidgets('calendar Done collapses and reopens', (tester) async {
      await _pump(tester, const LiquidGlassCalendar());
      await tester.tap(find.text('Done'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.textContaining('days'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
    testWidgets('rolling text rolls per digit, timeline durations custom',
        (tester) async {
      await _pump(tester, const SpringRollingText('2024'));
      await tester.pumpWidget(_host(const SpringRollingText('2025')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('5'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.dragTimeline,
          durations: const [0.5, 3],
          onChanged: (_) {},
        ),
      );
      expect(find.text('0.5h'), findsOneWidget);
      expect(find.text('3h'), findsOneWidget);
    });
    testWidgets('timeline block at latest start stays above chips',
        (tester) async {
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.dragTimeline,
          onChanged: (_) {},
        ),
      );
      await tester.tap(find.text('0.5h'));
      await tester.pump(const Duration(milliseconds: 400));
      final booked = find.textContaining('Booked');
      await tester.drag(booked, const Offset(0, 600));
      await tester.pump(const Duration(milliseconds: 600));
      final blockBottom = tester.getBottomLeft(booked).dy;
      final chipTop = tester.getTopLeft(find.text('0.5h')).dy;
      expect(blockBottom, lessThan(chipTop));
      expect(tester.takeException(), isNull);
    });

    testWidgets('timeline duration chip emits synced booking',
        (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.dragTimeline,
          durations: const [13, -1, 2, 2],
          onChanged: (d) => picked = d,
        ),
      );
      expect(find.text('2h'), findsOneWidget);
      await tester.tap(find.text('2h'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(picked?.hour, 9);
      expect(picked?.minute, 30);
      expect(tester.takeException(), isNull);
    });

    testWidgets('schedule picker emits day and slot', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SchedulePicker(onChanged: (d) => picked = d),
      );
      await tester.tap(find.text('27'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('3:15 PM'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(picked, DateTime(2026, 12, 27, 15, 15));
    });

    testWidgets('page curl Dec to Jan emits next year', (tester) async {
      DateTime? picked;
      await _pump(
        tester,
        SpringDateTimePicker(
          style: SpringDateTimeStyle.pageCurl,
          onChanged: (d) => picked = d,
        ),
      );
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pump(const Duration(milliseconds: 1300));
      expect(picked?.year, 2027);
      expect(picked?.month, 1);
      expect(find.textContaining('2027'), findsWidgets);
    });

  });
}
