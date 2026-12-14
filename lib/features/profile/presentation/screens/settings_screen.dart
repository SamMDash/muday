import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/app/theme/theme_provider.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/core/persistence/local_persistence_manager.dart';
import 'package:zemen/core/persistence/image_cache_manager.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _privacyChoicesEnabled = true;
  bool _isSavingPrivacyPreference = false;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadPrivacyPreference();
  }


  /// Format bytes to human readable
  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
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

  Future<void> _handleDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This action is permanent and cannot be undone. All your personal data, saved addresses, orders, cart items, and chat history will be permanently deleted from our servers.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppDesignSystem.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete My Account'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);
    try {
      final success = await ref.read(authServiceProvider.notifier).deleteAccount();
      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Your account has been deleted successfully.'),
            backgroundColor: AppDesignSystem.success,
          ),
        );
        context.go('/');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete account. Please try again later.'),
            backgroundColor: AppDesignSystem.error,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting account: $e'),
          backgroundColor: AppDesignSystem.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);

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
                  child: WebLayout.isDesktopWeb(context)
                      ? ListView(
                          padding: EdgeInsets.zero,
                          children: [
                            WebLayout.constrain(
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 880),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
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
                                        if (authState.isAuthenticated) ...[
                                          _buildSettingItem(
                                            icon: Icons.delete_forever_outlined,
                                            title: 'Delete Account',
                                            subtitle: 'Permanently remove your account and all data',
                                            iconColor: AppDesignSystem.error,
                                            iconBgColor: AppDesignSystem.error.withValues(alpha: 0.1),
                                            titleColor: AppDesignSystem.error,
                                            onTap: _isProcessing ? () {} : _handleDeleteAccount,
                                            trailing: _isProcessing
                                                ? const SizedBox(
                                                    width: 16,
                                                    height: 16,
                                                    child: CircularProgressIndicator(strokeWidth: 2),
                                                  )
                                                : Icon(
                                                    Icons.arrow_forward_ios_rounded,
                                                    color: AppDesignSystem.error.withValues(alpha: 0.5),
                                                    size: 16,
                                                  ),
                                          ),
                                        ],

                                        _buildSectionLabel(context, 'Appearance'),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          child: ThemeModeSelector(
                                            alignment: MainAxisAlignment.start,
                                          ),
                                        ),
                                        _buildSectionLabel(context, 'Preferences'),
                                        _buildSettingItem(
                                          icon: Icons.notifications_outlined,
                                          title: 'Push Notifications',
                                          subtitle: 'Choose which alerts you receive',
                                          onTap: () => context.push('/push-notifications'),
                                        ),
                                        _buildSettingItem(
                                          icon: Icons.screen_lock_portrait_outlined,
                                          title: 'Screen Capture Demo',
                                          subtitle: 'Verify iPhone screen-capture protection',
                                          onTap: () => context.push('/screen-capture-protection-demo'),
                                        ),
                                        _buildSectionLabel(context, 'Offline Data & Cache'),
                                        _buildOfflineCacheSection(),

                                        _buildPrivacyCard(),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const WebFooter(),
                          ],
                        )
                      : ListView(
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
                            if (authState.isAuthenticated) ...[
                              _buildSettingItem(
                                icon: Icons.delete_forever_outlined,
                                title: 'Delete Account',
                                subtitle: 'Permanently remove your account and all data',
                                iconColor: AppDesignSystem.error,
                                iconBgColor: AppDesignSystem.error.withValues(alpha: 0.1),
                                titleColor: AppDesignSystem.error,
                                onTap: _isProcessing ? () {} : _handleDeleteAccount,
                                trailing: _isProcessing
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : Icon(
                                        Icons.arrow_forward_ios_rounded,
                                        color: AppDesignSystem.error.withValues(alpha: 0.5),
                                        size: 16,
                                      ),
                              ),
                            ],

                            _buildSectionLabel(context, 'Appearance'),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: ThemeModeSelector(
                                alignment: MainAxisAlignment.start,
                              ),
                            ),
                            _buildSectionLabel(context, 'Preferences'),
                            _buildSettingItem(
                              icon: Icons.notifications_outlined,
                              title: 'Push Notifications',
                              subtitle: 'Choose which alerts you receive',
                              onTap: () => context.push('/push-notifications'),
                            ),
                            _buildSettingItem(
                              icon: Icons.screen_lock_portrait_outlined,
                              title: 'Screen Capture Demo',
                              subtitle: 'Verify iPhone screen-capture protection',
                              onTap: () => context.push('/screen-capture-protection-demo'),
                            ),
                            _buildSectionLabel(context, 'Offline Data & Cache'),
                            _buildOfflineCacheSection(),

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

  Widget _buildOfflineCacheSection() {
    return FutureBuilder<Map<String, dynamic>>(
      future: Future.wait([
        LocalPersistenceManager.instance.getCacheStats(),
        AppDatabase.instance.getDatabaseStats(),
      ]).then((list) => {
        'cache': list[0],
        'db': list[1],
      }),
      builder: (context, snapshot) {
        final isOnline = ConnectivityHandler.instance.isOnline;
        final cache = (snapshot.data?['cache'] ?? {}) as Map<String, dynamic>;
        final db = (snapshot.data?['db'] ?? {}) as Map<String, dynamic>;
        final totalEntries = cache['totalEntries'] ?? 0;
        final totalSize = _formatBytes(cache['totalSizeBytes'] as int? ?? 0);
        final pendingSync = db['pendingSync'] ?? 0;

        return Column(
          children: [
            // Connectivity status row
            _buildSettingItem(
              icon: isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              title: isOnline ? 'Online' : 'Offline',
              subtitle: pendingSync > 0
                  ? '$pendingSync item(s) pending sync'
                  : 'Everything is up to date',
              onTap: () {},
              trailing: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isOnline ? AppDesignSystem.success : AppDesignSystem.error,
                ),
              ),
            ),
            // Cache size info row
            if (snapshot.hasData)
              _buildSettingItem(
                icon: Icons.storage_outlined,
                title: 'Cache',
                subtitle: '$totalEntries entries • $totalSize',
                onTap: () {},
                trailing: const SizedBox.shrink(),
              ),
            // Clear image cache action
            _buildSettingItem(
              icon: Icons.image_outlined,
              title: 'Clear Image Cache',
              subtitle: 'Free up space used by cached images',
              onTap: _isProcessing ? () {} : _clearImageCache,
              trailing: _isProcessing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: AppDesignSystem.heading.withValues(alpha: 0.3),
                      size: 16,
                    ),
            ),
            // Clear all offline data action
            _buildSettingItem(
              icon: Icons.delete_sweep_outlined,
              title: 'Clear All Offline Data',
              subtitle: 'Remove cached products, cart & search history',
              onTap: _isProcessing ? () {} : _clearAllOfflineData,
              trailing: Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppDesignSystem.error.withValues(alpha: 0.5),
                size: 16,
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _clearImageCache() async {
    setState(() => _isProcessing = true);
    try {
      await ImageCacheManager.instance.clearCache();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Image cache cleared')));
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _clearAllOfflineData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Offline Data?'),
        content: const Text('This will remove cached products, cart items, wishlist and search history.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Clear All', style: TextStyle(color: AppDesignSystem.error))),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isProcessing = true);
    try {
      await AppDatabase.instance.clearAllUserData();
      await LocalPersistenceManager.instance.clearAllCache();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All offline data cleared')));
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.transparent,
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
              onPressed: () => context.pop(),
            ),
            centerTitle: true,
            title: Text(
              'SETTINGS',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
            actions: const [
              SizedBox(width: 48), // Balancing the leading icon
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
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.primary.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                Icon(Icons.security_outlined, color: AppDesignSystem.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Privacy Choices',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppDesignSystem.heading,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Control analytics and crash reporting',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppDesignSystem.heading,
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
          color: AppDesignSystem.heading.withValues(alpha: 0.6),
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
    Color? iconColor,
    Color? iconBgColor,
    Color? titleColor,
  }) {
    final effectiveIconColor = iconColor ?? AppDesignSystem.primary;
    final effectiveIconBgColor = iconBgColor ?? AppDesignSystem.primary.withValues(alpha: 0.05);
    final effectiveTitleColor = titleColor ?? AppDesignSystem.heading;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: AppDesignSystem.primary.withValues(alpha: 0.1), 
              width: 1,
            ),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: effectiveIconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: effectiveIconColor, size: 20),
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
                      color: effectiveTitleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppDesignSystem.heading.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            trailing ??
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppDesignSystem.heading.withValues(alpha: 0.3),
                  size: 16,
                ),
          ],
        ),
      ),
    );
  }
}
