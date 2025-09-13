import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/design/app_design_system.dart';
import '../../data/models/product.dart';
import '../../../sellers/presentation/widgets/trust_indicators.dart';
import '../../../reviews/presentation/widgets/enhanced_review_card.dart';
import '../../../../shared/models/review.dart' as shared_review;

/// Enhanced Product Detail Screen with comprehensive trust indicators
class EnhancedProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;

  const EnhancedProductDetailScreen({
    super.key,
    required this.productId,
  });

  @override
  ConsumerState<EnhancedProductDetailScreen> createState() => _EnhancedProductDetailScreenState();
}

class _EnhancedProductDetailScreenState extends ConsumerState<EnhancedProductDetailScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  int _currentImageIndex = 0;
  String? _selectedSize;
  String? _selectedColor;
  int _quantity = 1;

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
            child: Icon(
              Icons.favorite_border,
              color: AppDesignSystem.onSurface,
              size: 18,
            ),
          ),
          onPressed: () {
            // TODO: Add to favorites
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
            // TODO: Share product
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
                  imageUrl: product.images[index],
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: AppDesignSystem.surfaceVariant,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppDesignSystem.primary,
                      ),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: AppDesignSystem.surfaceVariant,
                    child: Icon(
                      Icons.broken_image,
                      size: AppDesignSystem.iconSizeLG * 2,
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
            
            // Page indicators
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
                      width: 8,
                      height: 8,
                      margin: EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index == _currentImageIndex
                            ? AppDesignSystem.primary
                            : AppDesignSystem.surface.withValues(alpha: 0.5),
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
                    color: AppDesignSystem.error,
                    borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                    boxShadow: [
                      BoxShadow(
                        color: AppDesignSystem.shadow.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    '-${product.discountPercentage.round()}% OFF',
                    style: AppDesignSystem.labelMedium.copyWith(
                      color: AppDesignSystem.onError,
                      fontWeight: FontWeight.bold,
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
          
          // Rating and reviews
          Row(
            children: [
              Row(
                children: List.generate(5, (index) {
                  return Icon(
                    index < product.rating.floor() ? Icons.star : Icons.star_border,
                    size: AppDesignSystem.iconSizeMD,
                    color: AppDesignSystem.warning,
                  );
                }),
              ),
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
          
          // Price
          Row(
            children: [
              Text(
                '\$${product.finalPrice.toStringAsFixed(2)}',
                style: AppDesignSystem.headlineMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: product.discountPercentage > 0 
                      ? AppDesignSystem.error 
                      : AppDesignSystem.onSurface,
                ),
              ),
              if (product.discountPercentage > 0) ...[
                SizedBox(width: AppDesignSystem.spaceSM),
                Text(
                  '\$${product.price.toStringAsFixed(2)}',
                  style: AppDesignSystem.bodyLarge.copyWith(
                    decoration: TextDecoration.lineThrough,
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
          
          SizedBox(height: AppDesignSystem.spaceMD),
          
          // Product trust indicators
          ProductTrustIndicators(
            rating: product.rating,
            reviewCount: product.reviewCount,
            isAuthentic: true,
            hasWarranty: product.hasWarranty,
            isFreeShipping: product.isFreeShipping,
            isFastDelivery: product.isFastDelivery,
            isNewArrival: product.isNewArrival,
            isBestseller: product.isBestseller,
          ),
          
          SizedBox(height: AppDesignSystem.spaceMD),
          
          // Size and color selection
          if (product.sizes.isNotEmpty) ...[
            _buildSizeSelection(product),
            SizedBox(height: AppDesignSystem.spaceMD),
          ],
          
          if (product.colors.isNotEmpty) ...[
            _buildColorSelection(product),
            SizedBox(height: AppDesignSystem.spaceMD),
          ],
          
          // Quantity selector
          _buildQuantitySelector(),
        ],
      ),
    );
  }

  Widget _buildSellerSection(Product product) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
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
                backgroundColor: AppDesignSystem.primary.withValues(alpha: 0.1),
                child: Icon(
                  Icons.store,
                  color: AppDesignSystem.primary,
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          product.sellerName ?? 'Premium Electronics Store',
                          style: AppDesignSystem.bodyLarge.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (product.isVerifiedSeller) ...[
                          SizedBox(width: AppDesignSystem.spaceXS),
                          Icon(
                            Icons.verified,
                            size: AppDesignSystem.iconSizeSM,
                            color: AppDesignSystem.success,
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: AppDesignSystem.spaceXS),
                    Row(
                      children: [
                        Icon(
                          Icons.star,
                          size: AppDesignSystem.iconSizeSM,
                          color: AppDesignSystem.warning,
                        ),
                        SizedBox(width: AppDesignSystem.spaceXS / 2),
                        Text(
                          '${product.sellerRating.toStringAsFixed(1)} (${product.sellerReviewCount} reviews)',
                          style: AppDesignSystem.bodySmall.copyWith(
                            color: AppDesignSystem.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: () {
                  // TODO: Navigate to seller profile
                },
                child: Text('View Store'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppDesignSystem.primary,
                  side: BorderSide(color: AppDesignSystem.primary),
                ),
              ),
            ],
          ),
          
          SizedBox(height: AppDesignSystem.spaceMD),
          
          // Seller trust indicators
          TrustIndicators(
            isVerified: product.isVerifiedSeller,
            rating: product.sellerRating,
            reviewCount: product.sellerReviewCount,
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
                Tab(text: 'Reviews (${product.reviewCount})'),
                Tab(text: 'Shipping'),
              ],
            ),
          ),
          
          // Tab content
          Container(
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
            style: AppDesignSystem.bodyMedium.copyWith(
              height: 1.5,
            ),
          ),
          
          if (product.specifications.isNotEmpty) ...[
            SizedBox(height: AppDesignSystem.spaceLG),
            Text(
              'Specifications',
              style: AppDesignSystem.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceMD),
            ...product.specifications.map((spec) => Padding(
              padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceXS / 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_circle,
                    size: AppDesignSystem.iconSizeSM,
                    color: AppDesignSystem.success,
                  ),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  Expanded(
                    child: Text(
                      spec,
                      style: AppDesignSystem.bodyMedium,
                    ),
                  ),
                ],
              ),
            )),
          ],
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
              ratingDistribution: {
                5: 120,
                4: 45,
                3: 12,
                2: 5,
                1: 2,
              },
              verifiedPurchasePercentage: 0.89,
            ),
          ),
          
          // Reviews list
          ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: reviews.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.spaceMD,
                  vertical: AppDesignSystem.spaceXS,
                ),
                child: EnhancedReviewCard(
                  review: reviews[index],
                  showVerifiedBadge: true,
                  showHelpfulButtons: true,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildShippingTab(Product product) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildShippingOption(
            icon: Icons.local_shipping,
            title: 'Standard Shipping',
            subtitle: '5-7 business days',
            price: product.isFreeShipping ? 'Free' : '\$5.99',
            isRecommended: product.isFreeShipping,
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
              border: Border.all(color: AppDesignSystem.info.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: AppDesignSystem.info,
                      size: AppDesignSystem.iconSizeMD,
                    ),
                    SizedBox(width: AppDesignSystem.spaceXS),
                    Text(
                      'Shipping Information',
                      style: AppDesignSystem.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppDesignSystem.info,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppDesignSystem.spaceSM),
                Text(
                  '• Free returns within 30 days\n'
                  '• Ships from verified warehouse\n'
                  '• Tracking number provided\n'
                  '• Signature required for orders over \$100',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.info,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSizeSelection(Product product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Size',
          style: AppDesignSystem.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceXS),
        Wrap(
          spacing: AppDesignSystem.spaceXS,
          children: product.sizes.map((size) {
            final isSelected = _selectedSize == size;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedSize = size;
                });
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.spaceMD,
                  vertical: AppDesignSystem.spaceXS,
                ),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? AppDesignSystem.primary 
                      : AppDesignSystem.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                  border: Border.all(
                    color: isSelected 
                        ? AppDesignSystem.primary 
                        : AppDesignSystem.outline,
                  ),
                ),
                child: Text(
                  size,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: isSelected 
                        ? AppDesignSystem.onPrimary 
                        : AppDesignSystem.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildColorSelection(Product product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Color',
          style: AppDesignSystem.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceXS),
        Wrap(
          spacing: AppDesignSystem.spaceXS,
          children: product.colors.map((color) {
            final isSelected = _selectedColor == color;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedColor = color;
                });
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.spaceMD,
                  vertical: AppDesignSystem.spaceXS,
                ),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? AppDesignSystem.primary 
                      : AppDesignSystem.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                  border: Border.all(
                    color: isSelected 
                        ? AppDesignSystem.primary 
                        : AppDesignSystem.outline,
                  ),
                ),
                child: Text(
                  color,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: isSelected 
                        ? AppDesignSystem.onPrimary 
                        : AppDesignSystem.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildQuantitySelector() {
    return Row(
      children: [
        Text(
          'Quantity',
          style: AppDesignSystem.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        Spacer(),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppDesignSystem.outline),
            borderRadius: BorderRadius.circular(AppDesignSystem.space2),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: _quantity > 1 ? () {
                  setState(() {
                    _quantity--;
                  });
                } : null,
                icon: Icon(Icons.remove),
                constraints: BoxConstraints(minWidth: 40, minHeight: 40),
              ),
              Container(
                width: 40,
                alignment: Alignment.center,
                child: Text(
                  _quantity.toString(),
                  style: AppDesignSystem.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    _quantity++;
                  });
                },
                icon: Icon(Icons.add),
                constraints: BoxConstraints(minWidth: 40, minHeight: 40),
              ),
            ],
          ),
        ),
      ],
    );
  }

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
        color: isRecommended 
            ? AppDesignSystem.primary.withValues(alpha: 0.05)
            : AppDesignSystem.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDesignSystem.space2),
        border: Border.all(
          color: isRecommended 
              ? AppDesignSystem.primary
              : AppDesignSystem.outline,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: isRecommended 
                ? AppDesignSystem.primary
                : AppDesignSystem.onSurfaceVariant,
            size: AppDesignSystem.iconSizeMD,
          ),
          SizedBox(width: AppDesignSystem.spaceMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: AppDesignSystem.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (isRecommended) ...[
                      SizedBox(width: AppDesignSystem.spaceXS),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.spaceXS,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppDesignSystem.primary,
                          borderRadius: BorderRadius.circular(AppDesignSystem.space1),
                        ),
                        child: Text(
                          'RECOMMENDED',
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: AppDesignSystem.onPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 8,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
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
              color: price == 'Free' 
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
                onPressed: () {
                  // TODO: Add to cart
                },
                icon: Icon(Icons.shopping_cart_outlined),
                label: Text('Add to Cart'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppDesignSystem.primary,
                  side: BorderSide(color: AppDesignSystem.primary),
                  padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceMD),
                ),
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceSM),
            Expanded(
              flex: 3,
              child: FilledButton.icon(
                onPressed: () {
                  // TODO: Buy now
                },
                icon: Icon(Icons.flash_on),
                label: Text('Buy Now'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.primary,
                  foregroundColor: AppDesignSystem.onPrimary,
                  padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceMD),
                ),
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
      description: 'Experience crystal-clear audio with our premium wireless headphones featuring advanced noise cancellation technology, 30-hour battery life, and premium comfort padding.',
      price: 199.99,
      originalPrice: 249.99,
      category: 'Electronics',
      brand: 'AudioTech Pro',
      colors: ['Black', 'White', 'Silver'],
      sizes: [],
      images: [
        'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=500',
        'https://images.unsplash.com/photo-1484704849700-f032a568e944?w=500',
        'https://images.unsplash.com/photo-1524678606370-a47ad25cb82a?w=500',
      ],
      countInStock: 25,
      rating: 4.7,
      numReviews: 184,
      material: 'Premium ABS Plastic',
      specifications: [
        'Active Noise Cancellation',
        '30-hour battery life',
        'Bluetooth 5.0 connectivity',
        'Quick charge: 5 min = 2 hours playback',
        'Premium comfort padding',
        'Foldable design',
      ],
      reviews: [],
      isNew: false,
      status: 'active',
      occasion: [],
      discount: 50.0,
      hasWarranty: true,
      isFreeShipping: true,
      isFastDelivery: true,
      sellerName: 'Premium Electronics Store',
      isVerifiedSeller: true,
      sellerRating: 4.8,
      sellerReviewCount: 2847,
      isNewArrival: false,
      isBestseller: true,
    );
  }

  List<shared_review.Review> _getMockReviews() {
    return [
      shared_review.Review(
        id: '1',
        userName: 'Sarah Johnson',
        comment: 'Amazing sound quality! The noise cancellation works perfectly and the battery life is exactly as advertised. Comfortable to wear for long periods.',
        rating: 5,
        createdAt: DateTime.now().subtract(Duration(days: 2)),
        title: 'Excellent headphones, worth every penny!',
        isVerifiedPurchase: true,
        helpfulCount: 23,
        purchaseDetails: shared_review.PurchaseDetails(
          orderId: 'ORD-2024-001',
          purchaseDate: DateTime.now().subtract(Duration(days: 5)),
          variant: 'Black',
          pricePaid: 199.99,
        ),
      ),
      shared_review.Review(
        id: '2',
        userName: 'Michael Chen',
        comment: 'Good headphones overall, but the noise cancellation could be better. Sound quality is great though.',
        rating: 4,
        createdAt: DateTime.now().subtract(Duration(days: 5)),
        isVerifiedPurchase: true,
        helpfulCount: 12,
      ),
      shared_review.Review(
        id: '3',
        userName: 'Emily Davis',
        comment: 'Love these headphones! Perfect for my daily commute. The quick charge feature is a game changer.',
        rating: 5,
        createdAt: DateTime.now().subtract(Duration(days: 8)),
        isVerifiedPurchase: true,
        helpfulCount: 18,
      ),
    ];
  }
}