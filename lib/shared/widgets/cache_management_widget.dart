import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/persistence/image_cache_manager.dart';
import 'package:zemen/core/persistence/local_persistence_manager.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';
import 'package:zemen/shared/providers/offline_providers.dart';

/// Cache management settings widget
/// 
/// Shows cache statistics and provides options to:
/// - View cache hit rate
/// - Clear specific cache types
/// - Clear all cached data
/// - View cache usage breakdown
class CacheManagementWidget extends ConsumerStatefulWidget {
  const CacheManagementWidget({super.key});

  @override
  ConsumerState<CacheManagementWidget> createState() =>
      _CacheManagementWidgetState();
}

class _CacheManagementWidgetState
    extends ConsumerState<CacheManagementWidget> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final connectivityStatus = ref.watch(connectivityStatusProvider);
    final isOnline = connectivityStatus == ConnectivityStatus.online;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Cache Management'),
        backgroundColor: AppDesignSystem.surface,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Connection Status Card
            _connectionStatusCard(isOnline),
            SizedBox(height: AppDesignSystem.spaceLG),

            // Cache Statistics
            _cacheStatisticsCard(),
            SizedBox(height: AppDesignSystem.spaceLG),

            // Database Statistics
            _databaseStatisticsCard(),
            SizedBox(height: AppDesignSystem.spaceLG),

            // Cache Actions
            _cacheActionsSection(),
          ],
        ),
      ),
    );
  }

  /// Build connection status card
  Widget _connectionStatusCard(bool isOnline) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isOnline ? AppDesignSystem.success : AppDesignSystem.error,
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceSM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isOnline ? 'Online' : 'Offline Mode',
                    style: AppDesignSystem.titleMedium.copyWith(
                      color: isOnline ? AppDesignSystem.success : AppDesignSystem.error,
                    ),
                  ),
                  Text(
                    isOnline
                        ? 'All data is being synced'
                        : 'Using cached data. Changes will sync when online.',
                    style: AppDesignSystem.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build cache statistics card
  Widget _cacheStatisticsCard() {
    return FutureBuilder<Map<String, dynamic>>(
      future: LocalPersistenceManager.instance.getCacheStats(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Card(
            child: Padding(
              padding: EdgeInsets.all(AppDesignSystem.spaceMD),
              child: const CircularProgressIndicator(),
            ),
          );
        }

        final stats = snapshot.data ?? {};
        final hitRate = ((stats['hitRate'] as double? ?? 0) * 100).toStringAsFixed(1);

        return Card(
          child: Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cache Performance',
                  style: AppDesignSystem.titleMedium,
                ),
                SizedBox(height: AppDesignSystem.spaceMD),
                _statRow('Cache Hit Rate', '$hitRate%'),
                _statRow('Total Hits', '${stats['totalHits'] ?? 0}'),
                _statRow('Total Misses', '${stats['totalMisses'] ?? 0}'),
                _statRow('Cached Entries', '${stats['totalEntries'] ?? 0}'),
                _statRow(
                  'Cache Size',
                  _formatBytes(stats['totalSizeBytes'] as int? ?? 0),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Build database statistics card
  Widget _databaseStatisticsCard() {
    return FutureBuilder<Map<String, dynamic>>(
      future: AppDatabase.instance.getDatabaseStats(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Card(
            child: Padding(
              padding: EdgeInsets.all(AppDesignSystem.spaceMD),
              child: const CircularProgressIndicator(),
            ),
          );
        }

        final stats = snapshot.data ?? {};

        return Card(
          child: Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Offline Data Storage',
                  style: AppDesignSystem.titleMedium,
                ),
                SizedBox(height: AppDesignSystem.spaceMD),
                _statRow('Products', '${stats['products'] ?? 0}'),
                _statRow('Cart Items', '${stats['cart'] ?? 0}'),
                _statRow('Wishlist', '${stats['wishlist'] ?? 0}'),
                _statRow('Orders', '${stats['orders'] ?? 0}'),
                _statRow('Pending Syncs', '${stats['pendingSync'] ?? 0}'),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Build cache actions section
  Widget _cacheActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cache Management',
          style: AppDesignSystem.titleMedium,
        ),
        SizedBox(height: AppDesignSystem.spaceMD),
        _actionButton(
          icon: Icons.cached,
          label: 'Clear Expired Cache',
          onPressed: _clearExpiredCache,
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        _actionButton(
          icon: Icons.image,
          label: 'Clear Image Cache',
          onPressed: _clearImageCache,
          isDestructive: true,
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        _actionButton(
          icon: Icons.delete_sweep,
          label: 'Clear All Offline Data',
          onPressed: _clearAllData,
          isDestructive: true,
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        _actionButton(
          icon: Icons.refresh,
          label: 'Refresh Statistics',
          onPressed: () {
            setState(() {}); // Trigger rebuild to refresh futures
          },
        ),
      ],
    );
  }

  /// Action button widget
  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool isDestructive = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isLoading ? null : onPressed,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: AppDesignSystem.spaceSM,
            horizontal: AppDesignSystem.spaceSM,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color:
                    isDestructive
                        ? AppDesignSystem.error
                        : AppDesignSystem.primary,
              ),
              SizedBox(width: AppDesignSystem.spaceMD),
              Expanded(child: Text(label)),
              if (_isLoading)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(
                      isDestructive
                          ? AppDesignSystem.error
                          : AppDesignSystem.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Stat row widget
  Widget _statRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppDesignSystem.bodyMedium),
          Text(
            value,
            style: AppDesignSystem.bodyMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// Clear expired cache
  Future<void> _clearExpiredCache() async {
    setState(() => _isLoading = true);
    try {
      final count =
          await LocalPersistenceManager.instance.cleanupExpiredCache();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cleared $count expired entries')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Clear image cache
  Future<void> _clearImageCache() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Image Cache?'),
        content: const Text('This will delete all cached images.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await ImageCacheManager.instance.clearCache();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image cache cleared')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Clear all offline data
  Future<void> _clearAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Offline Data?'),
        content: const Text(
          'This will delete all cached products, cart items, and orders. You will need to re-download this data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear All', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await AppDatabase.instance.clearAllUserData();
      await LocalPersistenceManager.instance.clearAllCache();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All offline data cleared')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Format bytes to human readable
  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}
