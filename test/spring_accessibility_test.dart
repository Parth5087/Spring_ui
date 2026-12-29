import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spring_ui/spring_ui.dart';

/// Accessibility primitives: semantics, keyboard focus/activation,
/// arrow-key adjustment, minimum touch targets and decorative
/// exclusion. Behaviour assertions only; no golden files (pixel
/// goldens for animated glass/spring surfaces would be brittle
/// across Flutter versions and devices, and none exist yet).
void main() {
  Widget host(Widget child) {
    return MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('SpringAccessibleButton semantics', () {
    testWidgets('labelled button is one enabled, focusable button node',
        (tester) async {
      final handle = tester.ensureSemantics();
      addTearDown(handle.dispose);
      await tester.pumpWidget(
        host(
          SpringAccessibleButton(
            label: 'Save changes',
            onPressed: () {},
            child: const Icon(Icons.check),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Save changes')),
        matchesSemantics(
          label: 'Save changes',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
        ),
      );
    });

    testWidgets('null onPressed announces a disabled button',
        (tester) async {
      final handle = tester.ensureSemantics();
      addTearDown(handle.dispose);
      await tester.pumpWidget(
        host(
          const SpringAccessibleButton(
            label: 'Unavailable',
            onPressed: null,
            child: Text('Unavailable'),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Unavailable')),
        matchesSemantics(
          label: 'Unavailable',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
    });

    testWidgets('label replaces child semantics (announced once)',
        (tester) async {
      final handle = tester.ensureSemantics();
      addTearDown(handle.dispose);
      await tester.pumpWidget(
        host(
          SpringAccessibleButton(
            label: 'Outer label',
            onPressed: () {},
            child: const Text('Inner text'),
          ),
        ),
      );
      expect(find.bySemanticsLabel('Outer label'), findsOneWidget);
      expect(find.bySemanticsLabel('Inner text'), findsNothing);
    });

    testWidgets('screen-reader tap action activates the button',
        (tester) async {
      final handle = tester.ensureSemantics();
      addTearDown(handle.dispose);
      var presses = 0;
      await tester.pumpWidget(
        host(
          SpringAccessibleButton(
            label: 'Activate me',
            onPressed: () => presses++,
            child: const Text('Activate me'),
          ),
        ),
      );
      tester.semantics.tap(find.bySemanticsLabel('Activate me'));
      await tester.pump();
      expect(presses, 1);
    });
  });

  group('SpringAccessibleButton input', () {
    testWidgets('tap activates; touch target is at least 48x48',
        (tester) async {
      var presses = 0;
      await tester.pumpWidget(
        host(
          SpringAccessibleButton(
            label: 'Small visual',
            onPressed: () => presses++,
            child: const SizedBox(width: 20, height: 20),
          ),
        ),
      );
      final size = tester.getSize(find.byType(SpringAccessibleButton));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      // Tap near the corner of the grown target, outside the
      // 20px visual, still activates.
      final rect = tester.getRect(find.byType(SpringAccessibleButton));
      await tester.tapAt(rect.topLeft + const Offset(4, 4));
      expect(presses, 1);
    });

    testWidgets('custom minSize grows the target further',
        (tester) async {
      await tester.pumpWidget(
        host(
          SpringAccessibleButton(
            label: 'Big target',
            minSize: 72,
            onPressed: () {},
            child: const SizedBox(width: 24, height: 24),
          ),
        ),
      );
      final size = tester.getSize(find.byType(SpringAccessibleButton));
      expect(size.width, greaterThanOrEqualTo(72));
      expect(size.height, greaterThanOrEqualTo(72));
    });

    testWidgets('Enter and Space activate when focused',
        (tester) async {
      var presses = 0;
      await tester.pumpWidget(
        host(
          SpringAccessibleButton(
            label: 'Keyboard button',
            autofocus: true,
            onPressed: () => presses++,
            child: const Text('Keyboard button'),
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(presses, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(presses, 2);
    });

    testWidgets('disabled button takes no focus and ignores Enter',
        (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        host(
          SpringAccessibleButton(
            label: 'Disabled',
            autofocus: true,
            focusNode: node,
            onPressed: null,
            child: const Text('Disabled'),
          ),
        ),
      );
      await tester.pump();
      expect(node.hasFocus, isFalse);
      // No crash and no activation path when keys are sent.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('focus node reports focus for the visible ring',
        (tester) async {
      final handle = tester.ensureSemantics();
      addTearDown(handle.dispose);
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        host(
          SpringAccessibleButton(
            label: 'Focusable',
            autofocus: true,
            focusNode: node,
            onPressed: () {},
            child: const Text('Focusable'),
          ),
        ),
      );
      await tester.pump();
      expect(node.hasFocus, isTrue);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Focusable')),
        matchesSemantics(
          label: 'Focusable',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          isFocused: true,
          hasTapAction: true,
        ),
      );
    });
  });

  group('SpringFocusable keyboard adjustment', () {
    testWidgets('arrows increase/decrease, Enter activates',
        (tester) async {
      var value = 5;
      var activations = 0;
      await tester.pumpWidget(
        host(
          SpringFocusable(
            label: 'Quantity',
            autofocus: true,
            onActivate: () => activations++,
            onIncrease: () => value++,
            onDecrease: () => value--,
            child: const SizedBox(width: 80, height: 48),
          ),
        ),
      );
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      expect(value, 7);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      expect(value, 5);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(activations, 1);
    });

    testWidgets('PageUp/PageDown adjust by the same callbacks',
        (tester) async {
      var value = 0;
      await tester.pumpWidget(
        host(
          SpringFocusable(
            label: 'Pager',
            autofocus: true,
            onIncrease: () => value += 10,
            onDecrease: () => value -= 10,
            child: const SizedBox(width: 80, height: 48),
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      expect(value, 10);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      expect(value, 0);
    });

    testWidgets('semantics increase/decrease actions adjust value',
        (tester) async {
      final handle = tester.ensureSemantics();
      addTearDown(handle.dispose);
      var value = 1;
      await tester.pumpWidget(
        host(
          SpringFocusable(
            label: 'Stepper',
            onIncrease: () => value++,
            onDecrease: () => value--,
            child: const SizedBox(width: 80, height: 48),
          ),
        ),
      );
      final finder = find.bySemanticsLabel('Stepper');
      tester.semantics.performAction(finder, SemanticsAction.increase);
      await tester.pump();
      expect(value, 2);
      tester.semantics.performAction(finder, SemanticsAction.decrease);
      await tester.pump();
      expect(value, 1);
      expect(
        tester.getSemantics(finder),
        matchesSemantics(
          label: 'Stepper',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
    });

    testWidgets('disabled focusable ignores keys and cannot focus',
        (tester) async {
      var calls = 0;
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        host(
          SpringFocusable(
            label: 'Locked',
            enabled: false,
            autofocus: true,
            focusNode: node,
            onActivate: () => calls++,
            onIncrease: () => calls++,
            child: const SizedBox(width: 80, height: 48),
          ),
        ),
      );
      await tester.pump();
      expect(node.hasFocus, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(calls, 0);
    });

    testWidgets('without a label, child semantics are merged in',
        (tester) async {
      final handle = tester.ensureSemantics();
      addTearDown(handle.dispose);
      await tester.pumpWidget(
        host(
          SpringFocusable(
            onActivate: () {},
            child: const Text('Merged child label'),
          ),
        ),
      );
      expect(
        find.bySemanticsLabel('Merged child label'),
        findsOneWidget,
      );
    });

    testWidgets('Tab moves focus between two accessible buttons',
        (tester) async {
      final first = FocusNode();
      final second = FocusNode();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SpringAccessibleButton(
                  label: 'First',
                  autofocus: true,
                  focusNode: first,
                  onPressed: () {},
                  child: const Text('First'),
                ),
                SpringAccessibleButton(
                  label: 'Second',
                  focusNode: second,
                  onPressed: () {},
                  child: const Text('Second'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(first.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(second.hasFocus, isTrue);
      expect(first.hasFocus, isFalse);
    });
  });

  group('SpringTouchTarget', () {
    testWidgets('small child gets a 48x48 target, visual unchanged',
        (tester) async {
      await tester.pumpWidget(
        host(
          const SpringTouchTarget(
            child: SizedBox(
              key: ValueKey('visual'),
              width: 20,
              height: 20,
            ),
          ),
        ),
      );
      final target = tester.getSize(find.byType(SpringTouchTarget));
      final visual = tester.getSize(find.byKey(const ValueKey('visual')));
      expect(target.width, 48);
      expect(target.height, 48);
      expect(visual, const Size(20, 20));
      // Centred by default.
      expect(
        tester.getCenter(find.byKey(const ValueKey('visual'))),
        tester.getCenter(find.byType(SpringTouchTarget)),
      );
    });

    testWidgets('larger child keeps its own size', (tester) async {
      await tester.pumpWidget(
        host(
          const SpringTouchTarget(
            child: SizedBox(width: 120, height: 60),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(SpringTouchTarget)),
        const Size(120, 60),
      );
    });

    testWidgets('alignment positions the child inside the target',
        (tester) async {
      await tester.pumpWidget(
        host(
          const SpringTouchTarget(
            minSize: 80,
            alignment: Alignment.topLeft,
            child: SizedBox(
              key: ValueKey('visual'),
              width: 20,
              height: 20,
            ),
          ),
        ),
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('visual'))),
        tester.getTopLeft(find.byType(SpringTouchTarget)),
      );
    });
  });

  group('SpringDecorative', () {
    testWidgets('decorative subtree is hidden from semantics',
        (tester) async {
      final handle = tester.ensureSemantics();
      addTearDown(handle.dispose);
      await tester.pumpWidget(
        host(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SpringDecorative(child: Text('Decorative artwork')),
              Text('Real content'),
            ],
          ),
        ),
      );
      expect(find.text('Decorative artwork'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Decorative artwork'),
        findsNothing,
      );
      expect(find.bySemanticsLabel('Real content'), findsOneWidget);
    });

    testWidgets('decorative icon beside a labelled button is silent',
        (tester) async {
      final handle = tester.ensureSemantics();
      addTearDown(handle.dispose);
      await tester.pumpWidget(
        host(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SpringDecorative(child: Icon(Icons.star)),
              SpringAccessibleButton(
                label: 'Rate this trip',
                onPressed: () {},
                child: const Text('Rate'),
              ),
            ],
          ),
        ),
      );
      expect(find.byIcon(Icons.star), findsOneWidget);
      expect(
        find.bySemanticsLabel('Rate this trip'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
