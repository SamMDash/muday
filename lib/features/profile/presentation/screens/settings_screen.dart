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
import 'package:zemen/core/persistence/local_persistence_manager.dart';
import 'package:zemen/core/persistence/image_cache_manager.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';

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

  /// Stat row widget (reused locally)
  Widget _statRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppDesignSystem.bodyMedium),
          Text(value, style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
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
                      _buildSectionLabel(context, 'Offline Data & Cache'),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: _buildOfflineCacheCard(),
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

  Widget _buildOfflineCacheCard() {
    return FutureBuilder<Map<String, dynamic>>(
      future: Future.wait([
        LocalPersistenceManager.instance.getCacheStats(),
        AppDatabase.instance.getDatabaseStats(),
      ]).then((list) => {
        'cache': list[0],
        'db': list[1],
      }),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Card(
            child: Padding(
              padding: EdgeInsets.all(AppDesignSystem.spaceMD),
              child: const Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final cache = (snapshot.data?['cache'] ?? {}) as Map<String, dynamic>;
        final db = (snapshot.data?['db'] ?? {}) as Map<String, dynamic>;
        final hitRate = ((cache['hitRate'] as double? ?? 0.0) * 100).toStringAsFixed(1);
        final totalEntries = cache['totalEntries'] ?? 0;
        final totalSize = cache['totalSizeBytes'] ?? 0;
        final pendingSync = db['pendingSync'] ?? 0;
        final isOnline = ConnectivityHandler.instance.isOnline;

        return Card(
          child: Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isOnline ? AppDesignSystem.success : AppDesignSystem.error,
                      ),
                    ),
                    SizedBox(width: AppDesignSystem.spaceSM),
                    Text(
                      isOnline ? 'Online' : 'Offline',
                      style: AppDesignSystem.titleMedium.copyWith(
                        color: isOnline ? AppDesignSystem.success : AppDesignSystem.error,
                      ),
                    ),
                    const Spacer(),
                    Text('Pending sync: $pendingSync', style: AppDesignSystem.bodySmall),
                  ],
                ),
                SizedBox(height: AppDesignSystem.spaceMD),
                _statRow('Cache Hit Rate', '$hitRate%'),
                _statRow('Cached Entries', '$totalEntries'),
                _statRow('Cache Size', _formatBytes(totalSize as int? ?? 0)),
                SizedBox(height: AppDesignSystem.spaceMD),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _isProcessing ? null : _clearImageCache,
                      icon: const Icon(Icons.image),
                      label: const Text('Clear Image Cache'),
                      style: ElevatedButton.styleFrom(backgroundColor: AppDesignSystem.warmGold),
                    ),
                    SizedBox(width: AppDesignSystem.spaceSM),
                    OutlinedButton.icon(
                      onPressed: _isProcessing ? null : _clearAllOfflineData,
                      icon: const Icon(Icons.delete_sweep),
                      label: const Text('Clear All Data'),
                      style: OutlinedButton.styleFrom(foregroundColor: AppDesignSystem.error),
                    ),
                    if (_isProcessing) ...[
                      SizedBox(width: AppDesignSystem.spaceSM),
                      SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    ]
                  ],
                ),
              ],
            ),
          ),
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
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Clear All', style: TextStyle(color: Colors.red))),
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

  Widget _buildAppBar(BuildContext context, int cartCount) {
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
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
              onPressed: () => context.pop(),
            ),
            centerTitle: true,
            title: Text(
              'SETTINGS',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
            actions: [
              IconButton(
                onPressed: () => context.push('/cart'),
                icon: Badge(
                  backgroundColor: AppDesignSystem.warmGold,
                  label: Text(
                    cartCount > 99 ? '99+' : '$cartCount',
                    style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900),
                  ),
                  isLabelVisible: cartCount > 0,
                  child: const Icon(Icons.shopping_bag_outlined, color: AppDesignSystem.warmBrown),
                ),
              ),
              const SizedBox(width: 8),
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
