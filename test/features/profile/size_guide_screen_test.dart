import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/features/profile/presentation/screens/size_guide_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SizeGuideScreen displays gender selector and switches views', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SizeGuideScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify initial female selection
    expect(find.text("Women's Fit"), findsOneWidget);
    expect(find.text("Men's Fit"), findsOneWidget);
    expect(find.text("Women's Size Guide Chart"), findsOneWidget);
    expect(find.text("Women's Measurement Values"), findsOneWidget);
    expect(find.text('Bust'), findsOneWidget);
    expect(find.text('Dress / Kemis Length'), findsOneWidget);

    // Tap Men's Fit
    await tester.tap(find.text("Men's Fit"));
    await tester.pumpAndSettle();

    // Verify men's elements are now shown
    expect(find.text("Men's Size Guide Chart"), findsOneWidget);
    expect(find.text("Men's Measurement Values"), findsOneWidget);
    expect(find.text('Chest'), findsOneWidget);
    expect(find.text('Pants / Trouser Length'), findsOneWidget);

    // Verify unit toggle
    expect(find.text('cm'), findsWidgets);
    expect(find.text('in'), findsWidgets);
  });
}
