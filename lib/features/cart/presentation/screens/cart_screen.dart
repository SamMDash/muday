import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import '../providers/cart_provider.dart';
import '../widgets/cart_item_widget.dart';
import '../widgets/sticky_checkout_bar.dart';
import '../../../auth/services/auth_service.dart';
import '../../data/models/cart_item.dart';
import '../../../wishlist/presentation/providers/wishlist_provider.dart';
import '../../../shell/presentation/screens/tabs_screen.dart';
import '../../services/recommendations_service.dart';
import '../widgets/coupon_input_widget.dart';
import '../widgets/loading_widgets.dart';
import '../../../products/data/models/product.dart';
import 'package:zemen/shared/widgets/product_section.dart';
import 'package:zemen/features/cart/services/cart_validation_service.dart';
import 'package:zemen/features/cart/presentation/widgets/cart_validation_widgets.dart';
import 'package:zemen/shared/utils/app_snackbar.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(cartProviderNotifier.notifier).fetchCart();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProviderNotifier);
    final cartNotifier = ref.read(cartProviderNotifier.notifier);

    // Check preview mode
    final authState = ref.watch(authServiceProvider);
    final isPreview =
        !authState.isAuthenticated ||
        authState.pendingRegistrationFee ||
        authState.hasLimitedAccess;

    final isDesktopWeb =
        kIsWeb && MediaQuery.sizeOf(context).width >= 1024;

    if (isDesktopWeb) {
      return _buildDesktopLayout(context, cartState, cartNotifier, isPreview);
    }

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

          // Main scrollable content with pull-to-refresh
          SafeArea(
            child: RefreshIndicator(
              onRefresh: () async {
                await cartNotifier.fetchCart();
              },
              child: CustomScrollView(
                slivers: [
                  // App Bar with Glassmorphism
                  SliverAppBar(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    floating: true,
                    pinned: true,
                    automaticallyImplyLeading: false,
                    flexibleSpace: ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.transparent,
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      cartState.items.isEmpty
                          ? 'CURATED BAG'
                          : 'CURATED BAG (${cartState.items.length})',
                      style: AppDesignSystem.titleMedium.copyWith(
                        color: AppDesignSystem.warmBrown,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        fontSize: 18,
                      ),
                    ),
                    centerTitle: true,
                    actions: [
                      // Clean cart button redesigned
                      if (cartState.items.isNotEmpty)
                        IconButton(
                          onPressed: () async {
                            final shouldClear = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                backgroundColor: AppDesignSystem.warmCream,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                title: Text(
                                  'Clear Selection',
                                  style: AppDesignSystem.titleMedium,
                                ),
                                content: Text(
                                  'Would you like to empty your curated selection?',
                                  style: AppDesignSystem.bodyMedium,
                                ),
                                actions: [
                                  TextButton(
                                    onPressed:
                                        () => Navigator.of(context).pop(false),
                                    child: Text(
                                      'Keep',
                                      style: TextStyle(
                                        color: AppDesignSystem.warmBrown,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed:
                                        () => Navigator.of(context).pop(true),
                                    child: const Text(
                                      'Clear',
                                      style: TextStyle(
                                        color: AppDesignSystem.error,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                            if (shouldClear == true) {
                              await cartNotifier.clearCart();
                            }
                          },
                          icon: const Icon(
                            Icons.delete_sweep_rounded,
                            color: AppDesignSystem.warmBrown,
                          ),
                          tooltip: 'Clear Cart',
                        ),
                      const SizedBox(width: 8),
                    ],
                  ),
                // Cart content
                cartState.items.isEmpty
                    ? _buildEmptyCartSliver()
                    : _buildCartContentSliver(cartState, cartNotifier),

                // Show error widget if there's an error, regardless of cart state
                if (cartState.error != null)
                  SliverToBoxAdapter(
                    child: CartErrorWidget(
                      error: cartState.error!,
                      onRetry: () => cartNotifier.fetchCart(),
                    ),
                  ),



                  // Bottom padding for checkout bar (only when cart has items)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height:
                          cartState.items.isNotEmpty
                              ? 100
                              : 20, // Reduced from 120 to 100 since checkout bar is now shorter
                    ), // Space for sticky checkout bar or just padding
                  ),
                ],
              ),
            ),
          ),

          // Sticky checkout bar at bottom
          if (cartState.items.isNotEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: StickyCheckoutBar(
                total: cartState.total,
                subtotal: cartState.subtotal,
                discountAmount: cartState.discountAmount,
                onCheckout: () => _handleCheckout(context),
              ),
            ),
        ],
      ),
    );
  }

  void _handleCheckout(BuildContext context) {
    final validationAsync = ref.read(cartValidationProvider);
    validationAsync.when(
      data: (result) {
        if (result.isValid) {
          _showSellerContactNotice(context);
        } else {
          AppSnackBar.showError(
            context,
            message:
                'Please resolve stock warnings in your bag before checking out.',
          );
        }
      },
      loading: () {
        AppSnackBar.showInfo(
          context,
          message: 'Validating stock, please wait...',
        );
      },
      error: (err, stack) {
        _showSellerContactNotice(context);
      },
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    CartState cartState,
    CartNotifier cartNotifier,
    bool isPreview,
  ) {
    final authState = ref.watch(authServiceProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background Pattern Layer (matching mobile exactly)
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
                // Top Web Header
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Row(
                    children: [
                      Text(
                        cartState.items.isEmpty
                            ? 'CURATED BAG'
                            : 'CURATED BAG (${cartState.items.length})',
                        style: AppDesignSystem.titleMedium.copyWith(
                          color: AppDesignSystem.warmBrown,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          fontSize: 20,
                        ),
                      ),
                      const Spacer(),
                      if (cartState.items.isNotEmpty)
                        TextButton.icon(
                          onPressed: () async {
                            final shouldClear = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                backgroundColor: AppDesignSystem.warmCream,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                title: Text(
                                  'Clear Selection',
                                  style: AppDesignSystem.titleMedium,
                                ),
                                content: Text(
                                  'Would you like to empty your curated selection?',
                                  style: AppDesignSystem.bodyMedium,
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(false),
                                    child: Text(
                                      'Keep',
                                      style: TextStyle(color: AppDesignSystem.warmBrown),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(true),
                                    child: const Text(
                                      'Clear',
                                      style: TextStyle(color: AppDesignSystem.error),
                                    ),
                                  ),
                                ],
                              ),
                            );
                            if (shouldClear == true) {
                              await cartNotifier.clearCart();
                            }
                          },
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 18,
                            color: AppDesignSystem.warmBrown,
                          ),
                          label: Text(
                            'Clear Bag',
                            style: TextStyle(color: AppDesignSystem.warmBrown),
                          ),
                        ),
                    ],
                  ),
                ),
                Divider(
                  color: AppDesignSystem.warmBrown.withValues(alpha: 0.15),
                  height: 1,
                ),

                // Main Content
                Expanded(
                  child: cartState.items.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            child: _buildEmptyCartContent(context),
                          ),
                        )
                      : SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              WebLayout.constrain(
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32.0,
                                    vertical: 24.0,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Left Column: Items + Coupon + Recommendations
                                      Expanded(
                                        flex: 65,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            _buildFreeShippingMeter(
                                              cartState.subtotal,
                                            ),
                                            const SizedBox(height: 18),
                                            // Validation Banner
                                            _buildValidationBanner(ref),

                                            // Cart Items
                                            ...cartState.items.map<Widget>(
                                              (item) =>
                                                  CartItemWidget(item: item),
                                            ),

                                            const SizedBox(height: 16),
                                            const CouponInputWidget(),
                                            const SizedBox(height: 24),

                                      // Tab bar and recommendations
                                      if (!authState.hasLimitedAccess &&
                                          !authState.pendingRegistrationFee) ...[
                                        TabBar(
                                          controller: _tabController,
                                          labelColor: AppDesignSystem.warmBrown,
                                          unselectedLabelColor: AppDesignSystem
                                              .warmBrown
                                              .withValues(alpha: 0.5),
                                          indicatorColor: AppDesignSystem.warmGold,
                                          indicatorWeight: 3,
                                          labelStyle: AppDesignSystem.labelMedium
                                              .copyWith(fontWeight: FontWeight.w800),
                                          unselectedLabelStyle:
                                              AppDesignSystem.labelMedium,
                                          tabs: const [
                                            Tab(text: 'Favorites'),
                                            Tab(text: 'Add-Ons'),
                                            Tab(text: 'Recommended'),
                                          ],
                                        ),
                                        SizedBox(
                                          height: _getRecommendationPanelHeight(context),
                                          child: TabBarView(
                                            controller: _tabController,
                                            children: [
                                              _buildFavoritesTab(),
                                              _buildAddOnsTab(),
                                              _buildRecommendedTab(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                              const SizedBox(width: 24),

                              // Right Column: Order Summary Panel
                              SizedBox(
                                width: 360,
                                child: Container(
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppDesignSystem.warmBrown
                                          .withValues(alpha: 0.15),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppDesignSystem.warmBrown
                                            .withValues(alpha: 0.08),
                                        blurRadius: 16,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        'Order Summary',
                                        style: AppDesignSystem.titleMedium.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: AppDesignSystem.warmBrown,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Subtotal (${cartState.items.length} items)',
                                            style: AppDesignSystem.bodyMedium.copyWith(
                                              color: AppDesignSystem.onSurfaceVariant,
                                            ),
                                          ),
                                          Text(
                                            'ETB ${cartState.subtotal.toStringAsFixed(2)}',
                                            style: AppDesignSystem.bodyMedium.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: AppDesignSystem.warmBrown,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (cartState.discountAmount > 0) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Discount',
                                              style: AppDesignSystem.bodyMedium.copyWith(
                                                color: AppDesignSystem.success,
                                              ),
                                            ),
                                            Text(
                                              '-ETB ${cartState.discountAmount.toStringAsFixed(2)}',
                                              style: AppDesignSystem.bodyMedium.copyWith(
                                                color: AppDesignSystem.success,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                      const SizedBox(height: 16),
                                      Divider(
                                        color: AppDesignSystem.warmBrown
                                            .withValues(alpha: 0.15),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Total',
                                            style: AppDesignSystem.titleMedium.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: AppDesignSystem.warmBrown,
                                            ),
                                          ),
                                          Text(
                                            'ETB ${cartState.total.toStringAsFixed(2)}',
                                            style: AppDesignSystem.titleMedium.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: AppDesignSystem.warmBrown,
                                              fontSize: 20,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 24),
                                      SizedBox(
                                        height: 48,
                                        child: ElevatedButton(
                                          onPressed: () => _handleCheckout(context),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppDesignSystem.warmBrown,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            elevation: 0,
                                          ),
                                          child: const Text(
                                            'Proceed to Checkout',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.shield_outlined,
                                            size: 16,
                                            color: AppDesignSystem.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Direct contact with verified seller',
                                            style: AppDesignSystem.bodySmall.copyWith(
                                              color: AppDesignSystem.onSurfaceVariant,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 48),
                      const WebFooter(),
                    ],
                  ),
                ),
              ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFreeShippingMeter(double subtotal) {
    const threshold = 2500.0;
    final progress = (subtotal / threshold).clamp(0.0, 1.0);
    final remaining = (threshold - subtotal).clamp(0.0, threshold);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppDesignSystem.warmBrown.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                progress >= 1.0 ? Icons.check_circle : Icons.local_shipping_outlined,
                size: 18,
                color: progress >= 1.0 ? Colors.green : AppDesignSystem.warmBrown,
              ),
              const SizedBox(width: 8),
              Text(
                progress >= 1.0
                    ? '🎉 YOU UNLOCKED FREE DELIVERY!'
                    : 'Add ETB ${remaining.toStringAsFixed(0)} more for FREE DELIVERY!',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(
                progress >= 1.0 ? Colors.green : AppDesignSystem.warmGold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCartContent(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 400),
      padding: const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceXL),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.8),
              border: Border.all(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              size: 48,
              color: AppDesignSystem.warmBrown,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Your Bag is Empty',
            style: AppDesignSystem.titleMedium.copyWith(
              color: AppDesignSystem.warmBrown,
              fontWeight: FontWeight.w800,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Discover authentic Ethiopian fashion and curate your personal collection.',
            textAlign: TextAlign.center,
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => TabsScreen.navigateToTab(context, 1),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppDesignSystem.warmBrown,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: const Text(
              'Explore Collection',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _showSellerContactNotice(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Purchase directly from the seller'),
        content: const Text(
          'MUDAY does not support in-app purchases. Please contact each seller directly to confirm availability, agree on the price, arrange payment, and organize delivery.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  double _getRecommendationPanelHeight(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;

    if (isMobile) {
      return screenHeight * 0.62;
    }
    return screenHeight * 0.58;
  }

  Widget _buildEmptyCartSliver() {
    return SliverToBoxAdapter(
      child: Builder(
        builder: (context) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.6,
            padding: const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceXL),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.all(AppDesignSystem.space2XL),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                        border: Border.all(
                          color: Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
                            decoration: BoxDecoration(
                              color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.shopping_bag_outlined,
                              size: 64,
                              color: AppDesignSystem.warmGold,
                            ),
                          ),
                          const SizedBox(height: AppDesignSystem.spaceXL),
                          Text(
                            'Your bag is feeling lonely',
                            style: AppDesignSystem.titleLarge.copyWith(
                              color: AppDesignSystem.warmBrown,
                              fontWeight: FontWeight.w800,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppDesignSystem.spaceSM),
                          Text(
                            'Ready to add some cultural elegance to your collection?',
                            style: AppDesignSystem.bodyMedium.copyWith(
                              color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppDesignSystem.space2XL),
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppDesignSystem.warmGold, Color(0xFFE5C158)],
                                ),
                                borderRadius: BorderRadius.circular(27),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ElevatedButton(
                                onPressed: () => TabsScreen.navigateToTab(context, 0),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
                                ),
                                child: Text(
                                  'Explore Collection',
                                  style: AppDesignSystem.labelLarge.copyWith(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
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
        },
      ),
    );
  }

  // Cart content as sliver
  Widget _buildCartContentSliver(
    CartState cartState,
    CartNotifier cartNotifier,
  ) {
    final authState = ref.watch(authServiceProvider);

    return SliverList(
      delegate: SliverChildListDelegate([
        // Loading indicator
        if (cartState.isLoading)
          ...List.generate(3, (index) => const CartItemShimmer()),

        // Validation Banner
        _buildValidationBanner(ref),



        // Cart items
        ...cartState.items.map<Widget>((item) => CartItemWidget(item: item)),

        // Coupon input widget
        if (cartState.items.isNotEmpty) const CouponInputWidget(),

        const SizedBox(height: 16),

        // Tab bar and product recommendations — only for paid users
        if (!authState.hasLimitedAccess && !authState.pendingRegistrationFee) ...[
          // Tab bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: TabBar(
              controller: _tabController,
              labelColor: AppDesignSystem.warmBrown,
              unselectedLabelColor: AppDesignSystem.warmBrown.withValues(alpha: 0.5),
              indicatorColor: AppDesignSystem.warmGold,
              indicatorWeight: 3,
              labelStyle: AppDesignSystem.labelMedium.copyWith(fontWeight: FontWeight.w800),
              unselectedLabelStyle: AppDesignSystem.labelMedium,
              tabs: const [
                Tab(text: 'Favorites'),
                Tab(text: 'Add-Ons'),
                Tab(text: 'Recommended'),
              ],
            ),
          ),

          // Tab content
          SizedBox(
            height: _getRecommendationPanelHeight(context),
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildFavoritesTab(),
                _buildAddOnsTab(),
                _buildRecommendedTab(),
              ],
            ),
          ),
        ],
      ]),
    );
  }

  /// Build favorites tab using wishlist data (same pattern as wishlist screen)
  Widget _buildFavoritesTab() {
    final wishlistState = ref.watch(wishlistProvider);

    if (wishlistState.error != null) {
      return CartErrorWidget(
        error: wishlistState.error!,
        onRetry: () {
          // Retry wishlist fetch
        },
      );
    }

    if (wishlistState.items.isEmpty) {
      return const EmptyRecommendationsWidget(
        message:
            'No favorites yet\nAdd items to your wishlist to see them here',
        icon: Icons.favorite_border,
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProductSection(
        products: wishlistState.items,
        isLoading: wishlistState.isLoading,
        heroTagPrefix: 'cart_favorites',
        createCartItemCallback: _createCartItemFromProduct,
      ),
    );
  }

  /// Build add-ons tab using smart recommendations
  Widget _buildAddOnsTab() {
    final cartState = ref.watch(cartProviderNotifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProductSection(
        futureProducts: ref
            .read(recommendationsServiceProvider)
            .getAddOns(cartState.items),
        heroTagPrefix: 'cart_addons',
        createCartItemCallback: _createCartItemFromProduct,
        emptyMessage: 'No add-ons available for your cart',
      ),
    );
  }

  /// Build recommended tab using smart recommendations
  Widget _buildRecommendedTab() {
    final cartState = ref.watch(cartProviderNotifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProductSection(
        futureProducts: ref
            .read(recommendationsServiceProvider)
            .getRecommendationsForCart(cartState.items),
        heroTagPrefix: 'cart_recommended',
        createCartItemCallback: _createCartItemFromProduct,
        emptyMessage: 'No recommendations available',
      ),
    );
  }

  /// Convert Product to CartItem for adding to cart
  CartItem _createCartItemFromProduct(dynamic product) {
    // If it's already a CartItem, return it as-is
    if (product is CartItem) {
      return product;
    }

    // Otherwise, convert Product to CartItem
    final realProduct = product as Product;

    return CartItem(
      id: realProduct.id,
      productId: realProduct.id,
      name: realProduct.name,
      price: realProduct.price,
      quantity: 1,
      imageUrl: realProduct.images.isNotEmpty ? realProduct.images[0] : '',
      description: realProduct.description,
      category: realProduct.category,
      color: const <String>[],
      images: realProduct.images,
      brand: realProduct.brand,
      countInStock: realProduct.countInStock,
      numReviews: realProduct.numReviews,
      rating: realProduct.rating,
      manufacturer: realProduct.manufacturer,
      discount: realProduct.discount ?? 0.0,
      isNew: realProduct.isNew,
    );
  }

  Widget _buildValidationBanner(WidgetRef ref) {
    final validationAsync = ref.watch(cartValidationProvider);
    return validationAsync.maybeWhen(
      data: (result) {
        if (result.isValid) return const SizedBox.shrink();
        return CartValidationBanner(
          validationResult: result,
          onFixQuantities: () async {
            // Auto-adjust quantities for all exceeded/out of stock items
            final cartNotifier = ref.read(cartProviderNotifier.notifier);
            for (final invalid in result.invalidItems) {
              if (invalid.isOutOfStock) {
                await cartNotifier.removeFromCart(invalid.item.productId);
              } else if (invalid.exceedsStock) {
                // We want to update quantity to available stock
                await cartNotifier.updateQuantity(
                  invalid.item.productId,
                  invalid.availableStock,
                );
              }
            }
            // Trigger validation fetch again
            ref.invalidate(cartValidationProvider);
          },
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
