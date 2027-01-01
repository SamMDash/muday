import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'package:zemen/shared/utils/share_helper.dart';
import 'package:zemen/shared/utils/app_snackbar.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/cart/services/cart_validation_service.dart';
import 'package:zemen/features/cart/presentation/widgets/cart_validation_widgets.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/features/subscription/presentation/widgets/subscription_banner.dart';
import 'package:zemen/shared/widgets/product_section.dart';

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
    final isDesktop = WebLayout.isDesktopWeb(context);

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppDesignSystem.background,
        body: _buildDesktopWishlist(wishlistState),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(
          wishlistState.items.isEmpty
              ? 'My Wishlist'
              : 'My Wishlist (${wishlistState.items.length})',
          style: AppDesignSystem.headlineSmall.copyWith(
            color: AppDesignSystem.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (wishlistState.items.isNotEmpty)
            IconButton(
              onPressed: () => _showClearWishlistDialog(),
              icon: Icon(
                Icons.delete_sweep_outlined,
                color: AppDesignSystem.primary,
              ),
              tooltip: 'Clear wishlist',
            ),
          IconButton(
            onPressed: wishlistState.items.isEmpty ? null : _shareWishlist,
            icon: Icon(Icons.share_outlined, color: AppDesignSystem.primary),
            tooltip: 'Share wishlist',
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: _buildBody(wishlistState),
      ),
    );
  }

  Widget _buildDesktopWishlist(WishlistState wishlistState) {
    final availabilityNotice = ref.watch(wishlistValidationProvider).maybeWhen(
      data: (result) => result.isValid
          ? null
          : CartValidationBanner(validationResult: result),
      orElse: () => null,
    );
    final authState = ref.watch(authServiceProvider);
    final isPreview =
        !authState.isAuthenticated ||
        authState.pendingRegistrationFee ||
        authState.hasLimitedAccess;
    final displayItems =
        isPreview ? wishlistState.items.take(8).toList() : wishlistState.items;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Toolbar
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WebLayout.contentMaxWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(2, 32, 2, 20),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MY SAVED ITEMS',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: AppDesignSystem.heading,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${wishlistState.items.length} items saved for later',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppDesignSystem.heading.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    if (wishlistState.items.isNotEmpty) ...[
                      OutlinedButton.icon(
                        onPressed: _showClearWishlistDialog,
                        icon: const Icon(Icons.delete_sweep_outlined, size: 16),
                        label: const Text('Clear All'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _shareWishlist,
                        icon: const Icon(Icons.share_outlined, size: 16),
                        label: const Text('Share Wishlist'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppDesignSystem.heading,
                          side: BorderSide(
                            color: AppDesignSystem.heading.withValues(alpha: 0.3),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          if (authState.hasLimitedAccess) {
                            showRegistrationFeeModalSheet(context);
                            return;
                          }
                          _moveAllToCart();
                        },
                        icon: const Icon(Icons.shopping_bag_outlined, size: 16),
                        label: const Text('Move All To Bag'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppDesignSystem.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (availabilityNotice != null)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: WebLayout.contentMaxWidth),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: availabilityNotice,
                ),
              ),
            ),
          Divider(
            color: AppDesignSystem.heading.withValues(alpha: 0.15),
            height: 1,
          ),
          // Content
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WebLayout.contentMaxWidth,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 20),
                child: wishlistState.items.isEmpty
                    ? _buildEmptyWishlistView()
                    : ProductSection(
                        products: displayItems,
                        isLoading: false,
                        maxItems: displayItems.length,
                        createCartItemCallback: (item) => item as CartItem,
                        heroTagPrefix: 'web_wishlist',
                        onRestrictedTap: () {
                          showRegistrationFeeModalSheet(context);
                        },
                        onRemoveFavorite: (product) {
                          _removeWithUndo(product as CartItem);
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(height: 48),
          const WebFooter(),
        ],
      ),
    );
  }

  Widget _buildBody(WishlistState wishlistState) {
    if (wishlistState.isLoading && wishlistState.items.isEmpty) {
      return _buildLoadingView();
    }

    if (wishlistState.error != null && wishlistState.items.isEmpty) {
      return _buildErrorView(wishlistState.error!);
    }

    if (wishlistState.items.isEmpty) {
      return _buildEmptyWishlistView();
    }

    return _buildWishlistContent(wishlistState);
  }

  Widget _buildLoadingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignSystem.spaceMD),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: (Theme.of(context).brightness == Brightness.dark
                          ? MudayBrandTokens.champagne
                          : MudayBrandTokens.antiqueGold)
                      .withValues(
                        alpha: Theme.of(context).brightness == Brightness.dark
                            ? 0.13
                            : 0.12,
                      ),
                  borderRadius: BorderRadius.circular(AppDesignSystem.spaceMD),
                ),
                child: Icon(
                  Icons.favorite_border,
                  size: 40,
                  color: AppDesignSystem.primary.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          Text(
            'Loading your wishlist...',
            style: AppDesignSystem.bodyLarge.copyWith(
              color: AppDesignSystem.onSurface.withValues(alpha: 0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          const CircularProgressIndicator(),
        ],
      ),
    );
  }

  Widget _buildErrorView(String error) {
    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(wishlistProvider.notifier).fetchWishlist();
      },
      child: ListView(
        children: [
          SizedBox(height: 100),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppDesignSystem.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.spaceMD,
                      ),
                    ),
                    child: Icon(
                      Icons.error_outline,
                      size: 40,
                      color: AppDesignSystem.error,
                    ),
                  ),
                  const SizedBox(height: AppDesignSystem.spaceMD),
                  Text(
                    'Unable to load wishlist',
                    style: AppDesignSystem.headlineSmall.copyWith(
                      color: AppDesignSystem.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppDesignSystem.spaceSM),
                  Text(
                    error,
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.onSurface.withValues(alpha: 0.7),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDesignSystem.spaceLG),
                  ElevatedButton.icon(
                    onPressed:
                        () =>
                            ref.read(wishlistProvider.notifier).fetchWishlist(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try Again'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppDesignSystem.primary,
                      foregroundColor: AppDesignSystem.onPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDesignSystem.spaceLG,
                        vertical: AppDesignSystem.spaceMD,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.spaceMD,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyWishlistView() {
    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(wishlistProvider.notifier).fetchWishlist();
      },
      child: ListView(
        children: [
          const SizedBox(height: 100),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
              child: Container(
                padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: const BoxDecoration(
                        color: Colors.transparent,
                      ),
                      child: Icon(
                        Icons.favorite_border,
                        size: 100,
                        color: AppDesignSystem.primary.withValues(alpha: 0.3),
                      ),
                    ),
                        const SizedBox(height: AppDesignSystem.spaceLG),
                        Text(
                          'Your wishlist is empty',
                          style: AppDesignSystem.headlineMedium.copyWith(
                            color: AppDesignSystem.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppDesignSystem.spaceMD),
                        Text(
                          'Save items you love for later and never miss out on your favorite pieces',
                          style: AppDesignSystem.bodyLarge.copyWith(
                            color: AppDesignSystem.onSurface.withValues(alpha: 0.7),
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppDesignSystem.spaceXL),
                        Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: ElevatedButton.icon(
                            onPressed: () => TabsScreen.navigateToTab(context, 0),
                            icon: const Icon(Icons.shopping_bag_outlined),
                            label: const Text('Start Shopping'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppDesignSystem.primary,
                              foregroundColor: AppDesignSystem.onPrimary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDesignSystem.spaceLG,
                                vertical: AppDesignSystem.spaceMD,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppDesignSystem.spaceMD,
                                ),
                              ),
                              elevation: 2,
                              shadowColor: AppDesignSystem.primary.withValues(
                                alpha: 0.3,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppDesignSystem.spaceMD),
                        TextButton.icon(
                          onPressed:
                              () => TabsScreen.navigateToTab(
                                context,
                                1,
                              ), // Navigate to categories
                          icon: const Icon(Icons.category_outlined),
                          label: const Text('Browse Categories'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppDesignSystem.primary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDesignSystem.spaceLG,
                              vertical: AppDesignSystem.spaceMD,
                            ),
                          ),
                        ),
                      ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWishlistContent(WishlistState wishlistState) {
    final availabilityNotice = ref.watch(wishlistValidationProvider).maybeWhen(
      data: (result) => result.isValid
          ? null
          : CartValidationBanner(validationResult: result),
      orElse: () => null,
    );
    // Check preview mode
    final authState = ref.watch(authServiceProvider);
    final isPreview =
        !authState.isAuthenticated ||
        authState.pendingRegistrationFee ||
        authState.hasLimitedAccess;

    // Limit items in preview mode
    final displayItems =
        isPreview ? wishlistState.items.take(6).toList() : wishlistState.items;

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(wishlistProvider.notifier).fetchWishlist();
      },
      color: AppDesignSystem.primary,
      child: CustomScrollView(
        slivers: [
          if (availabilityNotice != null)
            SliverToBoxAdapter(child: availabilityNotice),
          if (authState.hasLimitedAccess)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDesignSystem.spaceMD,
                  AppDesignSystem.spaceMD,
                  AppDesignSystem.spaceMD,
                  0,
                ),
                child: MudayGlassSurface(
                  borderRadius: 18,
                  blur: 0,
                  tintColor: Theme.of(context).brightness == Brightness.dark
                      ? MudayBrandTokens.champagne
                      : MudayBrandTokens.antiqueGold,
                  borderColor: Theme.of(context).brightness == Brightness.dark
                      ? MudayBrandTokens.champagne
                      : MudayBrandTokens.bronze,
                  tintOpacity: Theme.of(context).brightness == Brightness.dark
                      ? 0.13
                      : 0.12,
                  borderOpacity: 0.20,
                  shadow: false,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppDesignSystem.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.lock_outline,
                          color: AppDesignSystem.onPrimary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Wishlist preview mode',
                              style: AppDesignSystem.labelLarge.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'You can save items now. Moving them to your bag is available after account registration is complete.',
                              style: AppDesignSystem.bodySmall.copyWith(
                                color: AppDesignSystem.heading.withValues(alpha: 0.75),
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

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDesignSystem.spaceMD,
                AppDesignSystem.spaceMD,
                AppDesignSystem.spaceMD,
                0,
              ),
              child: Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed:
                      displayItems.isEmpty
                          ? null
                          : () {
                            if (authState.hasLimitedAccess) {
                              showRegistrationFeeModalSheet(context);
                              return;
                            }
                            _moveAllToCart();
                          },
                  icon: const Icon(Icons.shopping_bag_outlined),
                  label: const Text('Move All To Bag'),
                ),
              ),
            ),
          ),

          // Product grid
          SliverPadding(
            padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
            sliver: SliverToBoxAdapter(
              child: ProductSection(
                products: displayItems,
                isLoading: false,
                maxItems: displayItems.length,
                createCartItemCallback: (item) => item as CartItem,
                heroTagPrefix: 'wishlist',
                  onRestrictedTap: () {
                    showRegistrationFeeModalSheet(context);
                  },
                onRemoveFavorite: (product) {
                  _removeWithUndo(product as CartItem);
                },
              ),
            ),
          ),

          // Subscription Banner for Preview Mode
          if (isPreview && wishlistState.items.length > 6)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
                child: const SubscriptionBanner(
                  title: 'View All Wishlist Items',
                  message:
                      'Subscribe to view all your saved items and never miss out on your favorites.',
                ),
              ),
            ),

          // Bottom spacing
          const SliverToBoxAdapter(
            child: SizedBox(height: AppDesignSystem.spaceXL),
          ),
        ],
      ),
    );
  }

  void _showClearWishlistDialog() {
    showDialog(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text(
              'Clear Wishlist',
              style: AppDesignSystem.headlineSmall.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            content: Text(
              'Are you sure you want to remove all items from your wishlist? This action cannot be undone.',
              style: AppDesignSystem.bodyMedium,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: AppDesignSystem.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  ref.read(wishlistProvider.notifier).clearWishlist();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Wishlist cleared'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                child: Text(
                  'Clear All',
                  style: TextStyle(color: AppDesignSystem.error),
                ),
              ),
            ],
          ),
    );
  }

  Future<void> _moveAllToCart() async {
    final notifier = ref.read(wishlistProvider.notifier);
    final cartNotifier = ref.read(cartProviderNotifier.notifier);
    final items = List<CartItem>.from(ref.read(wishlistProvider).items);

    if (items.isEmpty) return;

    var moved = 0;
    var keptUnavailable = 0;

    for (final item in items) {
      final added = await cartNotifier.addToCart(item.copyWith(quantity: 1));
      if (!added) {
        keptUnavailable++;
        continue;
      }
      await notifier.removeFromWishlist(item.productId);
      moved++;
    }

    if (!mounted) return;
    final message = keptUnavailable > 0
        ? '$moved item(s) moved. $keptUnavailable item(s) could not be moved and remain saved in your wishlist.'
        : '$moved item(s) moved to your selection.';
    AppSnackBar.show(
      context,
      message: message,
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _shareWishlist() async {
    final items = ref.read(wishlistProvider).items;
    if (items.isEmpty) return;

    final names = items.take(8).map((item) => '- ${item.name}').join('\n');
    final suffix =
        items.length > 8 ? '\n...and ${items.length - 8} more item(s)' : '';

    final text = 'My MUDAY wishlist:\n\n$names$suffix';
    await ShareHelper.shareText(
      context: context,
      text: text,
      subject: 'My MUDAY Wishlist',
      title: 'Share Wishlist',
      copiedMessage: 'Wishlist copied to clipboard!',
      failureMessage: 'Unable to share wishlist right now. Please try again.',
    );
  }

  void _removeWithUndo(CartItem item) {
    final notifier = ref.read(wishlistProvider.notifier);

    // Remove from wishlist
    notifier.removeFromWishlist(item.productId);

    // Show non-stacking snackbar with undo
    AppSnackBar.showUndo(
      context,
      message: 'Removed "${item.name}" from wishlist',
      duration: const Duration(seconds: 3),
      onUndo: () async {
        await notifier.addToWishlist(item);
        if (mounted) {
          AppSnackBar.show(
            context,
            message: '"${item.name}" added back to wishlist',
            duration: const Duration(seconds: 2),
          );
        }
      },
    );
  }
}
