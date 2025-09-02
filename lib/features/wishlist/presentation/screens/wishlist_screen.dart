import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart';
import 'package:zemen/features/wishlist/presentation/widgets/wishlist_item_widget.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/core/design/app_design_system.dart';

class WishlistScreen extends ConsumerStatefulWidget {
  const WishlistScreen({super.key});

  @override
  ConsumerState<WishlistScreen> createState() => WishlistScreenState();
}

class WishlistScreenState extends ConsumerState<WishlistScreen> {
  bool _isSelectionMode = false;
  final Set<String> _selectedItems = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(wishlistProvider.notifier).fetchWishlist();
    });
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedItems.clear();
      }
    });
  }

  void _toggleItemSelection(String itemId) {
    setState(() {
      if (_selectedItems.contains(itemId)) {
        _selectedItems.remove(itemId);
      } else {
        _selectedItems.add(itemId);
      }
    });
  }

  void _selectAll() {
    final wishlistState = ref.read(wishlistProvider);
    setState(() {
      if (_selectedItems.length == wishlistState.items.length) {
        _selectedItems.clear();
      } else {
        _selectedItems.clear();
        _selectedItems.addAll(wishlistState.items.map((item) => item.id));
      }
    });
  }

  Future<void> _moveSelectedToCart() async {
    if (_selectedItems.isEmpty) return;

    final wishlistState = ref.read(wishlistProvider);
    final selectedItemsData =
        wishlistState.items
            .where((item) => _selectedItems.contains(item.id))
            .toList();

    try {
      // Add all selected items to cart
      for (final item in selectedItemsData) {
        await ref.read(cartProviderNotifier.notifier).addToCart(item);
      }

      // Remove all selected items from wishlist
      for (final itemId in _selectedItems) {
        await ref.read(wishlistProvider.notifier).removeFromWishlist(itemId);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_selectedItems.length} items moved to cart'),
            backgroundColor: AppDesignSystem.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      _toggleSelectionMode();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to move items to cart'),
            backgroundColor: AppDesignSystem.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _removeSelected() async {
    if (_selectedItems.isEmpty) return;

    try {
      for (final itemId in _selectedItems) {
        await ref.read(wishlistProvider.notifier).removeFromWishlist(itemId);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_selectedItems.length} items removed'),
            backgroundColor: AppDesignSystem.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      _toggleSelectionMode();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to remove items'),
            backgroundColor: AppDesignSystem.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildWishlistScreen();
  }

  Widget _buildWishlistScreen() {
    final wishlistState = ref.watch(wishlistProvider);

    return Scaffold(
      appBar: _buildAppBar(wishlistState),
      body:
          wishlistState.isLoading
              ? const Center(child: CircularProgressIndicator())
              : wishlistState.error != null
              ? Center(child: Text('Error: ${wishlistState.error}'))
              : wishlistState.items.isEmpty
              ? _buildEmptyState()
              : _buildWishlistContent(wishlistState),
      bottomNavigationBar:
          _isSelectionMode && _selectedItems.isNotEmpty
              ? _buildSelectionBottomBar()
              : null,
    );
  }

  PreferredSizeWidget _buildAppBar(dynamic wishlistState) {
    return AppBar(
      title:
          _isSelectionMode
              ? Text('${_selectedItems.length} selected')
              : const Text('Wishlist'),
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      elevation: 0,
      actions: [
        if (!_isSelectionMode && wishlistState.items.isNotEmpty) ...[
          IconButton(
            icon: const Icon(Icons.checklist),
            onPressed: _toggleSelectionMode,
            tooltip: 'Select items',
          ),
        ] else if (_isSelectionMode) ...[
          TextButton(
            onPressed: _selectAll,
            child: Text(
              _selectedItems.length == wishlistState.items.length
                  ? 'Deselect all'
                  : 'Select all',
              style: TextStyle(
                color: AppDesignSystem.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: _toggleSelectionMode,
            tooltip: 'Cancel selection',
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.favorite_border,
              size: 80,
              color: AppDesignSystem.onSurfaceVariant,
            ),
            SizedBox(height: AppDesignSystem.spaceLG),
            Text(
              'Your wishlist is empty',
              style: AppDesignSystem.headlineSmall.copyWith(
                color: AppDesignSystem.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceXS),
            Text(
              'Save items you like for later',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceXL),
            SizedBox(
              width: 200,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  TabsScreen.navigateToTab(context, 0);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppDesignSystem.primary,
                  foregroundColor: AppDesignSystem.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: Text(
                  'Start shopping',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWishlistContent(dynamic wishlistState) {
    return Container(
      color: AppDesignSystem.surfaceVariant,
      child: ListView.builder(
        padding: EdgeInsets.all(AppDesignSystem.spaceMD),
        itemCount: wishlistState.items.length,
        itemBuilder: (context, index) {
          final item = wishlistState.items[index];
          return WishlistItemWidget(
            item: item,
            isSelectionMode: _isSelectionMode,
            isSelected: _selectedItems.contains(item.id),
            onSelectionChanged: () => _toggleItemSelection(item.id),
          );
        },
      ),
    );
  }

  Widget _buildSelectionBottomBar() {
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _removeSelected,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remove'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppDesignSystem.error,
                side: BorderSide(color: AppDesignSystem.error),
                padding: EdgeInsets.symmetric(
                  vertical: AppDesignSystem.spaceMD,
                ),
              ),
            ),
          ),
          SizedBox(width: AppDesignSystem.spaceMD),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _moveSelectedToCart,
              icon: const Icon(Icons.shopping_cart),
              label: const Text('Move to Cart'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppDesignSystem.primary,
                foregroundColor: AppDesignSystem.onPrimary,
                padding: EdgeInsets.symmetric(
                  vertical: AppDesignSystem.spaceMD,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
