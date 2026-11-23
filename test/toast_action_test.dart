import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zentoast/zentoast.dart';

void main() {
  test('actions default to empty and are copied into an immutable list', () {
    final withoutActions = Toast(builder: (_) => const Text('Plain'));
    expect(withoutActions.actions, isEmpty);

    final actions = [ToastAction(label: 'Open', onPressed: () {})];
    final toast = Toast(builder: (_) => const Text('Toast'), actions: actions);
    actions.clear();

    expect(toast.actions.single.label, 'Open');
    expect(() => toast.actions.clear(), throwsUnsupportedError);
  });

  testWidgets('custom buttons invoke their own callbacks and can dismiss', (
    tester,
  ) async {
    var opened = 0;
    var replied = 0;
    late Toast toast;
    late ToastProvider provider;

    await tester.pumpWidget(
      MaterialApp(
        home: ToastProvider.create(
          child: Builder(
            builder: (context) {
              provider = ToastProvider.of(context);
              toast = Toast(
                actions: [
                  ToastAction(label: 'Open', onPressed: () => opened++),
                  ToastAction(
                    label: 'Reply',
                    onPressed: () {
                      replied++;
                      toast.hide(context);
                    },
                  ),
                ],
                builder: (toast) => Material(
                  child: Row(
                    children: [
                      for (final action in toast.actions)
                        TextButton(
                          onPressed: action.onPressed,
                          child: Text(action.label),
                        ),
                    ],
                  ),
                ),
              );
              return Scaffold(
                body: Stack(
                  children: [
                    ElevatedButton(
                      onPressed: () => toast.show(context),
                      child: const Text('Show'),
                    ),
                    const ToastViewer(delay: null),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Reply'), findsOneWidget);

    await tester.tap(find.text('Open'));
    await tester.pump();
    expect(opened, 1);
    expect(replied, 0);
    expect(provider.data.length, 1);

    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(replied, 1);
    expect(provider.data, isEmpty);
    expect(find.text('Reply'), findsNothing);
  });

  testWidgets('new toast actions are hit-testable after the entrance interval', (
    tester,
  ) async {
    var opened = 0;
    late ToastProvider provider;
    final toast = Toast(
      builder: (_) => Material(
        child: TextButton(
          onPressed: () => opened++,
          child: const Text('Open'),
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ToastProvider.create(
          child: Builder(
            builder: (context) {
              provider = ToastProvider.of(context);
              return const Scaffold(
                body: Stack(
                  children: [Positioned.fill(child: ToastViewer(delay: null))],
                ),
              );
            },
          ),
        ),
      ),
    );
    provider.show(toast);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Open').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Open'));
    expect(opened, 1);
  });

  testWidgets('action buttons support keyboard and button semantics', (
    tester,
  ) async {
    var activations = 0;
    final semantics = tester.ensureSemantics();
    final toast = Toast(
      actions: [ToastAction(label: 'Open', onPressed: () => activations++)],
      builder: (toast) => Material(
        child: TextButton(
          autofocus: true,
          onPressed: toast.actions.single.onPressed,
          child: Text(toast.actions.single.label),
        ),
      ),
    );

    await tester.pumpWidget(MaterialApp(home: toast.builder(toast)));
    await tester.pump();
    expect(
      tester.getSemantics(find.byType(TextButton)),
      matchesSemantics(
        label: 'Open',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        isFocused: true,
        hasFocusAction: true,
        hasTapAction: true,
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(activations, 1);
    semantics.dispose();
  });
}
