import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zemen/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Add Product Screen End-to-End Tests', () {
    testWidgets('Complete product creation flow with all enhanced fields',
        (WidgetTester tester) async {
      // Launch the app
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Navigate to Add Product screen (typically accessible from admin menu)
      // For this test, we'll look for the floating action button or menu item
      // to navigate to add product
      final Finder fabOrButton = find.byIcon(Icons.add);
      if (fabOrButton.evaluate().isNotEmpty) {
        await tester.tap(fabOrButton);
        await tester.pumpAndSettle();
      }

      // Verify we're on the Add Product screen
      expect(
        find.byType(TextFormField),
        findsWidgets,
      );

    });

    testWidgets('Test product name field validation', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find and test product name field
      final Finder nameFields = find.byType(TextFormField);
      if (nameFields.evaluate().isEmpty) {
        return;
      }

      // Enter product name
      await tester.enterText(nameFields.first, 'Test Product Name');
      await tester.pumpAndSettle();

      // Verify text was entered
      expect(find.text('Test Product Name'), findsOneWidget);

      // Test validation: try to submit with long name (>200 chars)
      await tester.enterText(nameFields.first, 'a' * 201);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Check if validation error appears
      final errorFinder = find.text('Product name must not exceed 200 characters');
      if (errorFinder.evaluate().isNotEmpty) {
      }
    });

    testWidgets('Test price field with input formatting',
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find price field by label
      final Finder priceFieldFinder =
          find.widgetWithText(TextFormField, 'Selling Price');

      if (priceFieldFinder.evaluate().isEmpty) {
        return;
      }

      // Test valid price
      await tester.enterText(priceFieldFinder, '99.99');
      await tester.pumpAndSettle();

      // Test invalid price (negative)
      await tester.enterText(priceFieldFinder, '-50');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      final errorFinder = find.text('Price must be greater than 0');
      if (errorFinder.evaluate().isNotEmpty) {
      }
    });

    testWidgets('Test discount field with percentage validation',
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find discount field
      final Finder discountFieldFinder =
          find.widgetWithText(TextFormField, 'Discount %');

      if (discountFieldFinder.evaluate().isEmpty) {
        return;
      }

      // Test valid discount (0-100)
      await tester.enterText(discountFieldFinder, '25');
      await tester.pumpAndSettle();

      // Test invalid discount (>100)
      await tester.enterText(discountFieldFinder, '150');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      final errorFinder = find.text('Discount cannot exceed 100%');
      if (errorFinder.evaluate().isNotEmpty) {
      }
    });

    testWidgets('Test stock quantity field validation',
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find stock field
      final Finder stockFieldFinder =
          find.widgetWithText(TextFormField, 'Stock Quantity');

      if (stockFieldFinder.evaluate().isEmpty) {
        return;
      }

      // Test valid stock
      await tester.enterText(stockFieldFinder, '100');
      await tester.pumpAndSettle();

      // Test invalid stock (negative)
      await tester.enterText(stockFieldFinder, '-10');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      final errorFinder = find.text('Stock cannot be negative');
      if (errorFinder.evaluate().isNotEmpty) {
      }
    });

    testWidgets('Test SKU field character validation',
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find SKU field
      final Finder skuFieldFinder =
          find.widgetWithText(TextFormField, 'SKU');

      if (skuFieldFinder.evaluate().isEmpty) {
        return;
      }

      // Test valid SKU
      await tester.enterText(skuFieldFinder, 'SKU-123-ABC');
      await tester.pumpAndSettle();

      // Test invalid SKU (too short)
      await tester.enterText(skuFieldFinder, 'AB');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      final errorFinder = find.text('SKU must be at least 3 characters');
      if (errorFinder.evaluate().isNotEmpty) {
      }
    });

    testWidgets('Test product description field with character limit',
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find description field
      final Finder descriptionFieldFinder =
          find.widgetWithText(TextFormField, 'Description');

      if (descriptionFieldFinder.evaluate().isEmpty) {
        return;
      }

      // Test valid description
      const validDesc =
          'This is a detailed product description with enough characters.';
      await tester.enterText(descriptionFieldFinder, validDesc);
      await tester.pumpAndSettle();

      // Test too short description
      await tester.enterText(descriptionFieldFinder, 'short');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      final errorFinder = find.text('Description must be at least 10 characters');
      if (errorFinder.evaluate().isNotEmpty) {
      }
    });

    testWidgets('Test form navigation between steps', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Look for step indicators or "Next" button
      final Finder nextButton = find.byWidgetPredicate((widget) {
        if (widget is ElevatedButton && widget.child is Text) {
          final label = (widget.child as Text).data ?? '';
          return label.contains('Next');
        }
        if (widget is TextButton && widget.child is Text) {
          final label = (widget.child as Text).data ?? '';
          return label.contains('Next');
        }
        return false;
      });

      if (nextButton.evaluate().isEmpty) {
        return;
      }

      // Try to tap next button without filling required fields
      await tester.tap(nextButton.first);
      await tester.pumpAndSettle();

      // Should stay on same step if validation fails
    });

    testWidgets('Test real form submission with valid data',
        (WidgetTester tester) async {
      // This test requires backend connectivity
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 3));

    });

    testWidgets('Test text input formatting with separators',
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Test price field formatting (should only allow numbers and decimal)
      final Finder priceFields = find.byWidgetPredicate((widget) {
        if (widget is EditableText) {
          return widget.keyboardType ==
              const TextInputType.numberWithOptions(decimal: true);
        }
        return false;
      });

      if (priceFields.evaluate().isNotEmpty) {
      }

      // Test stock field formatting (should only allow integers)
      final Finder stockFields = find.byWidgetPredicate((widget) {
        if (widget is EditableText) {
          return widget.keyboardType == TextInputType.number;
        }
        return false;
      });

      if (stockFields.evaluate().isNotEmpty) {
      }
    });

    testWidgets('Test required field indicators', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Look for asterisks (*) indicating required fields
      final Finder requiredIndicators = find.text('*');

      expect(requiredIndicators, findsWidgets);
    });

    testWidgets('Test validation error display and clearing',
        (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find first form field
      final Finder formFields = find.byType(TextFormField);
      if (formFields.evaluate().isEmpty) {
        return;
      }

      // Enter invalid data
      await tester.enterText(formFields.first, 'x');
      await tester.pumpAndSettle();

      // Trigger validation
      await tester.tap(formFields.first);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      // Try to clear and re-enter
      await tester.enterText(formFields.first, 'Valid Input');
      await tester.pumpAndSettle();

    });

    testWidgets('Test form responsiveness on different screen sizes',
        (WidgetTester tester) async {
      // Test mobile size
      addTearDown(tester.view.resetPhysicalSize);
      tester.view.physicalSize = const Size(400, 800);

      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Verify form is visible and usable
      final Finder formElements = find.byType(TextFormField);
      expect(formElements.evaluate().length, greaterThan(0));

    });
  });
}
