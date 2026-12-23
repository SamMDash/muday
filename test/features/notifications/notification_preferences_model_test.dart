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

    test('master disable and pause-all suppress every category', () {
      final disabled = NotificationPreferencesModel.defaults.copyWith(
        allowPushNotifications: false,
      );
      final paused = NotificationPreferencesModel.defaults.copyWith(
        pauseAll: true,
      );

      for (final type in [
        'order_update',
        'promotion',
        'restock_alert',
        'security_alert',
        'message',
        'general',
      ]) {
        expect(disabled.allowsType(type), isFalse, reason: 'disabled: $type');
        expect(paused.allowsType(type), isFalse, reason: 'paused: $type');
      }
    });

    test('each category preference is applied independently', () {
      final preferences = NotificationPreferencesModel.defaults.copyWith(
        orderUpdates: false,
        promotions: false,
        restockAlerts: false,
        securityAlerts: false,
        messageAlerts: false,
      );

      expect(preferences.allowsType('order_update'), isFalse);
      expect(preferences.allowsType('shipment_delayed'), isFalse);
      expect(preferences.allowsType('promotion_offer'), isFalse);
      expect(preferences.allowsType('restock_alert'), isFalse);
      expect(preferences.allowsType('security_alert'), isFalse);
      expect(preferences.allowsType('password_changed'), isFalse);
      expect(preferences.allowsType('message_received'), isFalse);
      expect(preferences.allowsType('general'), isTrue);
    });

    test('unknown notification types remain enabled when global push is on', () {
      expect(
        NotificationPreferencesModel.defaults.allowsType('catalogue_update'),
        isTrue,
      );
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
