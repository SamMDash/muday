import 'dart:io' show SocketException;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/products/presentation/providers/recently_viewed_provider.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/widgets/custom_error_widget.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/reviews/presentation/reviews/reviews_section.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';


class ProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;
  final String? heroTag;
  final bool allowInLimitedAccess;

  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.heroTag,
    this.allowInLimitedAccess = false,
  });

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  final ProductService _productService = ProductService();
  int _currentImageIndex = 0;

  late Future<Product> _productFuture;
  late Future<List<Product>> _relatedProductsFuture = Future.value([]);

  @override
  void initState() {
    super.initState();
    _productFuture = _fetchProductDetails();
    _initRelatedProducts();
    _productFuture.then((product) {
      ref.read(recentlyViewedProvider.notifier).addProduct(product);
    });
  }

  Future<Product> _fetchProductDetails() async {
    return await _productService.fetchProductById(widget.productId);
  }

  Future<void> _initRelatedProducts() async {
    try {
      final product = await _productFuture;
      if (mounted) {
        setState(() {
          _relatedProductsFuture = _fetchRelatedProducts(product.category);
        });
      }
    } catch (e) {
      Logger().e('Error initializing related products: $e');
    }
  }

  Future<List<Product>> _fetchRelatedProducts(String category) async {
    final products = await _productService.fetchProductsByCategory(category);
    return products.where((p) => p.id != widget.productId).toList();
  }

  bool _isAllowedInLimitedAccess() {
    final products = ref.watch(productProvider).products;
    final allowedIds =
        products.take(3).map((product) => product.id.toString()).toSet();
    return widget.allowInLimitedAccess || allowedIds.contains(widget.productId);
  }

  Future<void> _openRegistrationFeeGate(BuildContext context) async {
    await showRegistrationFeeModalSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ── Ethiopian pattern background ──────────────────────────────────
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
              color: Colors.white.withValues(alpha: 0.88),
              colorBlendMode: BlendMode.lighten,
            ),
          ),

          // ── Main Content ──────────────────────────────────────────────────
          FutureBuilder<Product>(
            future: _productFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return SkeletonLoading.productDetail(context);
              } else if (snapshot.hasError) {
                return _buildErrorDisplay(snapshot.error);
              } else if (!snapshot.hasData) {
                return const Center(child: Text('Product not found'));
              }

              final product = snapshot.data!;
              final authState = ref.watch(authServiceProvider);
              final isLimitedAccess = authState.hasLimitedAccess;
              final canAccessProduct =
                  !isLimitedAccess || _isAllowedInLimitedAccess();

              if (!canAccessProduct) {
                return _buildLimitedAccessBlocked(product);
              }

              return Stack(
                children: [
                  CustomScrollView(
                    slivers: [
                      _ImageGallery(
                        product: product,
                        currentImageIndex: _currentImageIndex,
                        isLimitedAccess: isLimitedAccess,
                        onRestrictedTap: () => _openRegistrationFeeGate(context),
                        onPageChanged: (index) =>
                            setState(() => _currentImageIndex = index),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 24),
                              _ProductInfo(
                                product: product,
                                isLimitedAccess: isLimitedAccess,
                                onRestrictedTap:
                                    () => _openRegistrationFeeGate(context),
                              ),
                              if (isLimitedAccess) const SizedBox(height: 10),
                              if (isLimitedAccess)
                                Text(
                                  'Limited preview: complete payment to unlock full shopping actions.',
                                  style: AppDesignSystem.bodySmall.copyWith(
                                    color: AppDesignSystem.warmBrown,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              const SizedBox(height: 32),
                              _ExpandableSection(
                                title: 'Product Details',
                                content: Text(
                                  product.description,
                                  style: AppDesignSystem.bodyMedium.copyWith(
                                    height: 1.6,
                                  ),
                                ),
                              ),
                              if (product.material.isNotEmpty ||
                                  product.style.isNotEmpty)
                                _ExpandableSection(
                                  title: 'Materials & Care',
                                  content: Text(
                                    '${product.material.isNotEmpty ? 'Material: ${product.material}\n' : ''}${product.style.isNotEmpty ? 'Style: ${product.style}' : ''}',
                                    style: AppDesignSystem.bodyMedium.copyWith(
                                      height: 1.6,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 32),
                              _ReviewSection(product: product),
                              const SizedBox(height: 40),
                              _RecommendationList(
                                relatedProductsFuture: _relatedProductsFuture,
                                isLimitedAccess: isLimitedAccess,
                                onRestrictedTap:
                                    () => _openRegistrationFeeGate(context),
                              ),
                              const SizedBox(
                                height: 120,
                              ), // Bottom spacing for FAB and CTA
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  _FloatingActions(
                    product: product,
                    isLimitedAccess: isLimitedAccess,
                    onRestrictedTap: () => _openRegistrationFeeGate(context),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: FutureBuilder<Product>(
        future: _productFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox.shrink();
          final isLimitedAccess = ref.watch(authServiceProvider).hasLimitedAccess;
          return _BottomBar(
            product: snapshot.data!,
            isLimitedAccess: isLimitedAccess,
            onRestrictedTap: () => _openRegistrationFeeGate(context),
          );
        },
      ),

    );
  }

  Widget _buildErrorDisplay(Object? error) {
    final isNoInternet = _isNetworkError(error);
    final message =
        isNoInternet
            ? 'No internet connection. Check your network and try again.'
            : 'We could not load this product right now.';

    return CustomErrorWidget(
      message: message,
      icon: isNoInternet ? Icons.wifi_off : Icons.error_outline,
      onRetry: () => setState(() {
        _productFuture = _fetchProductDetails();
        _initRelatedProducts();
      }),
    );
  }

  bool _isNetworkError(Object? error) {
    if (error == null) return false;
    final text = error.toString().toLowerCase();
    return error is SocketException ||
        text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('network') ||
        text.contains('connection');
  }

  Widget _buildLimitedAccessBlocked(Product product) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, color: Colors.black, size: 48),
            const SizedBox(height: 12),
            Text(
              '${product.name} is locked in limited mode',
              textAlign: TextAlign.center,
              style: AppDesignSystem.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete registration payment to access this product and all seller interactions.',
              textAlign: TextAlign.center,
              style: AppDesignSystem.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _openRegistrationFeeGate(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
              ),
              child: const Text('Unlock Full Access'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImageGallery extends StatelessWidget {
  final Product product;
  final int currentImageIndex;
  final ValueChanged<int> onPageChanged;
  final bool isLimitedAccess;
  final VoidCallback onRestrictedTap;

  const _ImageGallery({
    required this.product,
    required this.currentImageIndex,
    required this.onPageChanged,
    required this.isLimitedAccess,
    required this.onRestrictedTap,
  });

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: MediaQuery.of(context).size.height * 0.55,
      pinned: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      leading: IconButton(
        icon: const CircleAvatar(
          backgroundColor: Colors.white70,
          child: Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
        ),
        onPressed: () => context.pop(),
      ),
      actions: [
        Consumer(
          builder: (context, ref, child) {
            final wishlistState = ref.watch(wishlistProvider);
            final isInWishlist = wishlistState.isInWishlist(product.id);
            return IconButton(
              icon: CircleAvatar(
                backgroundColor: Colors.white70,
                child: Icon(
                  isInWishlist ? Icons.favorite : Icons.favorite_border,
                  color: isInWishlist ? Colors.red : Colors.black,
                  size: 20,
                ),
              ),
              onPressed: () {
                if (isLimitedAccess) {
                  onRestrictedTap();
                  return;
                }
                final notifier = ref.read(wishlistProvider.notifier);
                if (isInWishlist) {
                  notifier.removeFromWishlist(product.id);
                } else {
                  notifier.addToWishlist(ProductGrid.createDefaultCartItem(product));
                }
              },
            );
          },
        ),
        IconButton(
          icon: const CircleAvatar(
            backgroundColor: Colors.white70,
            child: Icon(Icons.ios_share, color: Colors.black, size: 20),
          ),
          onPressed:
              isLimitedAccess
                  ? onRestrictedTap
                  : () => SharePlus.instance.share(
                    ShareParams(
                      text:
                          'Check out this amazing product!\n\n${product.name}\nPrice: ${product.finalPrice.toStringAsFixed(2)} Birr\n\n${product.description}',
                      subject: product.name,
                    ),
                  ),
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          children: [
            PageView.builder(
              itemCount: product.images.length,
              onPageChanged: onPageChanged,
              itemBuilder: (context, index) {
                return InteractiveViewer(
                  child: CachedNetworkImage(
                    imageUrl: normalizeImageUrlForDisplay(product.images[index]),
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(color: Colors.grey[100]),
                    errorWidget: (context, url, err) => Container(
                      color: Colors.grey[100],
                      child: const Icon(Icons.image_not_supported_outlined, color: Colors.grey),
                    ),
                  ),
                );
              },
            ),
            if (product.images.length > 1)
              Positioned(
                bottom: 24,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    product.images.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: currentImageIndex == index ? 24 : 8,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: currentImageIndex == index ? Colors.black : Colors.black38,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductInfo extends StatelessWidget {
  final Product product;
  final bool isLimitedAccess;
  final VoidCallback onRestrictedTap;

  const _ProductInfo({
    required this.product,
    required this.isLimitedAccess,
    required this.onRestrictedTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (product.brand.isNotEmpty)
          Text(
            product.brand.toUpperCase(),
            style: AppDesignSystem.labelMedium.copyWith(
              color: Colors.grey[600],
              letterSpacing: 1.5,
            ),
          ),
        const SizedBox(height: 8),
        Text(
          product.name,
          style: AppDesignSystem.headlineMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 12),

        // Clickable Seller Link
        if (product.sellerId != null && product.sellerId!.trim().isNotEmpty)
          GestureDetector(
            onTap:
                isLimitedAccess
                    ? onRestrictedTap
                    : () => context.pushNamed(
                      'sellerProfile',
                      pathParameters: {'id': product.sellerId!.trim()},
                    ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppDesignSystem.surfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                border: Border.all(
                  color: AppDesignSystem.outline.withValues(alpha: 0.1),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 16,
                    color: AppDesignSystem.warmBrown,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'BY ${product.sellerName?.toUpperCase() ?? "ZENITH ARTISAN"}',
                    style: AppDesignSystem.labelMedium.copyWith(
                      color: AppDesignSystem.warmBrown,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 10,
                    color: AppDesignSystem.warmBrown.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ),

        const SizedBox(height: 16),
        Row(
          children: [
            PriceDisplay(
              product.finalPrice,
              sourceCurrency: product.currency,
              style: AppDesignSystem.titleLarge.copyWith(
                fontWeight: FontWeight.w800,
                color: Colors.black,
                fontSize: 24,
              ),
            ),
            if (product.discountPercentage > 0) ...[
              const SizedBox(width: 12),
              PriceDisplay(
                product.price,
                sourceCurrency: product.currency,
                style: AppDesignSystem.bodyLarge.copyWith(
                  decoration: TextDecoration.lineThrough,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '-${product.discountPercentage.toInt()}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(Icons.star, color: Colors.black, size: 18),
            const SizedBox(width: 4),
            Text(
              product.rating.toStringAsFixed(1),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            Text(
              '(${product.numReviews} Reviews)',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ],
    );
  }
}

class _ExpandableSection extends StatelessWidget {
  final String title;
  final Widget content;

  const _ExpandableSection({required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey[200]!))),
      child: ExpansionTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        tilePadding: EdgeInsets.zero,
        iconColor: Colors.black,
        collapsedIconColor: Colors.black,
        childrenPadding: const EdgeInsets.only(bottom: 16),
        children: [content],
      ),
    );
  }
}

class _ReviewSection extends StatelessWidget {
  final Product product;

  const _ReviewSection({required this.product});

  @override
  Widget build(BuildContext context) {
    if (product.numReviews == 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Reviews', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        ReviewsSection(productId: product.id),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => Scaffold(
                    appBar: AppBar(title: const Text('Reviews')),
                    body: SafeArea(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: ReviewsSection(productId: product.id),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.black),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: const Text('View All Reviews'),
          ),
        ),
      ],
    );
  }
}

class _RecommendationList extends StatelessWidget {
  final Future<List<Product>> relatedProductsFuture;
  final bool isLimitedAccess;
  final VoidCallback onRestrictedTap;

  const _RecommendationList({
    required this.relatedProductsFuture,
    required this.isLimitedAccess,
    required this.onRestrictedTap,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Product>>(
      future: relatedProductsFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('You May Also Like', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(
              height: 320,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final related = snapshot.data![index];
                  return Container(
                    width: 180,
                    margin: const EdgeInsets.only(right: 16),
                    child: GestureDetector(
                      onTap:
                          isLimitedAccess
                              ? onRestrictedTap
                              : () => context.push('/product/${related.id}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CachedNetworkImage(
                              imageUrl: normalizeImageUrlForDisplay(related.imageUrl),
                              height: 220,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            related.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          PriceDisplay(
                            related.finalPrice,
                            sourceCurrency: related.currency,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BottomBar extends ConsumerStatefulWidget {
  final Product product;
  final bool isLimitedAccess;
  final VoidCallback onRestrictedTap;

  const _BottomBar({
    required this.product,
    required this.isLimitedAccess,
    required this.onRestrictedTap,
  });

  @override
  ConsumerState<_BottomBar> createState() => _BottomBarState();
}

class _BottomBarState extends ConsumerState<_BottomBar> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(26),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed:
                        _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                    icon: const Icon(Icons.remove, size: 18),
                  ),
                  Text(
                    '$_quantity',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed:
                        _quantity < widget.product.countInStock
                            ? () => setState(() => _quantity++)
                            : null,
                    icon: const Icon(Icons.add, size: 18),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed:
                    widget.product.countInStock > 0
                        ? () async {
                          if (widget.isLimitedAccess) {
                            widget.onRestrictedTap();
                            return;
                          }
                          final item = ProductGrid.createDefaultCartItem(
                            widget.product,
                          ).copyWith(quantity: _quantity);
                          await ref
                              .read(cartProviderNotifier.notifier)
                              .addToCart(item);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Added to Bag')),
                          );
                        }
                        : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  widget.product.countInStock > 0
                      ? 'ADD TO BAG'
                      : 'OUT OF STOCK',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _FloatingActions extends ConsumerWidget {
  final Product product;
  final bool isLimitedAccess;
  final VoidCallback onRestrictedTap;

  const _FloatingActions({
    required this.product,
    required this.isLimitedAccess,
    required this.onRestrictedTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Positioned(
      bottom: 24,
      right: 20,
      child: Column(
        children: [
          FloatingActionButton.small(
            onPressed: () {
              if (isLimitedAccess) {
                onRestrictedTap();
                return;
              }
              final authState = ref.read(authServiceProvider);
              if (!authState.isAuthenticated) {
                LoginPromotionalSheet.show(context);
                return;
              }

              context.push(
                '/product/${product.id}/chat',
                extra: {
                  'sellerId': product.sellerId ?? '',
                  'buyerId': authState.user?.id,
                  'productName': product.name,
                  'sellerName': product.sellerName,
                  'initialProduct': ProductSnapshot(
                    id: product.id,
                    name: product.name,
                    imageUrl: product.images.isNotEmpty ? product.images.first : null,
                    price: product.price,
                  ),
                },
              );
            },
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            elevation: 4,
            child: const Icon(Icons.chat_bubble_outline),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.small(
            onPressed:
                product.sellerPhone != null && product.sellerPhone!.isNotEmpty
                    ? () {
                      if (isLimitedAccess) {
                        onRestrictedTap();
                        return;
                      }
                      launchUrl(Uri.parse('tel:${product.sellerPhone}'));
                    }
                    : null,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            elevation: 4,
            child: const Icon(Icons.call_outlined),
          ),
        ],
      ),
    );
  }
}
