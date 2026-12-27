import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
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
      if (mounted) {
        ref.read(notificationProvider.notifier).fetchPreferences();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationProvider);
    final prefs = state.preferences;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = isDark
        ? MudayBrandTokens.champagne
        : MudayBrandTokens.antiqueGold;
    final border = (isDark
            ? MudayBrandTokens.champagne
            : MudayBrandTokens.bronze)
        .withValues(alpha: 0.20);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: isDark ? 0.13 : 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: (prefs.allowPushNotifications && !prefs.pauseAll
                                    ? AppColors.success
                                    : AppColors.muted)
                                .withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            prefs.allowPushNotifications && !prefs.pauseAll
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_off_rounded,
                            color: prefs.allowPushNotifications && !prefs.pauseAll
                                ? AppColors.success
                                : AppColors.muted,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                !prefs.allowPushNotifications
                                    ? 'Notifications turned off'
                                    : prefs.pauseAll
                                        ? 'Notifications paused'
                                        : 'Notifications enabled',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Manage the updates MUDAY is allowed to send to this account.',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  _sectionTitle(context, 'GENERAL'),
                  _preferenceTile(
                    context: context,
                    title: 'Allow notifications',
                    subtitle: 'Enable or disable MUDAY notifications',
                    icon: Icons.notifications_outlined,
                    value: prefs.allowPushNotifications,
                    enabled: !state.isUpdatingPreferences,
                    onChanged: (value) => _updatePreferences(
                      prefs.copyWith(allowPushNotifications: value),
                    ),
                    tint: tint,
                    border: border,
                    isDark: isDark,
                  ),
                  _preferenceTile(
                    context: context,
                    title: 'Pause all notifications',
                    subtitle: 'Temporarily silence every notification category',
                    icon: Icons.do_not_disturb_on_outlined,
                    value: prefs.pauseAll,
                    enabled: !state.isUpdatingPreferences &&
                        prefs.allowPushNotifications,
                    onChanged: (value) => _updatePreferences(
                      prefs.copyWith(pauseAll: value),
                    ),
                    tint: tint,
                    border: border,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 18),
                  _sectionTitle(context, 'IMPORTANT UPDATES'),
                  _preferenceTile(
                    context: context,
                    title: 'Order and delivery updates',
                    subtitle: 'Order confirmation, payment, shipping and delivery progress',
                    icon: Icons.local_shipping_outlined,
                    value: prefs.orderUpdates,
                    enabled: !state.isUpdatingPreferences &&
                        prefs.allowPushNotifications,
                    onChanged: (value) => _updatePreferences(
                      prefs.copyWith(orderUpdates: value),
                    ),
                    tint: tint,
                    border: border,
                    isDark: isDark,
                  ),
                  _preferenceTile(
                    context: context,
                    title: 'Security alerts',
                    subtitle: 'Important account and security activity',
                    icon: Icons.shield_outlined,
                    value: prefs.securityAlerts,
                    enabled: !state.isUpdatingPreferences &&
                        prefs.allowPushNotifications,
                    onChanged: (value) => _updatePreferences(
                      prefs.copyWith(securityAlerts: value),
                    ),
                    tint: tint,
                    border: border,
                    isDark: isDark,
                  ),
                  _preferenceTile(
                    context: context,
                    title: 'Message alerts',
                    subtitle: 'New messages from buyers and sellers',
                    icon: Icons.chat_bubble_outline_rounded,
                    value: prefs.messageAlerts,
                    enabled: !state.isUpdatingPreferences &&
                        prefs.allowPushNotifications,
                    onChanged: (value) => _updatePreferences(
                      prefs.copyWith(messageAlerts: value),
                    ),
                    tint: tint,
                    border: border,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 18),
                  _sectionTitle(context, 'SHOPPING UPDATES'),
                  _preferenceTile(
                    context: context,
                    title: 'Restock alerts',
                    subtitle: 'When an item you follow becomes available again',
                    icon: Icons.inventory_2_outlined,
                    value: prefs.restockAlerts,
                    enabled: !state.isUpdatingPreferences &&
                        prefs.allowPushNotifications,
                    onChanged: (value) => _updatePreferences(
                      prefs.copyWith(restockAlerts: value),
                    ),
                    tint: tint,
                    border: border,
                    isDark: isDark,
                  ),
                  _preferenceTile(
                    context: context,
                    title: 'Promotions and offers',
                    subtitle: 'Sales, special offers and MUDAY announcements',
                    icon: Icons.local_offer_outlined,
                    value: prefs.promotions,
                    enabled: !state.isUpdatingPreferences &&
                        prefs.allowPushNotifications,
                    onChanged: (value) => _updatePreferences(
                      prefs.copyWith(promotions: value),
                    ),
                    tint: tint,
                    border: border,
                    isDark: isDark,
                  ),
                  if (state.isUpdatingPreferences) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(minHeight: 2),
                  ],
                  if (state.error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'We could not update your notification preferences. Please try again.',
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    'These preferences control notification categories for your account. Actual push delivery also depends on device permission and Firebase/APNs configuration.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: const Icon(Icons.arrow_back_ios_new_rounded),
      ),
      title: const Text('Push notifications'),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(3, 0, 3, 10),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }

  Widget _preferenceTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
    required Color tint,
    required Color border,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: isDark ? 0.13 : 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: SwitchListTile.adaptive(
        value: value,
        onChanged: enabled ? onChanged : null,
        secondary: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        activeThumbColor: Theme.of(context).colorScheme.primary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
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
        content: Text(ok
            ? 'Notification settings updated'
            : 'Could not update notification settings. Please try again.'),
      ),
    );
  }
}

class AppColors {
  static const success = Color(0xFF2E9D68);
  static const muted = Color(0xFF9A8F7A);
}
