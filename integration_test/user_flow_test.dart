import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zemen/main.dart' as app;

import 'helpers/test_helpers.dart';

const _testEmail = String.fromEnvironment('MUDAY_E2E_EMAIL');
const _testPassword = String.fromEnvironment('MUDAY_E2E_PASSWORD');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'A configured buyer can authenticate and reach the home screen',
    (WidgetTester tester) async {
      app.main();

      for (var attempt = 0; attempt < 30; attempt++) {
        await tester.pump(const Duration(seconds: 1));
        if (find.byKey(const Key('loginEmailField')).evaluate().isNotEmpty) {
          break;
        }
      }
      expect(find.byKey(const Key('loginEmailField')), findsOneWidget);

      await TestHelpers.loginWithTestCredentials(
        tester,
        email: _testEmail,
        password: _testPassword,
      );

      for (var attempt = 0; attempt < 60; attempt++) {
        await tester.pump(const Duration(seconds: 1));
        if (find.byKey(const Key('homeScreen')).evaluate().isNotEmpty) {
          break;
        }
      }
      expect(find.byKey(const Key('homeScreen')), findsOneWidget);
    },
    skip: _testEmail.isEmpty || _testPassword.isEmpty
        ? 'Set MUDAY_E2E_EMAIL and MUDAY_E2E_PASSWORD with a dedicated staging buyer account.'
        : false,
  );
}
