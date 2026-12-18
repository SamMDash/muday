import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/notifications/data/models/notification_preferences_model.dart';

void main() {
  group('NotificationPreferencesModel', () {
    test('enables message alerts by default for legacy preference records', () {
      final preferences = NotificationPreferencesModel.fromJson({
        'allowPushNotifications': true,
        'pauseAll': false,
      });

      expect(preferences.allowPushNotifications, isTrue);
      expect(preferences.messageAlerts, isTrue);
      expect(preferences.orderUpdates, isTrue);
      expect(preferences.securityAlerts, isTrue);
    });

    test('round-trips the message alert preference', () {
      final preferences = NotificationPreferencesModel.defaults.copyWith(
        messageAlerts: false,
      );

      final restored = NotificationPreferencesModel.fromJson(
        preferences.toJson(),
      );

      expect(restored.messageAlerts, isFalse);
    });
  });
}
