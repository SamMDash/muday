import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/notifications/data/models/notification_preferences_model.dart';
import 'package:zemen/features/notifications/presentation/providers/notification_provider.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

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
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: AppDesignSystem.background)),

                    SafeArea(
            child: Column(
              children: [
                _buildAppBar(context),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDesignSystem.getResponsivePadding(context).left,
                      vertical: 20.0,
                    ),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 800),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Status Header card
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppDesignSystem.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppDesignSystem.primary.withValues(alpha: 0.15)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: (prefs.allowPushNotifications ? AppDesignSystem.primary : AppDesignSystem.heading).withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    prefs.allowPushNotifications
                                        ? Icons.notifications_active_rounded
                                        : Icons.notifications_off_rounded,
                                    color: prefs.allowPushNotifications
                                        ? AppDesignSystem.primary
                                        : AppDesignSystem.heading.withValues(alpha: 0.4),
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        prefs.allowPushNotifications
                                            ? "Notifications Active"
                                            : "Notifications Disabled",
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: AppDesignSystem.heading,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        prefs.allowPushNotifications
                                            ? "You're set to receive the notification types enabled below."
                                            : "Turn on notifications to stay updated",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppDesignSystem.heading.withValues(alpha: 0.6),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 32),
                      _sectionHeader('GENERAL SETTINGS'),
                      _buildGlassSwitchTile(
                        title: 'Notification Preferences',
                        subtitle: 'Allow push alerts and notification banners on this device',
                        icon: Icons.notifications_none_rounded,
                        value: prefs.allowPushNotifications,
                        onChanged: state.isUpdatingPreferences
                            ? null
                            : (value) => _updatePreferences(prefs.copyWith(allowPushNotifications: value)),
                      ),
                      _buildGlassSwitchTile(
                        title: 'Pause All',
                        subtitle: 'Temporarily silence updates',
                        icon: Icons.do_not_disturb_on_outlined,
                        value: prefs.pauseAll,
                        onChanged: state.isUpdatingPreferences
                            ? null
                            : (value) => _updatePreferences(prefs.copyWith(pauseAll: value)),
                      ),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 0, 4, 20),
                        child: Text(
                          'Remote push is active on configured Android devices. iOS delivery requires APNs configuration in Firebase; in-app notifications remain available.',
                          style: TextStyle(
                            color: AppDesignSystem.heading.withValues(alpha: 0.55),
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ),
                      _sectionHeader('CONTENT UPDATES'),
                      _buildGlassSwitchTile(
                        title: 'Order Updates',
                        subtitle: 'Status alerts for your purchases',
                        icon: Icons.shopping_bag_outlined,
                        value: prefs.orderUpdates,
                        onChanged: state.isUpdatingPreferences
                            ? null
                            : (value) => _updatePreferences(prefs.copyWith(orderUpdates: value)),
                      ),
                      _buildGlassSwitchTile(
                        title: 'Promotions',
                        subtitle: 'Exclusive deals and cultural gems',
                        icon: Icons.auto_awesome_outlined,
                        value: prefs.promotions,
                        onChanged: state.isUpdatingPreferences
                            ? null
                            : (value) => _updatePreferences(prefs.copyWith(promotions: value)),
                      ),
                      _buildGlassSwitchTile(
                        title: 'Restock Alerts',
                        subtitle: 'When your favorites return',
                        icon: Icons.inventory_2_outlined,
                        value: prefs.restockAlerts,
                        onChanged: state.isUpdatingPreferences
                            ? null
                            : (value) => _updatePreferences(prefs.copyWith(restockAlerts: value)),
                      ),
                      _buildGlassSwitchTile(
                        title: 'Security Alerts',
                        subtitle: 'Critical account activity',
                        icon: Icons.shield_outlined,
                        value: prefs.securityAlerts,
                        onChanged: state.isUpdatingPreferences
                            ? null
                            : (value) => _updatePreferences(prefs.copyWith(securityAlerts: value)),
                      ),
                      _buildGlassSwitchTile(
                        title: 'Message Alerts',
                        subtitle: 'When a buyer or seller sends you a message',
                        icon: Icons.chat_bubble_outline_rounded,
                        value: prefs.messageAlerts,
                        onChanged: state.isUpdatingPreferences
                            ? null
                            : (value) => _updatePreferences(prefs.copyWith(messageAlerts: value)),
                      ),
                      const SizedBox(height: 40),
                      if (WebLayout.isDesktopWeb(context)) const WebFooter(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: AppDesignSystem.heading.withValues(alpha: 0.5),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildGlassSwitchTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.primary.withValues(alpha: 0.1)),
            ),
            child: SwitchListTile(
              secondary: Icon(icon, color: AppDesignSystem.primary, size: 22),
              title: Text(
                title,
                style: TextStyle(
                  color: AppDesignSystem.heading,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              subtitle: Text(
                subtitle,
                style: TextStyle(
                  color: AppDesignSystem.heading.withValues(alpha: 0.6),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              activeThumbColor: AppDesignSystem.primary,
              activeTrackColor: AppDesignSystem.primary.withValues(alpha: 0.2),
              inactiveThumbColor: AppDesignSystem.heading.withValues(alpha: 0.2),
              inactiveTrackColor: AppDesignSystem.background,
              value: value,
              onChanged: onChanged,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: AppDesignSystem.surface,
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.primary.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
            ),
            title: Text(
              'Push Notifications',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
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
