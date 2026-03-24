
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/products/presentation/providers/recently_viewed_provider.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:shimmer/shimmer.dart';
import 'package:logger/logger.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';

import 'package:zemen/features/reviews/presentation/reviews/reviews_section.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/sellers/presentation/widgets/trust_indicators.dart';
import 'package:zemen/features/reviews/presentation/review_card.dart';
import 'package:zemen/shared/models/review.dart' as shared_review;
import 'package:zemen/features/products/data/models/review.dart' as product_review;
import 'package:zemen/features/subscription/presentation/widgets/subscription_banner.dart';


Widget _buildModernProductDetailSection(BuildContext context, Product product) {


  return Card(
    margin: const EdgeInsets.all(16),
    elevation: 4,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Title & Brand
          Text(product.name, style: AppDesignSystem.headlineMedium.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (product.brand.isNotEmpty)
            Text(product.brand, style: AppDesignSystem.bodyLarge.copyWith(color: AppDesignSystem.primary)),
          const SizedBox(height: 16),

          // Price & Discount
          Row(
            children: [
              PriceDisplay(product.finalPrice, sourceCurrency: product.currency, style: AppDesignSystem.displaySmall.copyWith(fontWeight: FontWeight.bold)),
              if (product.discountPercentage > 0) ...[
                const SizedBox(width: 8),
                PriceDisplay(product.price, sourceCurrency: product.currency, style: AppDesignSystem.bodyMedium.copyWith(decoration: TextDecoration.lineThrough, color: AppDesignSystem.onSurfaceVariant)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('-${product.discountPercentage.toStringAsFixed(0)}%', style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.error)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // Trust Indicators
          ProductTrustIndicators(
            rating: product.rating,
            reviewCount: product.numReviews,
            isAuthentic: true,
            hasWarranty: product.isVerifiedSeller,
            isFreeShipping: product.discountPercentage >= 20,
            isFastDelivery: product.isNewArrival || product.isBestseller,
            isBestseller: product.isBestseller,
          ),
          const SizedBox(height: 16),




          // Quantity Selector
          Row(
            children: [
              Text(
                'Quantity',
                style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: AppDesignSystem.outline),
                  borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove),
                      onPressed: () {}, // TODO: connect to quantity logic
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: const Text('1', style: AppDesignSystem.bodyLarge), // TODO: bind to quantity
                    ),
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () {}, // TODO: connect to quantity logic
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Call and Chat buttons (always visible, below quantity)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: product.sellerPhone != null && product.sellerPhone!.isNotEmpty
                      ? () {
                          final phone = product.sellerPhone!;
                          final uri = Uri.parse('tel:$phone');
                          launchUrl(uri);
                        }
                      : null,
                  icon: const Icon(Icons.call, size: 16),
                  label: const Text('Call'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(60, 40), padding: const EdgeInsets.symmetric(horizontal: 8)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    // TODO: Implement chat seller logic
                  },
                  icon: const Icon(Icons.chat_bubble_outline, size: 16),
                  label: const Text('Chat'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(60, 40), padding: const EdgeInsets.symmetric(horizontal: 8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: product.countInStock > 0 ? () {} : null,
                  icon: const Icon(Icons.shopping_cart_outlined),
                  label: const Text('Add to Cart'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppDesignSystem.primary,
                    side: BorderSide(color: AppDesignSystem.primary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: product.countInStock > 0 ? () {} : null,
                  icon: const Icon(Icons.flash_on_outlined),
                  label: const Text('Buy Now'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppDesignSystem.primary,
                    foregroundColor: AppDesignSystem.onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.favorite_border),
                tooltip: 'Add to Wishlist',
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.share),
                tooltip: 'Share',
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Seller Info
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.outline.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Seller Information', style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(product.sellerName ?? 'Unknown Seller', style: AppDesignSystem.bodyLarge.copyWith(fontWeight: FontWeight.w600)),
                if (product.sellerPhone != null && product.sellerPhone!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 16),
                      const SizedBox(width: 4),
                      Text(product.sellerPhone!),
                    ],
                  ),
                ],
                if (product.sellerWebsite != null && product.sellerWebsite!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.language_outlined, size: 16),
                      const SizedBox(width: 4),
                      Text(product.sellerWebsite!),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Expandable Sections (Description, Specifications, Shipping)
          ExpansionTile(
            title: Text('Product Description', style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.bold)),
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(product.description, style: AppDesignSystem.bodyMedium.copyWith(height: 1.5)),
              ),
            ],
          ),
          ExpansionTile(
            title: Text('Specifications', style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.bold)),
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text('Material: ${product.material}\nStyle: ${product.style}'),
              ),
            ],
          ),
          ExpansionTile(
            title: Text('Shipping & Returns', style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.bold)),
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text('We offer free returns within 30 days. Delivery times may vary based on location.'),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Reviews Preview
          Text('Customer Reviews', style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ReviewsSection(productId: product.id),
        ],
      ),
    ),
  );
}



class ProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;
  final String? heroTag;

  const ProductDetailScreen({super.key, required this.productId, this.heroTag});

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

/// Enhanced Product Detail Screen with comprehensive trust indicators
class EnhancedProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;

  const EnhancedProductDetailScreen({super.key, required this.productId});

  @override
  ConsumerState<EnhancedProductDetailScreen> createState() =>
      _EnhancedProductDetailScreenState();
}

class _EnhancedProductDetailScreenState
    extends ConsumerState<EnhancedProductDetailScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  int _currentImageIndex = 0;


  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Mock product data - replace with actual provider
    final product = _getMockProduct();

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: CustomScrollView(
        slivers: [
          // Product images app bar
          _buildProductImagesAppBar(product),

          // Product information
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product header with trust indicators
                _buildProductHeader(product),

                SizedBox(height: AppDesignSystem.spaceMD),

                // Seller information with trust indicators
                _buildSellerSection(product),

                SizedBox(height: AppDesignSystem.spaceMD),

                // Product details tabs
                _buildProductDetailsTabs(product),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomActions(product),
    );
  }

  Widget _buildProductImagesAppBar(Product product) {
    return SliverAppBar(
      expandedHeight: 400,
      pinned: true,
      backgroundColor: AppDesignSystem.surface,
      leading: IconButton(
        icon: Container(
          padding: EdgeInsets.all(AppDesignSystem.spaceXS),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.9),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppDesignSystem.shadow.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            Icons.arrow_back_ios,
            color: AppDesignSystem.onSurface,
            size: 18,
          ),
        ),
        onPressed: () => context.pop(),
      ),
      actions: [
        IconButton(
          icon: Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceXS),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Consumer(
              builder: (context, ref, child) {
                final wishlistState = ref.watch(wishlistProvider);
                final isInWishlist = wishlistState.isInWishlist(product.id);
                return Icon(
                  isInWishlist ? Icons.favorite : Icons.favorite_border,
                  color:
                      isInWishlist
                          ? AppDesignSystem.error
                          : AppDesignSystem.onSurface,
                  size: 18,
                );
              },
            ),
          ),
          onPressed: () {
            final wishlistNotifier = ref.read(wishlistProvider.notifier);
            final isInWishlist = ref
                .read(wishlistProvider)
                .isInWishlist(product.id);
            if (isInWishlist) {
              wishlistNotifier.removeFromWishlist(product.id);
            } else {
              wishlistNotifier.addToWishlist(
                ProductGrid.createDefaultCartItem(product),
              );
            }
          },
        ),
        IconButton(
          icon: Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceXS),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.share,
              color: AppDesignSystem.onSurface,
              size: 18,
            ),
          ),
          onPressed: () {
            SharePlus.instance.share(
              ShareParams(
                text:
                    'Check out this amazing product!\n\n${product.name}\nPrice: ${product.finalPrice.toStringAsFixed(2)} Birr\n\n${product.description}',
                subject: product.name,
              ),
            );
          },
        ),
        SizedBox(width: AppDesignSystem.spaceSM),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Image carousel
            PageView.builder(
              itemCount: product.images.length,
              onPageChanged: (index) {
                setState(() {
                  _currentImageIndex = index;
                });
              },
              itemBuilder: (context, index) {
                return CachedNetworkImage(
                  imageUrl: normalizeImageUrlForDisplay(product.images[index]),
                  fit: BoxFit.cover,
                  placeholder:
                      (context, url) =>
                          Container(color: AppDesignSystem.surfaceVariant),
                  errorWidget:
                      (context, url, err) =>
                          Container(color: AppDesignSystem.surfaceVariant),
                );
              },
            ),

            // Page indicators - optimized to avoid rebuilding on every frame
            if (product.images.length > 1)
              Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    product.images.length,
                    (index) => Container(
                      width: _currentImageIndex == index ? 24 : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color:
                            _currentImageIndex == index
                                ? AppDesignSystem.primary
                                : AppDesignSystem.surfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),

            // Discount badge
            if (product.discountPercentage > 0)
              Positioned(
                top: 80,
                left: 20,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceSM,
                    vertical: AppDesignSystem.spaceXS,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.error.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                  ),
                  child: Text(
                    '${product.discountPercentage.toInt()}% OFF',
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.onError,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductHeader(Product product) {
    // Removed unused variables: hasWarranty, isFreeShipping, isFastDelivery

    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceLG),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDesignSystem.space4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product name and brand
          Text(
            product.name,
            style: AppDesignSystem.headlineSmall.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),

          SizedBox(height: AppDesignSystem.spaceXS),

          Text(
            product.brand,
            style: AppDesignSystem.bodyLarge.copyWith(
              color: AppDesignSystem.primary,
              fontWeight: FontWeight.w600,
            ),
          ),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Rating and reviews - optimized with cached star widget
          Row(
            children: [
              _buildStarRating(product.rating),
              SizedBox(width: AppDesignSystem.spaceXS),
              Text(
                '${product.rating.toStringAsFixed(1)} (${product.reviewCount} reviews)',
                style: AppDesignSystem.bodyMedium.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Seller Info with Call and Chat
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.outline.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Seller Information', style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(product.sellerName ?? 'Unknown Seller', style: AppDesignSystem.bodyLarge.copyWith(fontWeight: FontWeight.w600)),
                if (product.sellerPhone != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 16),
                      const SizedBox(width: 4),
                      Text(product.sellerPhone!),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          final phone = product.sellerPhone!;
                          final uri = Uri.parse('tel:$phone');
                          launchUrl(uri);
                        },
                        icon: const Icon(Icons.call, size: 16),
                        label: const Text('Call'),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(60, 32), padding: const EdgeInsets.symmetric(horizontal: 8)),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          // TODO: Implement chat seller logic
                        },
                        icon: const Icon(Icons.chat_bubble_outline, size: 16),
                        label: const Text('Chat'),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(60, 32), padding: const EdgeInsets.symmetric(horizontal: 8)),
                      ),
                    ],
                  ),
                ],
                if (product.sellerWebsite != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.language_outlined, size: 16),
                      const SizedBox(width: 4),
                      Text(product.sellerWebsite!),
                    ],
                  ),
                ],
              ],
            ),

          ),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Quantity selector (removed duplicate call)
        ],
      ),
    );
  }

  Widget _buildSellerSection(Product product) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceMD),
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.space3),
        border: Border.all(color: AppDesignSystem.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppDesignSystem.surfaceVariant,
                child: Text(
                  (product.sellerName?.isNotEmpty ?? false)
                      ? product.sellerName!.substring(0, 1)
                      : 'S',
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.sellerName ?? 'Unknown Seller',
                      style: AppDesignSystem.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: AppDesignSystem.spaceXS),
                    Text(
                      '${product.rating.toStringAsFixed(1)} (${product.numReviews})',
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: () {
                  // View store
                },
                child: Text('View Store'),
              ),
            ],
          ),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Seller trust indicators
          TrustIndicators(
            isVerified: product.isVerifiedSeller,
            rating: product.rating,
            reviewCount: product.numReviews,
            completedOrders: 15420,
            hasReturnPolicy: true,
            hasSecurePayment: true,
            showDetailed: false,
          ),
        ],
      ),
    );
  }

  Widget _buildProductDetailsTabs(Product product) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.space3),
        border: Border.all(color: AppDesignSystem.outline),
      ),
      child: Column(
        children: [
          // Tab bar
          Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppDesignSystem.outline),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: AppDesignSystem.primary,
              unselectedLabelColor: AppDesignSystem.onSurfaceVariant,
              indicatorColor: AppDesignSystem.primary,
              tabs: [
                Tab(text: 'Description'),
                Tab(text: 'Reviews'),
                Tab(text: 'Shipping'),
              ],
            ),
          ),

          // Tab content
          SizedBox(
            height: 400,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildDescriptionTab(product),
                _buildReviewsTab(product),
                _buildShippingTab(product),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionTab(Product product) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Product Description',
            style: AppDesignSystem.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          Text(
            product.description,
            style: AppDesignSystem.bodyMedium.copyWith(height: 1.5),
          ),

        ],
      ),
    );
  }

  Widget _buildReviewsTab(Product product) {
    final reviews = _getMockReviews();

    return SingleChildScrollView(
      child: Column(
        children: [
          // Review summary
          Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            child: ReviewSummary(
              averageRating: product.rating,
              totalReviews: product.reviewCount,
              ratingDistribution: {5: 120, 4: 40, 3: 10, 2: 12, 1: 2},
              verifiedPurchasePercentage: 0.89,
            ),
          ),

          // Reviews list
          ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: reviews.length,
            itemBuilder: (context, index) {
              final r = reviews[index];
              // Convert shared review model to product review model expected by ReviewCard
              final productReview = product_review.Review(
                id: r.id,
                userId: r.userId,
                userName: r.userName,
                productId: product.id,
                rating: r.rating,
                title: r.title,
                comment: r.comment,
                userImage: r.userImage,
                createdAt: r.createdAt,
                updatedAt: r.updatedAt,
                helpfulCount: r.helpfulCount,
                isHelpful: r.isHelpful,
                isVerifiedPurchase: r.isVerifiedPurchase,
              );

              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.spaceLG,
                  vertical: AppDesignSystem.spaceXS,
                ),
                child: ReviewCard(review: productReview),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildShippingTab(Product product) {
    final isFreeShipping = product.discountPercentage >= 20;

    return SingleChildScrollView(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildShippingOption(
            icon: Icons.local_shipping,
            title: 'Standard Shipping',
            subtitle: '5-7 business days',
            price: isFreeShipping ? 'Free' : '\$5.99',
            isRecommended: isFreeShipping,
          ),

          SizedBox(height: AppDesignSystem.spaceMD),

          _buildShippingOption(
            icon: Icons.speed,
            title: 'Express Shipping',
            subtitle: '2-3 business days',
            price: '\$12.99',
            isRecommended: false,
          ),

          SizedBox(height: AppDesignSystem.spaceMD),

          _buildShippingOption(
            icon: Icons.flash_on,
            title: 'Next Day Delivery',
            subtitle: '1 business day',
            price: '\$24.99',
            isRecommended: false,
          ),

          SizedBox(height: AppDesignSystem.spaceLG),

          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            decoration: BoxDecoration(
              color: AppDesignSystem.info.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
              border: Border.all(
                color: AppDesignSystem.info.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Shipping & Returns',
                  style: AppDesignSystem.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: AppDesignSystem.spaceSM),
                Text(
                  'We offer free returns within 30 days. Delivery times may vary based on location.',
                  style: AppDesignSystem.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Removed unused _buildQuantitySelector method

  Widget _buildShippingOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required String price,
    required bool isRecommended,
  }) {
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color:
            isRecommended
                ? AppDesignSystem.primary.withValues(alpha: 0.05)
                : AppDesignSystem.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDesignSystem.space2),
        border: Border.all(
          color:
              isRecommended ? AppDesignSystem.primary : AppDesignSystem.outline,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color:
                isRecommended
                    ? AppDesignSystem.primary
                    : AppDesignSystem.onSurfaceVariant,
            size: AppDesignSystem.iconSizeMD,
          ),
          SizedBox(width: AppDesignSystem.spaceMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: AppDesignSystem.spaceXS),
                Text(
                  subtitle,
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            price,
            style: AppDesignSystem.bodyLarge.copyWith(
              fontWeight: FontWeight.bold,
              color:
                  price == 'Free'
                      ? AppDesignSystem.success
                      : AppDesignSystem.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(Product product) {
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        border: Border(top: BorderSide(color: AppDesignSystem.outline)),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.shadow.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: OutlinedButton.icon(
                onPressed: () {},
                icon: Icon(Icons.chat_bubble_outline),
                label: Text('Message Seller'),
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceSM),
            Expanded(
              flex: 3,
              child: FilledButton.icon(
                onPressed: product.countInStock > 0 ? () {} : null,
                icon: Icon(Icons.shopping_cart),
                label: Text('Add to Cart'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Mock data methods
  Product _getMockProduct() {
    return Product(
      id: widget.productId,
      name: 'Premium Wireless Bluetooth Headphones',
      description:
          'Experience crystal-clear audio with our premium wireless headphones featuring advanced noise cancellation technology, 30-hour battery life, and premium comfort padding.',
      price: 199.99,
      originalPrice: 249.99,
      category: 'Electronics',
      brand: 'AudioTech Pro',
      images: [
        'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=500',
        'https://images.unsplash.com/photo-1484704849700-f032a568e944?w=500',
        'https://images.unsplash.com/photo-1524678606370-a47ad25cb82a?w=500',
      ],
      countInStock: 25,
      rating: 4.7,
      numReviews: 184,
      manufacturer: 'AudioTech Pro',
      pricingStrategy: 'fixed',
      reviews: [],
      status: 'active',
      discount: 50.0,
      sellerName: 'Premium Electronics Store',
      sellerPhone: '+1-555-0100',
      isVerifiedSeller: true,
      isNewArrival: false,
      isBestseller: true,
    );
  }

  List<shared_review.Review> _getMockReviews() {
    final product = _getMockProduct();
    return [
      shared_review.Review(
        id: '1',
        userId: 'user_1',
        userName: 'Sarah Johnson',
        productId: product.id,
        rating: 5.0,
        title: 'Excellent headphones, worth every penny!',
        comment:
            'Amazing sound quality! The noise cancellation works perfectly and the battery life is exactly as advertised. Comfortable to wear for long periods.',
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        updatedAt: DateTime.now().subtract(const Duration(days: 2)),
        isVerifiedPurchase: true,
        helpfulCount: 23,
        isHelpful: false,
      ),
      shared_review.Review(
        id: '2',
        userId: 'user_2',
        userName: 'Michael Chen',
        productId: product.id,
        rating: 4.0,
        title: 'Good headphones overall',
        comment:
            'Good headphones overall, but the noise cancellation could be better. Sound quality is great though.',
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
        updatedAt: DateTime.now().subtract(const Duration(days: 5)),
        isVerifiedPurchase: true,
        helpfulCount: 12,
        isHelpful: false,
      ),
      shared_review.Review(
        id: '3',
        userId: 'user_3',
        userName: 'Emily Davis',
        productId: product.id,
        rating: 5.0,
        title: 'Perfect for daily commute',
        comment:
            'Love these headphones! Perfect for my daily commute. The quick charge feature is a game changer.',
        createdAt: DateTime.now().subtract(const Duration(days: 8)),
        updatedAt: DateTime.now().subtract(const Duration(days: 8)),
        isVerifiedPurchase: true,
        helpfulCount: 18,
        isHelpful: false,
      ),
    ];
  }

  /// Optimized star rating widget to avoid rebuilding on every frame
  Widget _buildStarRating(double rating) {
    final roundedRating = rating.round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Icon(
          Icons.star,
          size: 16,
          color:
              index < roundedRating
                  ? AppDesignSystem.primary
                  : AppDesignSystem.onSurfaceVariant,
        );
      }),
    );
  }
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen>
  {
  final ProductService _productService = ProductService();
  int _currentImageIndex = 0;
  int selectedColorIndex = 0;
  int quantity = 1;
  late Future<Product> _productFuture;
  late Future<List<Product>> _relatedProductsFuture = Future.value([]);

  @override
  void initState() {
    super.initState();
    _productFuture = _fetchProductDetails();
    _initRelatedProducts();
    // Add to recently viewed when product details load
    _productFuture.then((product) {
      // Add to recently viewed products
      ref.read(recentlyViewedProvider.notifier).addProduct(product);
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _initRelatedProducts() async {
    var logger = Logger();
    try {
      final product = await _productFuture;
      if (mounted) {
        setState(() {
          _relatedProductsFuture = _fetchRelatedProducts(product.category);
        });
      }
    } catch (e) {
      logger.e('Error initializing related products: $e');
    }
  }

  Future<Product> _fetchProductDetails() async {
    return await _productService.fetchProductById(widget.productId);
  }

  Future<List<Product>> _fetchRelatedProducts(String category) async {
    // Fetch products in the same category, excluding the current product
    final products = await _productService.fetchProductsByCategory(category);
    return products.where((p) => p.id != widget.productId).toList();
  }


  void _openImageGallery(List<String> images, int initialIndex) {
    // Don't open gallery if no images or index is out of bounds
    if (images.isEmpty || initialIndex >= images.length || initialIndex < 0) {
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) =>
                _FullScreenGallery(images: images, initialIndex: initialIndex),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 1024;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;

    // Check preview mode
    final authState = ref.watch(authServiceProvider);
    final isPreview =
        !authState.isAuthenticated || authState.pendingRegistrationFee;

    return Scaffold(
      body: Padding(
        padding:
            isDesktop
                ? const EdgeInsets.all(40.0)
                : EdgeInsets.zero, // Added padding only for large screens
        child: FutureBuilder<Product>(
          future: _productFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return SkeletonLoading.productDetail(context);
            } else if (snapshot.hasError) {
              return _buildErrorDisplay(snapshot.error.toString());
            } else if (!snapshot.hasData) {
              return const Center(child: Text('Product not found'));
            }

            final product = snapshot.data!;

            return isDesktop
                ? _buildDesktopLayout(context, product, isPreview)
                : _buildMobileTabletLayout(context, product, isTablet);
          },
        ),
      ),
      bottomNavigationBar: FutureBuilder<Product>(
        future: _productFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox.shrink();
          final product = snapshot.data!;
          return _buildBottomActionBar(
            context,
            Theme.of(context).colorScheme,
            product,
          );
        },
      ),
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    Product product,
    bool isPreview,
  ) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column: Image Carousel and Reviews
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildImageCarousel(product),
                    const SizedBox(
                      height: 24,
                    ), // Reviews section - using single source of truth
                    _buildSectionTitle('Customer Reviews', Theme.of(context)),
                    const SizedBox(height: 16),
                    // Reviews content that expands based on content
                    ReviewsSection(productId: product.id),
                  ],
                ),
              ),

              const SizedBox(width: 24),

              // Right Column: Product Details - Using the new component
              Expanded(
                flex: 3,
                child: _buildModernProductDetailSection(context, product),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // "You May Also Like" section
          _buildRelatedProductsSection(Theme.of(context)),

          // Subscription Banner for Preview Mode
          if (isPreview) ...[
            const SizedBox(height: 24),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: SubscriptionBanner(
                title: 'Unlock Full Access',
                message:
                    'Subscribe to unlock all features including checkout, wishlist, and personalized recommendations.',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMobileTabletLayout(
    BuildContext context,
    Product product,
    bool isTablet,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildImageCarousel(product),
          SizedBox(height: isTablet ? 20 : 16),
          _buildModernProductDetailSection(context, product),
          const SizedBox(height: 24),
          _buildRelatedProductsSection(Theme.of(context)),
        ],
      ),
    );
  }

  Widget _buildErrorDisplay(String error) {
    return Scaffold(
      appBar: AppBar(title: const Text('Product Details')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 60),
            const SizedBox(height: 16),
            Text(
              'Error loading product details',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(error, style: TextStyle(color: Colors.red[700])),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _productFuture = _fetchProductDetails();
                  _initRelatedProducts();
                });
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageCarousel(Product product) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 768;
    final imageHeight = isDesktop ? 700.0 : 500.0;

    // Handle empty images array
    if (product.images.isEmpty) {
      return Container(
        height: imageHeight,
        decoration: BoxDecoration(
          color: AppDesignSystem.surfaceContainer,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              color: AppDesignSystem.onSurfaceVariant,
              size: 80,
            ),
            SizedBox(height: AppDesignSystem.spaceMD),
            Text(
              'No images available',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Main image display with PageView for smooth horizontal swiping
        SizedBox(
          height: imageHeight,
          child: Stack(
            children: [
              // PageView for smooth horizontal swipe
              PageView.builder(
                itemCount: product.images.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentImageIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  if (index >= product.images.length) {
                    return Container(
                      decoration: BoxDecoration(
                        color: AppDesignSystem.surfaceContainer,
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.radiusLG,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.error_outline,
                          color: AppDesignSystem.error,
                        ),
                      ),
                    );
                  }

                  Widget imageWidget = GestureDetector(
                    onTap: () => _openImageGallery(product.images, index),
                    child: Container(
                      margin: EdgeInsets.symmetric(
                        horizontal: AppDesignSystem.spaceSM,
                      ),
                      decoration: BoxDecoration(
                        color: AppDesignSystem.surface,
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.radiusLG,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.radiusLG,
                        ),
                        child: CachedNetworkImage(
                          imageUrl: normalizeImageUrlForDisplay(
                            product.images[index],
                          ),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          placeholder:
                              (context, url) => Shimmer.fromColors(
                                baseColor: AppDesignSystem.surfaceContainer,
                                highlightColor: AppDesignSystem.surface,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppDesignSystem.surfaceContainer,
                                    borderRadius: BorderRadius.circular(
                                      AppDesignSystem.radiusLG,
                                    ),
                                  ),
                                ),
                              ),
                          errorWidget:
                              (context, url, error) => Container(
                                decoration: BoxDecoration(
                                  color: AppDesignSystem.surfaceContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppDesignSystem.radiusLG,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image_outlined,
                                      color: AppDesignSystem.onSurfaceVariant,
                                      size: 48,
                                    ),
                                    SizedBox(height: AppDesignSystem.spaceXS),
                                    Text(
                                      'Image not available',
                                      style: AppDesignSystem.bodySmall.copyWith(
                                        color: AppDesignSystem.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                        ),
                      ),
                    ),
                  );

                  // Hero animation for first image
                  if (widget.heroTag != null && index == 0) {
                    imageWidget = Hero(
                      tag:
                          '${widget.heroTag}_${DateTime.now().millisecondsSinceEpoch}',
                      child: imageWidget,
                    );
                  }

                  return imageWidget;
                },
              ),

              // Modern page indicators
              if (product.images.length > 1)
                Positioned(
                  bottom: 56,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDesignSystem.spaceSM,
                      vertical: AppDesignSystem.spaceXS,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusFull,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        product.images.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: _currentImageIndex == index ? 24 : 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              AppDesignSystem.radiusFull,
                            ),
                            color:
                                _currentImageIndex == index
                                    ? AppDesignSystem.primary
                                    : Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // Image counter badge
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Container(
                  alignment: Alignment.center,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDesignSystem.spaceSM,
                      vertical: AppDesignSystem.spaceXS,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusFull,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library,
                          color: Colors.white,
                          size: 16,
                        ),
                        SizedBox(width: AppDesignSystem.spaceXS),
                        Text(
                          '${_currentImageIndex + 1}/${product.images.length}',
                          style: AppDesignSystem.labelMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Navigation arrows for desktop
              if (isDesktop && product.images.length > 1) ...[
                // Previous button
                Positioned(
                  left: 16,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusFull,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.radiusFull,
                        ),
                        onTap: () {
                          if (_currentImageIndex > 0) {
                            setState(() {
                              _currentImageIndex--;
                            });
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                          child: const Icon(
                            Icons.chevron_left,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Next button
                Positioned(
                  right: 16,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusFull,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.radiusFull,
                        ),
                        onTap: () {
                          if (_currentImageIndex < product.images.length - 1) {
                            setState(() {
                              _currentImageIndex++;
                            });
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                          child: const Icon(
                            Icons.chevron_right,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],

              // Back button
              Positioned(
                top: 16,
                left: 16,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(
                    AppDesignSystem.radiusFull,
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusFull,
                    ),
                    onTap: () => context.pop(),
                    child: Container(
                      padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                      child: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Thumbnail navigation (for multiple images)
        if (product.images.length > 1) ...[
          SizedBox(height: AppDesignSystem.spaceMD),
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: product.images.length,
              padding: EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceSM,
              ),
              itemBuilder: (context, index) {
                final isSelected = _currentImageIndex == index;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _currentImageIndex = index;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 80,
                    height: 80,
                    margin: EdgeInsets.only(right: AppDesignSystem.spaceXS),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color:
                            isSelected
                                ? AppDesignSystem.primary
                                : AppDesignSystem.outline,
                        width: isSelected ? 3 : 1,
                      ),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusMD,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusMD,
                      ),
                      child: CachedNetworkImage(
                        imageUrl: product.images[index],
                        fit: BoxFit.cover,
                        placeholder:
                            (context, url) => Shimmer.fromColors(
                              baseColor: AppDesignSystem.surfaceContainer,
                              highlightColor: AppDesignSystem.surface,
                              child: Container(
                                color: AppDesignSystem.surfaceContainer,
                              ),
                            ),
                        errorWidget:
                            (context, url, error) => Container(
                              color: AppDesignSystem.surfaceContainer,
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: AppDesignSystem.onSurfaceVariant,
                                size: 24,
                              ),
                            ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRelatedProductsSection(ThemeData theme) {
    return FutureBuilder<List<Product>>(
      future: _relatedProductsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SkeletonLoading.productGrid(
            crossAxisCount: 4,
            itemCount: 8,
            aspectRatio: 0.7,
          );
        } else if (snapshot.hasError ||
            !snapshot.hasData ||
            snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                left: 16.0,
                right: 16.0,
                bottom: 16.0,
              ),
              child: _buildSectionTitle('You May Also Like', theme),
            ),
            ProductGrid(
              products: snapshot.data!,
              isLoading: false,
              createCartItemCallback:
                  (product) => ProductGrid.createDefaultCartItem(product),
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              physics: const NeverScrollableScrollPhysics(),
              heroTagPrefix: 'product_detail_suggestions',
            ),
          ],
        );
      },
    );
  }

  Widget _buildSectionTitle(String title, ThemeData theme) {
    return Text(
      title,
      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
    );
  }



  Widget _buildBottomActionBar(
    BuildContext context,
    ColorScheme colorScheme,
    Product product,
  ) {
    // Only show bottom action bar on mobile layout
    if (MediaQuery.of(context).size.width > 1024) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(26),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppDesignSystem.outline),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: IconButton(
                          onPressed:
                              quantity > 1
                                  ? () => setState(() => quantity--)
                                  : null,
                          icon: const Icon(Icons.remove),
                          splashRadius: 18,
                        ),
                      ),
                      SizedBox(
                        width: 32,
                        child: Text(
                          '$quantity',
                          textAlign: TextAlign.center,
                          style: AppDesignSystem.titleMedium.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: IconButton(
                          onPressed:
                              quantity < product.countInStock
                                  ? () => setState(() => quantity++)
                                  : null,
                          icon: const Icon(Icons.add),
                          splashRadius: 18,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final item = ProductGrid.createDefaultCartItem(
                          product,
                        ).copyWith(quantity: quantity);
                        await ref.read(cartProviderNotifier.notifier).addToCart(item);
                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(content: Text('Added to cart')),
                        );
                      },
                      icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                      label: const Text('Add to Cart'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        final item = ProductGrid.createDefaultCartItem(
                          product,
                        ).copyWith(quantity: quantity);
                        await ref.read(cartProviderNotifier.notifier).addToCart(item);
                        if (!mounted) return;
                        this.context.push('/checkout/shipping');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppDesignSystem.primary,
                        foregroundColor: AppDesignSystem.onPrimary,
                      ),
                      child: const Text('Buy Now'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FullScreenGallery extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const _FullScreenGallery({required this.images, required this.initialIndex});

  @override
  State<_FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<_FullScreenGallery> {
  late int _currentIndex;
  late PageController _pageController;
  @override
  void initState() {
    super.initState();
    // Ensure initial index is within bounds
    _currentIndex =
        widget.images.isEmpty
            ? 0
            : (widget.initialIndex >= widget.images.length
                ? 0
                : widget.initialIndex);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Image ${_currentIndex + 1} of ${widget.images.length}',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          PhotoViewGallery.builder(
            scrollPhysics: const BouncingScrollPhysics(),
            builder: (BuildContext context, int index) {
              // Ensure index is within bounds
              if (index >= widget.images.length || widget.images.isEmpty) {
                return PhotoViewGalleryPageOptions(
                  imageProvider: AssetImage(
                    // Use centralized placeholder constant
                    'images/placeholder.png',
                  ),
                  initialScale: PhotoViewComputedScale.contained,
                );
              }

              return PhotoViewGalleryPageOptions(
                imageProvider: NetworkImage(
                  normalizeImageUrlForDisplay(widget.images[index]),
                ),
                initialScale: PhotoViewComputedScale.contained,
                minScale: PhotoViewComputedScale.contained * 0.8,
                maxScale: PhotoViewComputedScale.covered * 2,
                heroAttributes: PhotoViewHeroAttributes(
                  tag: 'gallery_${widget.images[index]}',
                ),
              );
            },
            itemCount: widget.images.length,
            pageController: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
          ),
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children:
                    widget.images.asMap().entries.map((entry) {
                      return GestureDetector(
                        onTap: () {
                          _pageController.animateToPage(
                            entry.key,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                        child: Container(
                          width: _currentIndex == entry.key ? 12 : 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color:
                                _currentIndex == entry.key
                                    ? Colors.white
                                    : Colors.white.withAlpha(102),
                          ),
                        ),
                      );
                    }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
