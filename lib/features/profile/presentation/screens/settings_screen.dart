import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';
import '../../../cart/presentation/providers/cart_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _privacyChoicesEnabled = true;
  bool _isSavingPrivacyPreference = false;

  @override
  void initState() {
    super.initState();
    _loadPrivacyPreference();
  }

  Future<void> _loadPrivacyPreference() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      _privacyChoicesEnabled = prefs.getBool('analytics_enabled') ?? true;
    });
  }

  Future<void> _updatePrivacyPreference(bool enabled) async {
    final previousValue = _privacyChoicesEnabled;
    setState(() {
      _privacyChoicesEnabled = enabled;
      _isSavingPrivacyPreference = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('analytics_enabled', enabled);
      await prefs.setBool('crash_reporting_enabled', enabled);

      final analyticsService = await AnalyticsService.getInstance();
      await analyticsService.setUserPreferences(
        analyticsEnabled: enabled,
        crashReportingEnabled: enabled,
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _privacyChoicesEnabled = previousValue;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update privacy preferences. Try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingPrivacyPreference = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = ref.watch(
      cartProviderNotifier.select(
        (state) => state.items.fold<int>(0, (sum, item) => sum + item.quantity),
      ),
    );

    return Scaffold(
      backgroundColor: AppDesignSystem.surface,
      appBar: AppBar(
        backgroundColor: AppDesignSystem.surface,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back, color: AppDesignSystem.primary),
        ),
        title: const Text(
          'Settings',
          style: TextStyle(
            color: AppDesignSystem.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => context.go('/cart'),
            icon: Stack(
              children: [
                const Icon(
                  Icons.shopping_bag_outlined,
                  color: AppDesignSystem.primary,
                ),
                if (cartCount > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: AppDesignSystem.error,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        '$cartCount',
                        style: const TextStyle(
                          color: AppDesignSystem.onError,
                          fontSize: 10,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _buildSectionLabel(context, 'Account'),
          _buildSettingItem(
            icon: Icons.person_outline,
            title: 'My Info',
            subtitle: 'Edit personal and profile details',
            onTap: () => context.push('/my-info'),
          ),
          _buildSettingItem(
            icon: Icons.lock_outline,
            title: 'Reset Password',
            subtitle: 'Update your account password',
            onTap: () => context.push('/reset-password'),
          ),
          _buildSettingItem(
            icon: Icons.location_on_outlined,
            title: 'Saved Addresses',
            subtitle: 'Manage delivery addresses',
            onTap: () => context.push('/addresses'),
          ),
          _buildSettingItem(
            icon: Icons.payment_outlined,
            title: 'Payment Methods',
            subtitle: 'Manage your saved cards',
            onTap: () => context.push('/payment-methods'),
          ),

          _buildSectionLabel(context, 'Preferences'),
          _buildSettingItem(
            icon: Icons.notifications_outlined,
            title: 'Push Notifications',
            subtitle: 'Choose which alerts you receive',
            onTap: () => context.push('/push-notifications'),
          ),
          _buildSettingItem(
            icon: Icons.public_outlined,
            title: 'Currency & Region',
            subtitle: 'Set your country, language, and currency',
            onTap: () => context.push('/country-region'),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppDesignSystem.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppDesignSystem.outlineVariant),
            ),
            child: Row(
              children: [
                const Icon(Icons.security, color: AppDesignSystem.primary),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Privacy Choices',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppDesignSystem.onSurface,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Control analytics and crash reporting',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _privacyChoicesEnabled,
                  onChanged:
                      _isSavingPrivacyPreference
                          ? null
                          : _updatePrivacyPreference,
                  activeThumbColor: AppDesignSystem.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppDesignSystem.outlineVariant, width: 1),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppDesignSystem.primary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppDesignSystem.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            trailing ??
                const Icon(
                  Icons.chevron_right,
                  color: AppDesignSystem.onSurfaceVariant,
                ),
          ],
        ),
      ),
    );
  }
}
