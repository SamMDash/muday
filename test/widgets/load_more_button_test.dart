import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/home/presentation/widgets/buttons/load_more_button.dart';

void main() {
  testWidgets('LoadMoreButton shows text and triggers callback', (
    WidgetTester tester,
  ) async {
    var called = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoadMoreButton(
            isLoading: false,
            onPressed: () => called = true,
          ),
        ),
      ),
    );

    expect(find.text('Load more'), findsOneWidget);
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();

    expect(called, isTrue);
  });

  testWidgets('LoadMoreButton shows progress indicator when loading', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: LoadMoreButton(isLoading: true, onPressed: () {})),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
