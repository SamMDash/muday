import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Authentication helper for environment-gated device integration tests.
/// Credentials must come from a dedicated staging account at runtime.
class TestHelpers {
  static Future<void> loginWithTestCredentials(
    WidgetTester tester, {
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw ArgumentError(
        'Dedicated integration-test credentials are required.',
      );
    }

    await tester.enterText(
      find.byKey(const Key('loginEmailField')),
      email,
    );
    await tester.enterText(
      find.byKey(const Key('loginPasswordField')),
      password,
    );
    await tester.tap(find.byKey(const Key('loginButton')));
    await tester.pumpAndSettle();
  }
}
