import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:example/main.dart';
import 'package:zentoast/zentoast.dart';

void main() {
  testWidgets('Example app renders and shows a toast', (tester) async {
    await tester.pumpWidget(ToastProvider.create(child: const MyApp()));

    expect(find.text('Sonner'), findsOneWidget);
    expect(find.text('Brutalist'), findsOneWidget);
    expect(find.text('Card'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Information'));
    await tester.pump();

    expect(find.text('Heads up! Something to be aware of.'), findsOneWidget);
  });
}
