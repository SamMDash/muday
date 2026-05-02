import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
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
    final authState = ref.watch(authServiceProvider);
    final cartCount = ref.watch(
      cartProviderNotifier.select(
        (state) => state.items.fold<int>(0, (sum, item) => sum + item.quantity),
      ),
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background Pattern Layer
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Gradient Veil for readability
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildAppBar(context, cartCount),
                Expanded(
                  child: ListView(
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
                        onTap: () {
                          if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                            showRegistrationFeeModalSheet(context);
                            return;
                          }
                          context.push('/addresses');
                        },
                      ),
                      _buildSettingItem(
                        icon: Icons.payment_outlined,
                        title: 'Payment Methods',
                        subtitle: 'Manage your saved cards',
                        onTap: () {
                          if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                            showRegistrationFeeModalSheet(context);
                            return;
                          }
                          context.push('/payment-methods');
                        },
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
                      _buildSettingItem(
                        icon: Icons.offline_bolt_outlined,
                        title: 'Offline Data & Cache',
                        subtitle: 'View sync status and clear offline cache',
                        onTap: () => context.push('/cache-management'),
                      ),

                      _buildPrivacyCard(),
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

  Widget _buildAppBar(BuildContext context, int cartCount) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.4),
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
            ),
            title: Text(
              'Settings',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              IconButton(
                onPressed: () => context.go('/cart'),
                icon: Stack(
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      color: AppDesignSystem.warmBrown,
                    ),
                    if (cartCount > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.warmGold,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Text(
                            '$cartCount',
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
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
        ),
      ),
    );
  }

  Widget _buildPrivacyCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                const Icon(Icons.security_outlined, color: AppDesignSystem.warmGold),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Privacy Choices',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppDesignSystem.warmBrown,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Control analytics and crash reporting',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppDesignSystem.warmBrown,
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
                  activeThumbColor: AppDesignSystem.warmGold,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppDesignSystem.warmBrown.withValues(alpha: 0.6),
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.1), 
              width: 1,
            ),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppDesignSystem.warmGold, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppDesignSystem.warmBrown,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppDesignSystem.warmBrown.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            trailing ??
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppDesignSystem.warmBrown.withValues(alpha: 0.3),
                  size: 16,
                ),
          ],
        ),
      ),
    );
  }
}
