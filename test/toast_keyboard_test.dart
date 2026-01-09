import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zentoast/zentoast.dart';

void main() {
  group('ToastViewer Keyboard Padding', () {
    testWidgets('should add bottom padding when keyboard appears for bottom-aligned toasts', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ToastProvider.create(
            child: Builder(
              builder: (context) {
                return Scaffold(
                  body: Stack(
                    children: [
                      const SafeArea(
                        child: ToastViewer(alignment: Alignment.bottomRight),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      // Initial state: no keyboard
      final alignFinder = find.byWidgetPredicate(
        (widget) => widget is Align && widget.alignment == Alignment.bottomRight
      );
      final paddingFinder = find.descendant(
        of: alignFinder,
        matching: find.byType(Padding)
      );

      expect(paddingFinder, findsOneWidget);
      Padding paddingWidget = tester.widget(paddingFinder);
      // Default padding is 12 (ToastTheme.kDefault.viewerPadding)
      // vertical = 12 top + 12 bottom = 24
      expect(paddingWidget.padding.vertical, equals(24.0));

      // Simulate keyboard opening (bottom inset = 300)
      tester.view.viewInsets = const FakeViewPadding(bottom: 300, left: 0, right: 0, top: 0);
      await tester.pump();

      // Check padding again
      paddingWidget = tester.widget(paddingFinder);

      // We expect 12 top + 12 bottom + 300 keyboard = 324
      expect(paddingWidget.padding.vertical, equals(324.0));
    });

    testWidgets('should NOT add bottom padding for top-aligned toasts', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ToastProvider.create(
            child: Builder(
              builder: (context) {
                return Scaffold(
                  body: Stack(
                    children: [
                      const SafeArea(
                        child: ToastViewer(alignment: Alignment.topRight),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      final alignFinder = find.byWidgetPredicate(
        (widget) => widget is Align && widget.alignment == Alignment.topRight
      );
      final paddingFinder = find.descendant(
        of: alignFinder,
        matching: find.byType(Padding)
      );

      expect(paddingFinder, findsOneWidget);
      Padding paddingWidget = tester.widget(paddingFinder);
      expect(paddingWidget.padding.vertical, equals(24.0));

      // Simulate keyboard opening
      tester.view.viewInsets = const FakeViewPadding(bottom: 300, left: 0, right: 0, top: 0);
      await tester.pump();

      paddingWidget = tester.widget(paddingFinder);
      // Should remain same
      expect(paddingWidget.padding.vertical, equals(24.0));
    });
  });
}
