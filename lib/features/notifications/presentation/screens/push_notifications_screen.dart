import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/notifications/data/models/notification_preferences_model.dart';
import 'package:zemen/features/notifications/presentation/providers/notification_provider.dart';

class PushNotificationsScreen extends ConsumerStatefulWidget {
  const PushNotificationsScreen({super.key});

  @override
  ConsumerState<PushNotificationsScreen> createState() =>
      _PushNotificationsScreenState();
}

class _PushNotificationsScreenState
    extends ConsumerState<PushNotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationProvider.notifier).fetchPreferences();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationProvider);
    final prefs = state.preferences;

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: AppDesignSystem.surface,
        title: const Text('Push Notifications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppDesignSystem.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppDesignSystem.outline),
            ),
            child: Row(
              children: [
                Icon(
                  prefs.allowPushNotifications
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  color:
                      prefs.allowPushNotifications
                          ? AppDesignSystem.success
                          : AppDesignSystem.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    prefs.allowPushNotifications
                        ? "You're opted in to push notifications"
                        : 'Push notifications are disabled',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('Allow Push Notifications'),
            subtitle: const Text('Enable device push notifications'),
            value: prefs.allowPushNotifications,
            onChanged:
                state.isUpdatingPreferences
                    ? null
                    : (value) => _updatePreferences(
                      prefs.copyWith(allowPushNotifications: value),
                    ),
          ),
          SwitchListTile(
            title: const Text('Pause all'),
            subtitle: const Text('Temporarily mute all notifications'),
            value: prefs.pauseAll,
            onChanged:
                state.isUpdatingPreferences
                    ? null
                    : (value) =>
                        _updatePreferences(prefs.copyWith(pauseAll: value)),
          ),
          const Divider(),
          const ListTile(title: Text('Notification Types')),
          SwitchListTile(
            secondary: const Icon(Icons.local_shipping_outlined),
            title: const Text('Order Updates'),
            subtitle: const Text('Order placed, shipped, and delivered alerts'),
            value: prefs.orderUpdates,
            onChanged:
                state.isUpdatingPreferences
                    ? null
                    : (value) =>
                        _updatePreferences(prefs.copyWith(orderUpdates: value)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.local_offer_outlined),
            title: const Text('Promotions'),
            subtitle: const Text('Deals and campaigns'),
            value: prefs.promotions,
            onChanged:
                state.isUpdatingPreferences
                    ? null
                    : (value) =>
                        _updatePreferences(prefs.copyWith(promotions: value)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.inventory_2_outlined),
            title: const Text('Restock Alerts'),
            subtitle: const Text('Notified when watched products return'),
            value: prefs.restockAlerts,
            onChanged:
                state.isUpdatingPreferences
                    ? null
                    : (value) => _updatePreferences(
                      prefs.copyWith(restockAlerts: value),
                    ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.security_outlined),
            title: const Text('Security Alerts'),
            subtitle: const Text('Critical account and login activity'),
            value: prefs.securityAlerts,
            onChanged:
                state.isUpdatingPreferences
                    ? null
                    : (value) => _updatePreferences(
                      prefs.copyWith(securityAlerts: value),
                    ),
          ),
        ],
      ),
    );
  }

  Future<void> _updatePreferences(NotificationPreferencesModel next) async {
    final ok = await ref
        .read(notificationProvider.notifier)
        .updatePreferences(next);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Notification settings updated'
              : 'Failed to update notification settings',
        ),
        backgroundColor: ok ? AppDesignSystem.success : AppDesignSystem.error,
      ),
    );
  }
}
