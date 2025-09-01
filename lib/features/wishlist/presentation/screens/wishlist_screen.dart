import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/shared/widgets/enhanced_loading_states.dart';
import 'package:zemen/shared/widgets/custom_error_widget.dart';
import 'package:zemen/core/design/app_design_system.dart';

class WishlistScreen extends ConsumerStatefulWidget {
  const WishlistScreen({super.key});

  @override
  ConsumerState<WishlistScreen> createState() => WishlistScreenState();
}

class WishlistScreenState extends ConsumerState<WishlistScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(wishlistProvider.notifier).fetchWishlist();
    });
  }
  @override
  Widget build(BuildContext context) {
    return _buildWishlistScreen();
  }
  Widget _buildWishlistScreen() {
    final wishlistState = ref.watch(wishlistProvider);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: AppDesignSystem.surface,
        elevation: 0,
        title: Text(
          'Wishlist',
          style: AppDesignSystem.titleLarge.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (wishlistState.items.isNotEmpty)
            IconButton(
              onPressed: () => _showClearWishlistDialog(context),
              icon: const Icon(Icons.clear_all),
              tooltip: 'Clear all',
            ),
        ],
      ),
      body: _buildBody(wishlistState),
    );
  }

  Widget _buildBody(WishlistState wishlistState) {
    if (wishlistState.isLoading && wishlistState.items.isEmpty) {
      return EnhancedLoadingStates.contextualLoader(
        message: 'Loading your favorites...',
        subtitle: 'Fetching your saved items',
      );
    }

    if (wishlistState.error != null && wishlistState.items.isEmpty) {
      return EnhancedErrorWidget.network(
        message: wishlistState.error!,
        onRetry: () => ref.read(wishlistProvider.notifier).fetchWishlist(),
        additionalAction: TextButton(
          onPressed: () => TabsScreen.navigateToTab(context, 0),
          child: const Text('Browse Products'),
        ),
      );
    }

    if (wishlistState.items.isEmpty) {
      return EmptyStateWidget.noWishlist(
        onAction: () => TabsScreen.navigateToTab(context, 0),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(wishlistProvider.notifier).fetchWishlist(),
      child: SingleChildScrollView(
        physics: AppDesignSystem.getScrollPhysics(context),
        padding: AppDesignSystem.getContentPadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with count
            _buildWishlistHeader(wishlistState),
            
            const SizedBox(height: AppDesignSystem.spaceLG),
            
            // Products grid with enhanced responsive layout
            ProductGrid(
              products: wishlistState.items,
              isLoading: wishlistState.isLoading,
              createCartItemCallback: (item) => item as CartItem,
              physics: const NeverScrollableScrollPhysics(),
              heroTagPrefix: 'wishlist',
              crossAxisCount: AppDesignSystem.getGridColumnsEnhanced(
                context,
                xs: 1,
                sm: 2,
                md: 2,
                lg: 3,
                xl: 4,
                xxl: 5,
              ),
            ),
            
            // Bottom padding for navigation
            const SizedBox(height: AppDesignSystem.space3XL),
          ],
        ),
      ),
    );
  }

  Widget _buildWishlistHeader(WishlistState wishlistState) {
    return Container(
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        boxShadow: AppDesignSystem.shadowSM,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            ),
            child: const Icon(
              Icons.favorite,
              color: AppDesignSystem.primary,
              size: 24,
            ),
          ),
          
          const SizedBox(width: AppDesignSystem.spaceMD),
          
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Favorites',
                  style: AppDesignSystem.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${wishlistState.items.length} ${wishlistState.items.length == 1 ? 'item' : 'items'} saved',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          
          // Quick actions
          if (wishlistState.items.isNotEmpty) ...[
            IconButton(
              onPressed: () => _showSortOptions(context),
              icon: const Icon(Icons.sort),
              tooltip: 'Sort',
            ),
            IconButton(
              onPressed: () => _showFilterOptions(context),
              icon: const Icon(Icons.filter_list),
              tooltip: 'Filter',
            ),
          ],
        ],
      ),
    );
  }

  void _showClearWishlistDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Wishlist'),
        content: const Text(
          'Are you sure you want to remove all items from your wishlist? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              // Clear wishlist logic would go here
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Wishlist cleared'),
                  backgroundColor: AppDesignSystem.success,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                  ),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppDesignSystem.error,
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  void _showSortOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDesignSystem.radiusLG),
        ),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sort by',
              style: AppDesignSystem.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppDesignSystem.spaceMD),
            _buildSortOption('Recently Added', Icons.access_time),
            _buildSortOption('Price: Low to High', Icons.arrow_upward),
            _buildSortOption('Price: High to Low', Icons.arrow_downward),
            _buildSortOption('Name A-Z', Icons.sort_by_alpha),
            const SizedBox(height: AppDesignSystem.spaceMD),
          ],
        ),
      ),
    );
  }

  Widget _buildSortOption(String title, IconData icon) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        Navigator.pop(context);
        // Implement sort logic
      },
    );
  }

  void _showFilterOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDesignSystem.radiusLG),
        ),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filter by',
              style: AppDesignSystem.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppDesignSystem.spaceMD),
            _buildFilterOption('Category', Icons.category),
            _buildFilterOption('Price Range', Icons.attach_money),
            _buildFilterOption('Brand', Icons.branding_watermark),
            _buildFilterOption('Rating', Icons.star),
            const SizedBox(height: AppDesignSystem.spaceMD),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterOption(String title, IconData icon) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        Navigator.pop(context);
        // Implement filter logic
      },
    );
  }
}