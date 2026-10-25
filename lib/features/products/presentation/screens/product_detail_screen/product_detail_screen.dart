import 'dart:io' show SocketException;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/products/presentation/providers/recently_viewed_provider.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/widgets/custom_error_widget.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/utils/share_helper.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/reviews/presentation/reviews/reviews_section.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
import 'package:zemen/features/moderation/data/models/report_model.dart';
import 'package:zemen/features/moderation/presentation/widgets/report_content_dialog.dart';
import 'package:zemen/features/products/presentation/widgets/full_screen_image_viewer.dart';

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
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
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
        products.take(8).map((product) => product.id.toString()).toSet();
    return widget.allowInLimitedAccess || allowedIds.contains(widget.productId);
  }

  Future<void> _openRegistrationFeeGate(BuildContext context) async {
    await showRegistrationFeeModalSheet(context);
  }

  String _buildProductAppShareUrl(Product product) {
    return 'zemen://product/${product.id}';
  }

  String _buildProductWebShareUrl(Product product) {
    return 'https://muday.com/product/${product.id}';
  }

  Future<void> _shareProduct(Product product) async {
    final appShareUrl = _buildProductAppShareUrl(product);
    final webShareUrl = _buildProductWebShareUrl(product);
    final shareText =
        'Check out ${product.name} on MUDAY.\n\nOpen in the app: $appShareUrl\n\nWeb: $webShareUrl';

    await ShareHelper.shareText(
      context: context,
      text: shareText,
      subject: 'Check out ${product.name} on MUDAY',
      title: 'Share ${product.name}',
      copiedMessage: 'Product link copied to clipboard!',
      failureMessage:
          'Unable to share this product right now. Please try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopWeb = kIsWeb && MediaQuery.sizeOf(context).width >= 1024;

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

              if (isDesktopWeb) {
                return _buildDesktopProductDetail(
                  context,
                  product,
                  isLimitedAccess,
                );
              }

              return Stack(
                children: [
                  CustomScrollView(
                    slivers: [
                      _ImageGallery(
                        product: product,
                        currentImageIndex: _currentImageIndex,
                        isLimitedAccess: isLimitedAccess,
                        onRestrictedTap:
                            () => _openRegistrationFeeGate(context),
                        onSharePressed: () => _shareProduct(product),
                        onReportPressed:
                            () => showReportContentDialog(
                              context,
                              targetId: product.id,
                              contentType: ReportContentType.product,
                              contentTitle: product.name,
                            ),
                        onPageChanged:
                            (index) =>
                                setState(() => _currentImageIndex = index),
                      ),
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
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
                                  if (isLimitedAccess)
                                    const SizedBox(height: 10),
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
                                    title: 'Description',
                                    content: Text(
                                      product.description,
                                      style: AppDesignSystem.bodyMedium
                                          .copyWith(height: 1.6),
                                    ),
                                  ),
                                  if (product.material.isNotEmpty ||
                                      product.style.isNotEmpty)
                                    _ExpandableSection(
                                      title: 'Materials & Care',
                                      content: Text(
                                        '${product.material.isNotEmpty ? 'Material: ${product.material}\n' : ''}${product.style.isNotEmpty ? 'Style: ${product.style}' : ''}',
                                        style: AppDesignSystem.bodyMedium
                                            .copyWith(height: 1.6),
                                      ),
                                    ),
                                  const SizedBox(height: 32),
                                ],
                              ),
                            ),
                            ReviewSection(product: product),
                            const SizedBox(height: 40),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: _RecommendationList(
                                relatedProductsFuture: _relatedProductsFuture,
                                isLimitedAccess: isLimitedAccess,
                                onRestrictedTap:
                                    () => _openRegistrationFeeGate(context),
                              ),
                            ),
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: isDesktopWeb
          ? null
          : FutureBuilder<Product>(
              future: _productFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();
                final isLimitedAccess =
                    ref.watch(authServiceProvider).hasLimitedAccess;
                return _BottomBar(
                  product: snapshot.data!,
                  isLimitedAccess: isLimitedAccess,
                  onRestrictedTap: () => _openRegistrationFeeGate(context),
                );
              },
            ),
    );
  }

  Widget _buildDesktopProductDetail(
    BuildContext context,
    Product product,
    bool isLimitedAccess,
  ) {
    final wishlistState = ref.watch(wishlistProvider);
    final isInWishlist = wishlistState.isInWishlist(product.id);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Web Header Bar (Back button, breadcrumbs, actions)
          SafeArea(
            bottom: false,
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('Back'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppDesignSystem.warmBrown,
                      side: BorderSide(
                        color: AppDesignSystem.warmBrown.withValues(alpha: 0.3),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    product.category.toUpperCase(),
                    style: TextStyle(
                      color: AppDesignSystem.warmBrown.withValues(alpha: 0.6),
                      fontSize: 12,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  // Wishlist button
                  IconButton(
                    icon: Icon(
                      isInWishlist ? Icons.favorite : Icons.favorite_border,
                      color: isInWishlist ? Colors.red : AppDesignSystem.warmBrown,
                    ),
                    tooltip: 'Wishlist',
                    onPressed: () {
                      if (isLimitedAccess) {
                        _openRegistrationFeeGate(context);
                        return;
                      }
                      final notifier = ref.read(wishlistProvider.notifier);
                      if (isInWishlist) {
                        notifier.removeFromWishlist(product.id);
                      } else {
                        notifier.addToWishlist(
                          ProductGrid.createDefaultCartItem(product),
                        );
                      }
                    },
                  ),
                  // Share button
                  IconButton(
                    icon: const Icon(Icons.share_outlined),
                    color: AppDesignSystem.warmBrown,
                    tooltip: 'Share',
                    onPressed: () => _shareProduct(product),
                  ),
                  // Report button
                  IconButton(
                    icon: const Icon(Icons.flag_outlined),
                    color: AppDesignSystem.warmBrown,
                    tooltip: 'Report',
                    onPressed: () => showReportContentDialog(
                      context,
                      targetId: product.id,
                      contentType: ReportContentType.product,
                      contentTitle: product.name,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(
            color: AppDesignSystem.warmBrown.withValues(alpha: 0.15),
            height: 1,
          ),

          // Main 2-Column Content Area (constrained to modern max width)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: WebLayout.contentMaxWidth),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left Column: Interactive Image Gallery (50% width)
                    Expanded(
                      flex: 50,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Main large image display
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              height: 480,
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                border: Border.all(
                                  color: AppDesignSystem.warmBrown
                                      .withValues(alpha: 0.12),
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (product.images.isNotEmpty)
                                    GestureDetector(
                                      onTap: () {
                                        FullScreenImageViewer.open(
                                          context,
                                          images: product.images,
                                          initialIndex: _currentImageIndex,
                                          title: product.name,
                                        );
                                      },
                                      child: CachedNetworkImage(
                                        imageUrl: normalizeImageUrlForDisplay(
                                          product.images[_currentImageIndex.clamp(
                                            0,
                                            product.images.length - 1,
                                          )],
                                        ),
                                        fit: BoxFit.contain,
                                        placeholder: (context, url) =>
                                            Container(color: Colors.grey[100]),
                                        errorWidget: (context, url, err) =>
                                            const Center(
                                              child: Icon(
                                                Icons.image_not_supported_outlined,
                                                size: 48,
                                                color: Colors.grey,
                                              ),
                                            ),
                                      ),
                                    )
                                  else
                                    const Center(
                                      child: Icon(
                                        Icons.image_not_supported_outlined,
                                        size: 48,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  // Zoom hint
                                  Positioned(
                                    bottom: 12,
                                    right: 12,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.6),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.zoom_in,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Click to zoom',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Thumbnail strip
                          if (product.images.length > 1)
                            SizedBox(
                              height: 72,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: product.images.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final isSelected = index == _currentImageIndex;
                                  return InkWell(
                                    onTap: () => setState(
                                      () => _currentImageIndex = index,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      width: 72,
                                      height: 72,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: isSelected
                                              ? AppDesignSystem.primary
                                              : AppDesignSystem.warmBrown
                                                  .withValues(alpha: 0.2),
                                          width: isSelected ? 2.5 : 1,
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: CachedNetworkImage(
                                          imageUrl: normalizeImageUrlForDisplay(
                                            product.images[index],
                                          ),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 40),

                    // Right Column: Product Info & Actions (50% width)
                    Expanded(
                      flex: 50,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _ProductInfo(
                            product: product,
                            isLimitedAccess: isLimitedAccess,
                            onRestrictedTap:
                                () => _openRegistrationFeeGate(context),
                          ),
                          if (isLimitedAccess) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Limited preview: complete payment to unlock full shopping actions.',
                              style: AppDesignSystem.bodySmall.copyWith(
                                color: AppDesignSystem.warmBrown,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          // Actions Panel
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppDesignSystem.warmBrown
                                    .withValues(alpha: 0.15),
                              ),
                            ),
                            child: _BottomBar(
                              product: product,
                              isLimitedAccess: isLimitedAccess,
                              onRestrictedTap:
                                  () => _openRegistrationFeeGate(context),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _ExpandableSection(
                            title: 'Description',
                            content: Text(
                              product.description,
                              style: AppDesignSystem.bodyMedium
                                  .copyWith(height: 1.6),
                            ),
                          ),
                          if (product.material.isNotEmpty ||
                              product.style.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _ExpandableSection(
                              title: 'Materials & Care',
                              content: Text(
                                '${product.material.isNotEmpty ? 'Material: ${product.material}\n' : ''}${product.style.isNotEmpty ? 'Style: ${product.style}' : ''}',
                                style: AppDesignSystem.bodyMedium
                                    .copyWith(height: 1.6),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Reviews Section
          ReviewSection(product: product),
          const SizedBox(height: 40),

          // Recommendations
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: _RecommendationList(
              relatedProductsFuture: _relatedProductsFuture,
              isLimitedAccess: isLimitedAccess,
              onRestrictedTap: () => _openRegistrationFeeGate(context),
            ),
          ),
          const SizedBox(height: 48),

          // Web Footer
          const WebFooter(),
        ],
      ),
    );
  }

  Widget _buildErrorDisplay(Object? error) {
    // Log the error!
    Logger().e(
      'Product detail error',
      error: error,
      stackTrace: StackTrace.current,
    );

    final isNoInternet = _isNetworkError(error);
    final message =
        isNoInternet
            ? 'No internet connection. Check your network and try again.'
            : 'We could not load this product right now. Error: ${error.toString().substring(0, 100)}';

    return CustomErrorWidget(
      message: message,
      icon: isNoInternet ? Icons.wifi_off : Icons.error_outline,
      onRetry:
          () => setState(() {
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
  final VoidCallback onSharePressed;
  final VoidCallback? onReportPressed;

  const _ImageGallery({
    required this.product,
    required this.currentImageIndex,
    required this.onPageChanged,
    required this.isLimitedAccess,
    required this.onRestrictedTap,
    required this.onSharePressed,
    this.onReportPressed,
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
        icon: const _GalleryActionIcon(icon: Icons.arrow_back_ios_new),
        onPressed: () => context.pop(),
      ),
      actions: [
        Consumer(
          builder: (context, ref, child) {
            final wishlistState = ref.watch(wishlistProvider);
            final isInWishlist = wishlistState.isInWishlist(product.id);
            return IconButton(
              icon: _GalleryActionIcon(
                icon: isInWishlist ? Icons.favorite : Icons.favorite_border,
                color: isInWishlist ? Colors.red : Colors.black,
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
                  notifier.addToWishlist(
                    ProductGrid.createDefaultCartItem(product),
                  );
                }
              },
            );
          },
        ),
        IconButton(
          icon: const _GalleryActionIcon(icon: Icons.ios_share),
          onPressed: isLimitedAccess ? onRestrictedTap : onSharePressed,
        ),
        if (onReportPressed != null)
          IconButton(
            icon: const _GalleryActionIcon(icon: Icons.flag_outlined),
            tooltip: 'Report Product',
            onPressed: onReportPressed,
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
                return GestureDetector(
                  onTap: () {
                    FullScreenImageViewer.open(
                      context,
                      images: product.images,
                      initialIndex: index,
                      title: product.name,
                    );
                  },
                  child: CachedNetworkImage(
                    imageUrl: normalizeImageUrlForDisplay(
                      product.images[index],
                    ),
                    fit: BoxFit.cover,
                    placeholder:
                        (context, url) => Container(color: Colors.grey[100]),
                    errorWidget:
                        (context, url, err) => Container(
                          color: Colors.grey[100],
                          child: const Icon(
                            Icons.image_not_supported_outlined,
                            color: Colors.grey,
                          ),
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
                        color:
                            currentImageIndex == index
                                ? Colors.black
                                : Colors.black38,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            // Tap to expand / zoom badge
            if (product.images.isNotEmpty)
              Positioned(
                bottom: 16,
                right: 16,
                child: GestureDetector(
                  onTap: () {
                    FullScreenImageViewer.open(
                      context,
                      images: product.images,
                      initialIndex: currentImageIndex,
                      title: product.name,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.zoom_in_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Tap to zoom',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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

class _GalleryActionIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _GalleryActionIcon({required this.icon, this.color = Colors.black});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
      ),
      child: Icon(icon, color: color, size: 19),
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
          style: AppDesignSystem.headlineSmall.copyWith(
            fontWeight: FontWeight.w700,
            color: Colors.black,
            height: 1.15,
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
                  Icons.arrow_outward_rounded,
                  size: 13,
                  color: AppDesignSystem.warmBrown.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),

        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  PriceDisplay(
                    product.finalPrice,
                    sourceCurrency: product.currency,
                    style: AppDesignSystem.titleLarge.copyWith(
                      fontWeight: FontWeight.w800,
                      color: Colors.black,
                      fontSize: 22,
                    ),
                  ),
                  if (product.discountPercentage > 0)
                    PriceDisplay(
                      product.price,
                      sourceCurrency: product.currency,
                      style: AppDesignSystem.bodySmall.copyWith(
                        decoration: TextDecoration.lineThrough,
                        color: Colors.grey,
                      ),
                    ),
                  if (product.discountPercentage > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '-${product.discountPercentage.toInt()}%',
                        style: AppDesignSystem.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.star_rounded,
                  color: AppDesignSystem.primary,
                  size: 17,
                ),
                const SizedBox(width: 3),
                Text(
                  product.rating.toStringAsFixed(1),
                  style: AppDesignSystem.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () => context.push('/size-guide'),
              icon: const Icon(Icons.straighten_rounded, size: 16),
              label: const Text('Size guide'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: AppDesignSystem.warmBrown,
                textStyle: AppDesignSystem.labelSmall.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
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
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
      ),
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          content,
        ],
      ),
    );
  }
}

class ReviewSection extends StatelessWidget {
  final Product product;

  const ReviewSection({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    if (product.id.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReviewsSection(productId: product.id),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder:
                      (context) => Scaffold(
                        appBar: AppBar(title: const Text('Reviews')),
                        body: SafeArea(
                          child: SingleChildScrollView(
                            child: Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: ReviewsSection(productId: product.id),
                            ),
                          ),
                        ),
                      ),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.black.withValues(alpha: 0.24)),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 14),
              textStyle: AppDesignSystem.labelLarge.copyWith(
                fontWeight: FontWeight.w700,
              ),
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
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You May Also Like',
              style: AppDesignSystem.headlineSmall.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 286,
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
                            borderRadius: BorderRadius.circular(8),
                            child: CachedNetworkImage(
                              imageUrl: normalizeImageUrlForDisplay(
                                related.imageUrl,
                              ),
                              height: 190,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            related.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppDesignSystem.labelLarge.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          PriceDisplay(
                            related.finalPrice,
                            sourceCurrency: related.currency,
                            style: AppDesignSystem.titleSmall.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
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

class _BottomBar extends ConsumerWidget {
  final Product product;
  final bool isLimitedAccess;
  final VoidCallback onRestrictedTap;

  const _BottomBar({
    required this.product,
    required this.isLimitedAccess,
    required this.onRestrictedTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        border: Border(
          top: BorderSide(color: Colors.black.withValues(alpha: 0.1)),
        ),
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
            Expanded(
              child: ElevatedButton(
                onPressed: () => _showCallChannelChooser(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.call_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Call seller'),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showChatChannelChooser(context, ref),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.black.withValues(alpha: 0.25)),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.chat_bubble_outline, size: 18),
                label: const Text('Chat seller'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPhoneNumber(String phone) {
    // Remove all non-digit characters
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');

    // Handle Ethiopian numbers
    if (digits.startsWith('09')) {
      // Local Ethiopian number: 09xxxxxxxx → replace 0 with +251
      return '+251${digits.substring(1)}';
    } else if (digits.startsWith('251')) {
      // Already has country code without +: 251xxxxxxxx → add +
      return '+$digits';
    } else if (digits.startsWith('9') && digits.length == 9) {
      // Only 9xxxxxxx → add +251
      return '+251$digits';
    }
    // Return digits only if we can't format for Ethiopia
    return digits;
  }

  Future<void> _showCallChannelChooser(BuildContext context) async {
    if (isLimitedAccess) {
      onRestrictedTap();
      return;
    }

    final choice = await showModalBottomSheet<_CallChannel>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose call channel',
                  style: AppDesignSystem.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Call the seller directly or continue on WhatsApp.',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Colors.black,
                    child: Icon(Icons.call, color: Colors.white),
                  ),
                  title: const Text('Phone Call'),
                  subtitle: const Text('Open the phone dialer'),
                  onTap: () => Navigator.pop(sheetContext, _CallChannel.phone),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF25D366),
                    child: Icon(Icons.call, color: Colors.white),
                  ),
                  title: const Text('WhatsApp Call'),
                  subtitle: const Text(
                    'Open the seller in WhatsApp, then tap the call button',
                  ),
                  onTap:
                      () => Navigator.pop(sheetContext, _CallChannel.whatsapp),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (choice == null || !context.mounted) {
      return;
    }

    switch (choice) {
      case _CallChannel.phone:
        await _handleCall(context);
        break;
      case _CallChannel.whatsapp:
        await _openWhatsAppCall(context);
        break;
    }
  }

  Future<void> _handleCall(BuildContext context) async {
    final phone = product.sellerPhone?.trim();
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seller phone number is unavailable')),
      );
      return;
    }

    final formattedPhone = _formatPhoneNumber(phone);
    final uri = Uri(scheme: 'tel', path: formattedPhone);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the phone app')),
      );
    }
  }

  Future<void> _showChatChannelChooser(
    BuildContext context,
    WidgetRef ref,
  ) async {
    if (isLimitedAccess) {
      onRestrictedTap();
      return;
    }

    final authState = ref.read(authServiceProvider);
    if (!authState.isAuthenticated) {
      LoginPromotionalSheet.show(context);
      return;
    }

    final choice = await showModalBottomSheet<_ChatChannel>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose chat channel',
                  style: AppDesignSystem.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Continue the conversation in the app or use WhatsApp.',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Colors.black,
                    child: Icon(Icons.chat_bubble_outline, color: Colors.white),
                  ),
                  title: const Text('In-App Chat'),
                  subtitle: const Text('Open the built-in messaging thread'),
                  onTap: () => Navigator.pop(sheetContext, _ChatChannel.inApp),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF25D366),
                    child: Icon(Icons.chat_bubble_outline, color: Colors.white),
                  ),
                  title: const Text('WhatsApp Chat'),
                  subtitle: const Text('Start the conversation on WhatsApp'),
                  onTap:
                      () => Navigator.pop(sheetContext, _ChatChannel.whatsapp),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (choice == null || !context.mounted) {
      return;
    }

    switch (choice) {
      case _ChatChannel.inApp:
        _openInAppChat(context, authState);
        break;
      case _ChatChannel.whatsapp:
        await _openWhatsAppChat(context);
        break;
    }
  }

  void _openInAppChat(BuildContext context, dynamic authState) {
    final sellerId = product.sellerId?.trim();
    if (sellerId == null || sellerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This product has no available seller chat'),
        ),
      );
      return;
    }

    context.push(
      '/product/${product.id}/chat',
      extra: {
        'sellerId': sellerId,
        'buyerId': authState.user?.id,
        'productName': product.name,
        'sellerName': product.sellerName,
        'initialProduct': ProductSnapshot(
          id: product.id,
          name: product.name,
          imageUrl: product.images.isNotEmpty ? product.images.first : null,
          price: product.finalPrice,
          originalPrice: product.discountPercentage > 0 ? product.price : null,
          currency: product.currency,
          category: product.category,
          description: product.description,
        ),
      },
    );
  }

  Future<void> _openWhatsAppChat(BuildContext context) async {
    final phone = product.sellerPhone?.trim();
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seller WhatsApp number is unavailable')),
      );
      return;
    }

    // Format phone number, then remove the '+' for wa.me
    final formattedPhone = _formatPhoneNumber(phone).replaceAll('+', '');
    final message = Uri.encodeComponent(
      'Hello, I am interested in ${product.name}.',
    );
    final uri = Uri.parse('https://wa.me/$formattedPhone?text=$message');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open WhatsApp')));
    }
  }

  Future<void> _openWhatsAppCall(BuildContext context) async {
    final phone = product.sellerPhone?.trim();
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seller WhatsApp number is unavailable')),
      );
      return;
    }

    final formattedPhone = _formatPhoneNumber(phone).replaceAll('+', '');
    if (formattedPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seller WhatsApp number is unavailable')),
      );
      return;
    }

    final uri = Uri.parse('https://wa.me/$formattedPhone');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'WhatsApp opened. Tap the phone icon to call the seller.',
          ),
        ),
      );
    } else if (!launched && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open WhatsApp')));
    }
  }
}

enum _CallChannel { phone, whatsapp }

enum _ChatChannel { inApp, whatsapp }
