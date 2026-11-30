import 'dart:io' show SocketException;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/moderation/data/models/report_model.dart';
import 'package:zemen/features/moderation/presentation/widgets/report_content_dialog.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/products/presentation/providers/recently_viewed_provider.dart';
import 'package:zemen/features/products/presentation/widgets/full_screen_image_viewer.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/reviews/presentation/reviews/reviews_section.dart';
import 'package:zemen/features/shell/presentation/widgets/modern_web_header.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/utils/share_helper.dart';
import 'package:zemen/shared/widgets/add_to_cart_sheet.dart';
import 'package:zemen/shared/widgets/custom_error_widget.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';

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
  final ScrollController _scrollController = ScrollController();

  ProductService get _productService => ref.read(productServiceProvider);

  int _currentImageIndex = 0;
  bool _showBarTitle = false;

  late Future<Product> _productFuture;
  late Future<List<Product>> _relatedProductsFuture = Future.value([]);

  @override
  void initState() {
    super.initState();
    _productFuture = _fetchProductDetails();
    _initRelatedProducts();
    _scrollController.addListener(_handleScroll);
    _productFuture.then((product) {
      ref.read(recentlyViewedProvider.notifier).addProduct(product);
    }).ignore();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    final shouldShow =
        _scrollController.hasClients && _scrollController.offset > 320;
    if (shouldShow != _showBarTitle && mounted) {
      setState(() => _showBarTitle = shouldShow);
    }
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
    return widget.allowInLimitedAccess ||
        allowedIds.contains(widget.productId);
  }

  Future<void> _openRegistrationFeeGate() async {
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

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _addToCart(Product product, {required bool isLimitedAccess}) {
    if (isLimitedAccess) {
      _openRegistrationFeeGate();
      return;
    }
    AddToCartBottomSheet.show(context, product, currency: product.currency);
  }

  void _toggleWishlist(Product product, {required bool isLimitedAccess}) {
    if (isLimitedAccess) {
      _openRegistrationFeeGate();
      return;
    }
    final notifier = ref.read(wishlistProvider.notifier);
    if (ref.read(wishlistProvider).isInWishlist(product.id)) {
      notifier.removeFromWishlist(product.id);
    } else {
      notifier.addToWishlist(ProductGrid.createDefaultCartItem(product));
    }
  }

  void _reportProduct(Product product, {required bool isLimitedAccess}) {
    if (isLimitedAccess) {
      _openRegistrationFeeGate();
      return;
    }
    showReportContentDialog(
      context,
      targetId: product.id,
      contentType: ReportContentType.product,
      contentTitle: product.name,
    );
  }

  void _openShop(Product product, {required bool isLimitedAccess}) {
    if (isLimitedAccess) {
      _openRegistrationFeeGate();
      return;
    }
    final sellerId = product.sellerId?.trim();
    if (sellerId == null || sellerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This seller has no public shop yet')),
      );
      return;
    }
    context.push('/seller/$sellerId');
  }

  List<String> _galleryImages(Product product) {
    final urls = <String>[];
    for (final image in product.images) {
      final resolved = normalizeImageUrlForDisplay(image);
      if (resolved.isNotEmpty) urls.add(resolved);
    }
    if (urls.isEmpty && product.thumbnailUrl != null) {
      final resolved = normalizeImageUrlForDisplay(product.thumbnailUrl!);
      if (resolved.isNotEmpty) urls.add(resolved);
    }
    return urls;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktopWeb = WebLayout.isDesktopWeb(context);
    final isWide = isDesktopWeb;

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: FutureBuilder<Product>(
        future: _productFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildShell(
              isDesktopWeb: isDesktopWeb,
              child: SkeletonLoading.productDetail(context),
            );
          }
          if (snapshot.hasError) {
            return _buildShell(
              isDesktopWeb: isDesktopWeb,
              child: _buildErrorDisplay(snapshot.error!),
            );
          }
          final product = snapshot.data;
          if (product == null) {
            return _buildShell(
              isDesktopWeb: isDesktopWeb,
              child: const Center(child: Text('Product not found')),
            );
          }
          if (!_isAllowedInLimitedAccess()) {
            return _buildShell(
              isDesktopWeb: isDesktopWeb,
              child: _buildLimitedAccessBlocked(product),
            );
          }
          return isWide
              ? _buildDesktopProductDetail(context, product)
              : _buildMobileProductDetail(context, product);
        },
      ),
      bottomNavigationBar: FutureBuilder<Product>(
        future: _productFuture,
        builder: (context, snapshot) {
          final product = snapshot.data;
          if (product == null || isWide) {
            return const SizedBox.shrink();
          }
          if (!_isAllowedInLimitedAccess()) {
            return const SizedBox.shrink();
          }
          return _MobileBuyBar(
            product: product,
            onAddToCart: () => _addToCart(product, isLimitedAccess: false),
            onChat: () => _showChatChannelChooser(
              product,
              isLimitedAccess: false,
            ),
          );
        },
      ),
    );
  }

  Widget _buildShell({
    required bool isDesktopWeb,
    required Widget child,
  }) {
    if (!isDesktopWeb) {
      return SafeArea(child: child);
    }
    return Column(
      children: [
        const ModernWebHeader(selectedIndex: 0),
        Expanded(child: child),
      ],
    );
  }

  Widget _buildMobileProductDetail(BuildContext context, Product product) {
    final images = _galleryImages(product);
    final isInWishlist = ref.watch(wishlistProvider).isInWishlist(product.id);
    final specRows = _specRows(product);

    return Stack(
      children: [
        const Positioned.fill(child: _PatternBackdrop()),
        CustomScrollView(
          controller: _scrollController,
          slivers: [
            _buildMobileAppBar(product, isInWishlist),
            SliverToBoxAdapter(
              child: _ProductGallery(
                product: product,
                images: images,
                heroTag: widget.heroTag,
                currentIndex: _currentImageIndex,
                onPageChanged: (index) =>
                    setState(() => _currentImageIndex = index),
                onOpenViewer: (index) => FullScreenImageViewer.open(
                  context,
                  images: images,
                  initialIndex: index,
                  title: product.name,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _ProductHeadline(product: product),
                  const SizedBox(height: 16),
                  _PriceRow(product: product),
                  const SizedBox(height: 12),
                  _StockLine(product: product),
                  const SizedBox(height: 20),
                  _SellerCard(
                    product: product,
                    onOpenShop: () => _openShop(product, isLimitedAccess: false),
                  ),
                  const SizedBox(height: 12),
                  _ContactRow(
                    onChat: () =>
                        _showChatChannelChooser(product, isLimitedAccess: false),
                    onCall: () =>
                        _showCallChannelChooser(product, isLimitedAccess: false),
                  ),
                  if (product.features.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    _HighlightList(items: product.features),
                  ],
                  if (product.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      eyebrow: 'Overview',
                      title: 'About this product',
                    ),
                    _ExpandableText(text: product.description),
                  ],
                  if (specRows.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      eyebrow: 'Specifications',
                      title: 'Product details',
                    ),
                    _SpecTable(rows: specRows),
                  ],
                  if (product.careInstructions.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const _SectionHeading(
                      eyebrow: 'Care',
                      title: 'Looking after it',
                    ),
                    _HighlightList(
                      items: product.careInstructions,
                      icon: Icons.spa_outlined,
                    ),
                  ],
                  const SizedBox(height: 28),
                  const _SectionHeading(
                    eyebrow: 'Delivery',
                    title: 'Getting it to you',
                  ),
                  const _DeliveryCard(),
                  const SizedBox(height: 32),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ReviewSection(product: product),
              ),
            ),
            SliverToBoxAdapter(
              child: _RecommendationList(
                productsFuture: _relatedProductsFuture,
                onOpenProduct: (product) => context.push(
                  '/product/${product.id}',
                  extra: {'heroTag': 'recommended-${product.id}'},
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ],
    );
  }

  SliverAppBar _buildMobileAppBar(Product product, bool isInWishlist) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SliverAppBar(
      pinned: true,
      backgroundColor: AppDesignSystem.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0.5,
      shadowColor: AppDesignSystem.border,
      toolbarHeight: 60,
      leadingWidth: 64,
      leading: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Center(
          child: _RoundIconButton(
            icon: Icons.arrow_back,
            tooltip: 'Back',
            onPressed: _goBack,
          ),
        ),
      ),
      titleSpacing: 4,
      title: AnimatedOpacity(
        opacity: _showBarTitle ? 1 : 0,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 180),
        child: Text(
          product.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppDesignSystem.titleSmall.copyWith(
            fontWeight: FontWeight.w700,
            color: AppDesignSystem.heading,
          ),
        ),
      ),
      actions: [
        _RoundIconButton(
          icon: Icons.ios_share,
          tooltip: 'Share product',
          onPressed: () => _shareProduct(product),
        ),
        const SizedBox(width: 4),
        _RoundIconButton(
          icon: isInWishlist ? Icons.favorite : Icons.favorite_border,
          tooltip: isInWishlist ? 'Remove from wishlist' : 'Save to wishlist',
          color: isInWishlist ? AppDesignSystem.primary : null,
          onPressed: () => _toggleWishlist(product, isLimitedAccess: false),
        ),
        PopupMenuButton<String>(
          tooltip: 'More options',
          icon: const Icon(Icons.more_horiz, size: 22),
          color: AppDesignSystem.surface,
          onSelected: (value) {
            if (value == 'report') {
              _reportProduct(product, isLimitedAccess: false);
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'report',
              child: Row(
                children: [
                  Icon(
                    Icons.flag_outlined,
                    size: 18,
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  const Text('Report this product'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildDesktopProductDetail(BuildContext context, Product product) {
    final images = _galleryImages(product);
    final isInWishlist = ref.watch(wishlistProvider).isInWishlist(product.id);
    final specRows = _specRows(product);

    return Stack(
      children: [
        const Positioned.fill(child: _PatternBackdrop()),
        Column(
          children: [
            if (kIsWeb) const ModernWebHeader(selectedIndex: 0),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                child: Column(
                  children: [
                    _DesktopToolbar(
                      product: product,
                      isInWishlist: isInWishlist,
                      onHome: () => context.go('/'),
                      onCategory: () => context.push('/products/all'),
                      onShare: () => _shareProduct(product),
                      onToggleWishlist: () =>
                          _toggleWishlist(product, isLimitedAccess: false),
                      onReport: () =>
                          _reportProduct(product, isLimitedAccess: false),
                    ),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1400),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(40, 8, 40, 56),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 55,
                                child: _ProductGallery(
                                  product: product,
                                  images: images,
                                  heroTag: widget.heroTag,
                                  currentIndex: _currentImageIndex,
                                  onPageChanged: (index) => setState(
                                    () => _currentImageIndex = index,
                                  ),
                                  onOpenViewer: (index) =>
                                      FullScreenImageViewer.open(
                                        context,
                                        images: images,
                                        initialIndex: index,
                                        title: product.name,
                                      ),
                                  desktop: true,
                                ),
                              ),
                              const SizedBox(width: 56),
                              Expanded(
                                flex: 45,
                                child: _DesktopBuyPanel(
                                  product: product,
                                  onAddToCart: () => _addToCart(
                                    product,
                                    isLimitedAccess: false,
                                  ),
                                  onChat: () => _showChatChannelChooser(
                                    product,
                                    isLimitedAccess: false,
                                  ),
                                  onCall: () => _showCallChannelChooser(
                                    product,
                                    isLimitedAccess: false,
                                  ),
                                  onOpenShop: () => _openShop(
                                    product,
                                    isLimitedAccess: false,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    _buildDetailBand(product, specRows),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(40, 56, 40, 8),
                          child: ReviewSection(product: product),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(40, 40, 40, 48),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1400),
                          child: _RecommendationList(
                            productsFuture: _relatedProductsFuture,
                            horizontalPadding: 0,
                            onOpenProduct: (related) => context.push(
                              '/product/${related.id}',
                              extra: {'heroTag': 'recommended-${related.id}'},
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (kIsWeb) const WebFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailBand(Product product, List<MapEntry<String, String>> specs) {
    return Container(
      width: double.infinity,
      color: AppDesignSystem.surface,
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 55,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeading(
                        eyebrow: 'Overview',
                        title: 'About this product',
                      ),
                      _ExpandableText(
                        text: product.description.trim().isEmpty
                            ? 'The seller has not added a description yet.'
                            : product.description,
                        collapsedLines: 6,
                      ),
                      if (product.features.isNotEmpty) ...[
                        const SizedBox(height: 28),
                        _HighlightList(items: product.features),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 56),
                Expanded(
                  flex: 45,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (specs.isNotEmpty) ...[
                        const _SectionHeading(
                          eyebrow: 'Specifications',
                          title: 'Product details',
                        ),
                        _SpecTable(rows: specs),
                        const SizedBox(height: 28),
                      ],
                      if (product.careInstructions.isNotEmpty) ...[
                        const _SectionHeading(
                          eyebrow: 'Care',
                          title: 'Looking after it',
                        ),
                        _HighlightList(
                          items: product.careInstructions,
                          icon: Icons.spa_outlined,
                        ),
                        const SizedBox(height: 28),
                      ],
                      const _SectionHeading(
                        eyebrow: 'Delivery',
                        title: 'Getting it to you',
                      ),
                      const _DeliveryCard(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<MapEntry<String, String>> _specRows(Product product) {
    final rows = <MapEntry<String, String>>[];
    for (final raw in product.specifications) {
      final text = raw.trim();
      if (text.isEmpty) continue;
      final separator = text.indexOf(':');
      if (separator > 0) {
        rows.add(
          MapEntry(
            text.substring(0, separator).trim(),
            text.substring(separator + 1).trim(),
          ),
        );
      } else {
        rows.add(MapEntry('Detail', text));
      }
    }
    final sku = product.sku?.trim();
    if (sku != null && sku.isNotEmpty) {
      rows.add(MapEntry('SKU', sku));
    }
    if (product.occasion.isNotEmpty) {
      rows.add(MapEntry('Occasion', product.occasion.join(', ')));
    }
    return rows;
  }

  Widget _buildErrorDisplay(Object error) {
    Logger().e(
      'Product detail error',
      error: error,
      stackTrace: StackTrace.current,
    );

    final isNoInternet = _isNetworkError(error);
    final message =
        isNoInternet
            ? 'You appear to be offline. Reconnect and try again.'
            : 'We could not load this product right now. Please try again.';

    return CustomErrorWidget(
      message: message,
      icon: isNoInternet ? Icons.wifi_off : Icons.error_outline,
      onRetry:
          () => setState(() {
            _productFuture = _fetchProductDetails();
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
        text.contains('offline');
  }

  Widget _buildLimitedAccessBlocked(Product product) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppDesignSystem.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline,
                    color: AppDesignSystem.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Unlock this listing',
                  textAlign: TextAlign.center,
                  style: AppDesignSystem.titleLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppDesignSystem.heading,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Complete your seller registration to browse every product on MUDAY.',
                  textAlign: TextAlign.center,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: _openRegistrationFeeGate,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppDesignSystem.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Complete registration'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _goBack,
                  child: Text(
                    'Go back',
                    style: TextStyle(color: AppDesignSystem.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showCallChannelChooser(
    Product product, {
    required bool isLimitedAccess,
  }) async {
    if (isLimitedAccess) {
      _openRegistrationFeeGate();
      return;
    }

    final choice = await showModalBottomSheet<_CallChannel>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppDesignSystem.surface,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return _ChannelSheet(
          title: 'Choose call channel',
          subtitle: 'Call the seller directly or continue on WhatsApp.',
          options: [
            _ChannelOption(
              icon: Icons.call,
              background: AppDesignSystem.primary,
              title: 'Phone Call',
              subtitle: 'Open the phone dialer',
              onTap: () => Navigator.pop(sheetContext, _CallChannel.phone),
            ),
            _ChannelOption(
              icon: Icons.call,
              background: const Color(0xFF25D366),
              title: 'WhatsApp Call',
              subtitle: 'Open the seller in WhatsApp, then tap call',
              onTap: () => Navigator.pop(sheetContext, _CallChannel.whatsapp),
            ),
          ],
        );
      },
    );

    if (choice == null || !mounted) return;

    switch (choice) {
      case _CallChannel.phone:
        await _handleCall(product);
        break;
      case _CallChannel.whatsapp:
        await _openWhatsAppCall(product);
        break;
    }
  }

  Future<void> _handleCall(Product product) async {
    final phone = product.sellerPhone?.trim();
    if (phone == null || phone.isEmpty) {
      _showSnack('Seller phone number is unavailable');
      return;
    }

    final formattedPhone = _formatPhoneNumber(phone);
    final uri = Uri(scheme: 'tel', path: formattedPhone);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      _showSnack('Could not open the phone app');
    }
  }

  Future<void> _showChatChannelChooser(
    Product product, {
    required bool isLimitedAccess,
  }) async {
    if (isLimitedAccess) {
      _openRegistrationFeeGate();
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
      backgroundColor: AppDesignSystem.surface,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return _ChannelSheet(
          title: 'Choose chat channel',
          subtitle: 'Continue the conversation in the app or use WhatsApp.',
          options: [
            _ChannelOption(
              icon: Icons.chat_bubble_outline,
              background: AppDesignSystem.primary,
              title: 'In-App Chat',
              subtitle: 'Open the built-in messaging thread',
              onTap: () => Navigator.pop(sheetContext, _ChatChannel.inApp),
            ),
            _ChannelOption(
              icon: Icons.chat_bubble_outline,
              background: const Color(0xFF25D366),
              title: 'WhatsApp Chat',
              subtitle: 'Start the conversation on WhatsApp',
              onTap: () => Navigator.pop(sheetContext, _ChatChannel.whatsapp),
            ),
          ],
        );
      },
    );

    if (choice == null || !mounted) return;

    switch (choice) {
      case _ChatChannel.inApp:
        _openInAppChat(product, authState);
        break;
      case _ChatChannel.whatsapp:
        await _openWhatsAppChat(product);
        break;
    }
  }

  void _openInAppChat(Product product, dynamic authState) {
    final sellerId = product.sellerId?.trim();
    if (sellerId == null || sellerId.isEmpty) {
      _showSnack('This product has no available seller chat');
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

  Future<void> _openWhatsAppChat(Product product) async {
    final phone = product.sellerPhone?.trim();
    if (phone == null || phone.isEmpty) {
      _showSnack('Seller WhatsApp number is unavailable');
      return;
    }

    final formattedPhone = _formatPhoneNumber(phone).replaceAll('+', '');
    final message = Uri.encodeComponent(
      'Hello, I am interested in ${product.name}.',
    );
    final uri = Uri.parse('https://wa.me/$formattedPhone?text=$message');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      _showSnack('Could not open WhatsApp');
    }
  }

  Future<void> _openWhatsAppCall(Product product) async {
    final phone = product.sellerPhone?.trim();
    if (phone == null || phone.isEmpty) {
      _showSnack('Seller WhatsApp number is unavailable');
      return;
    }

    final formattedPhone = _formatPhoneNumber(phone).replaceAll('+', '');
    if (formattedPhone.isEmpty) {
      _showSnack('Seller WhatsApp number is unavailable');
      return;
    }

    final uri = Uri.parse('https://wa.me/$formattedPhone');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (launched) {
      _showSnack('WhatsApp opened. Tap the phone icon to call the seller.');
    } else {
      _showSnack('Could not open WhatsApp');
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatPhoneNumber(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.startsWith('09')) {
      return '+251${digits.substring(1)}';
    } else if (digits.startsWith('251')) {
      return '+$digits';
    } else if (digits.startsWith('9') && digits.length == 9) {
      return '+251$digits';
    }
    return digits;
  }
}

/// Soft Ethiopian pattern texture. Used as a backdrop only, never as chrome.
class _PatternBackdrop extends StatelessWidget {
  const _PatternBackdrop();

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.dark) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: Opacity(
        opacity: 0.03,
        child: Image.asset(
          'assets/images/ethiopian_pattern_bg.jpg',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppDesignSystem.surfaceVariant,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: color ?? AppDesignSystem.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _Pill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final tone = AppDesignSystem.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tone.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: tone),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppDesignSystem.labelSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: tone,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscountBadge extends StatelessWidget {
  final int percent;

  const _DiscountBadge(this.percent);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppDesignSystem.primary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '-$percent%',
        style: AppDesignSystem.labelSmall.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _ProductGallery extends StatelessWidget {
  final Product product;
  final List<String> images;
  final String? heroTag;
  final int currentIndex;
  final ValueChanged<int> onPageChanged;
  final void Function(int index) onOpenViewer;
  final bool desktop;

  const _ProductGallery({
    required this.product,
    required this.images,
    required this.currentIndex,
    required this.onPageChanged,
    required this.onOpenViewer,
    this.heroTag,
    this.desktop = false,
  });

  int get _discountPercent => product.price > product.finalPrice
      ? (((product.price - product.finalPrice) / product.price) * 100).round()
      : 0;

  Widget _fallbackImage() {
    return Container(
      color: AppDesignSystem.surfaceVariant,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        size: 48,
        color: AppDesignSystem.onSurfaceVariant,
      ),
    );
  }

  Widget _imageAt(int index) {
    if (index < 0 || index >= images.length) return _fallbackImage();
    final Widget image = CachedNetworkImage(
      imageUrl: images[index],
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      placeholder: (context, url) =>
          Container(color: AppDesignSystem.surfaceVariant),
      errorWidget: (context, url, error) => _fallbackImage(),
    );
    if (heroTag != null && index == 0) {
      return Hero(tag: heroTag!, child: image);
    }
    return image;
  }

  @override
  Widget build(BuildContext context) {
    return desktop ? _buildDesktop(context) : _buildMobile(context);
  }

  Widget _buildMobile(BuildContext context) {
    return Semantics(
      label: 'Product photos',
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: AppDesignSystem.surfaceVariant,
              child: images.isEmpty
                  ? _fallbackImage()
                  : GestureDetector(
                      onTap: () => onOpenViewer(currentIndex),
                      child: PageView.builder(
                        itemCount: images.length,
                        onPageChanged: onPageChanged,
                        itemBuilder: (context, index) => _imageAt(index),
                      ),
                    ),
            ),
            if (_discountPercent > 0)
              Positioned(
                left: 16,
                top: 16,
                child: _DiscountBadge(_discountPercent),
              ),
            if (images.length > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: 16,
                child: _GalleryDots(
                  count: images.length,
                  index: currentIndex,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktop(BuildContext context) {
    final galleryHeight = (MediaQuery.sizeOf(context).height * 0.6).clamp(
      400.0,
      640.0,
    );

    final mainImage = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: galleryHeight,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: AppDesignSystem.surfaceVariant,
              child: images.isEmpty
                  ? _fallbackImage()
                  : GestureDetector(
                      onTap: () => onOpenViewer(currentIndex),
                      child: PageView.builder(
                        itemCount: images.length,
                        onPageChanged: onPageChanged,
                        itemBuilder: (context, index) => _imageAt(index),
                      ),
                    ),
            ),
            if (_discountPercent > 0)
              Positioned(
                left: 16,
                top: 16,
                child: _DiscountBadge(_discountPercent),
              ),
            if (images.length > 1)
              Positioned(
                right: 16,
                bottom: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${currentIndex + 1} / ${images.length}',
                    style: AppDesignSystem.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (images.length > 1) ...[
          SizedBox(
            width: 76,
            child: Column(
              children: [
                for (var i = 0; i < images.length && i < 6; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _GalleryThumbnail(
                      selected: i == currentIndex,
                      onTap: () => onPageChanged(i),
                      child: _imageAt(i),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 16),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              mainImage,
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.zoom_in,
                    size: 16,
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Tap the photo to zoom',
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GalleryThumbnail extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  const _GalleryThumbnail({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 72,
        height: 72,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? AppDesignSystem.heading
                : AppDesignSystem.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: child,
        ),
      ),
    );
  }
}

class _GalleryDots extends StatelessWidget {
  final int count;
  final int index;

  const _GalleryDots({required this.count, required this.index});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count && i < 8; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                width: i == index ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: i == index ? 1 : 0.55),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductHeadline extends StatelessWidget {
  final Product product;
  final bool large;

  const _ProductHeadline({required this.product, this.large = false});

  @override
  Widget build(BuildContext context) {
    final category = product.category.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (category.isNotEmpty)
          Text(
            category.toUpperCase(),
            style: AppDesignSystem.labelSmall.copyWith(
              color: AppDesignSystem.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
        if (category.isNotEmpty) const SizedBox(height: 8),
        Text(
          product.name,
          style: (large
                  ? AppDesignSystem.headlineMedium
                  : AppDesignSystem.titleLarge)
              .copyWith(
                fontSize: large ? 38 : 25,
                height: 1.2,
                letterSpacing: -0.6,
                fontWeight: FontWeight.w700,
                color: AppDesignSystem.heading,
              ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _RatingSummary(product: product),
            if (product.isVerifiedSeller)
              const _Pill(icon: Icons.verified, label: 'Verified seller')
            else
              _Pill(icon: Icons.storefront, label: 'Local seller'),
          ],
        ),
      ],
    );
  }
}

class _RatingSummary extends StatelessWidget {
  final Product product;

  const _RatingSummary({required this.product});

  @override
  Widget build(BuildContext context) {
    if (product.numReviews == 0) {
      return Text(
        'No reviews yet',
        style: AppDesignSystem.bodySmall.copyWith(
          color: AppDesignSystem.onSurfaceVariant,
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 18, color: Color(0xFFE0A200)),
        const SizedBox(width: 4),
        Text(
          product.rating.toStringAsFixed(1),
          style: AppDesignSystem.labelLarge.copyWith(
            fontWeight: FontWeight.w700,
            color: AppDesignSystem.heading,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '(${product.numReviews})',
          style: AppDesignSystem.bodySmall.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PriceRow extends StatelessWidget {
  final Product product;
  final bool large;

  const _PriceRow({required this.product, this.large = false});

  @override
  Widget build(BuildContext context) {
    final hasDiscount = product.price > product.finalPrice;
    final percent = product.discountPercentage > 0
        ? product.discountPercentage.round()
        : 0;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 8,
      children: [
        PriceDisplay(
          product.finalPrice,
          sourceCurrency: product.currency,
          style: AppDesignSystem.headlineMedium.copyWith(
            fontSize: large ? 36 : 30,
            fontWeight: FontWeight.w800,
            color: AppDesignSystem.heading,
            letterSpacing: -0.9,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (hasDiscount)
          PriceDisplay(
            product.price,
            sourceCurrency: product.currency,
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
              decoration: TextDecoration.lineThrough,
              decorationColor: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        if (percent > 0) _DiscountBadge(percent),
      ],
    );
  }
}

class _StockLine extends StatelessWidget {
  final Product product;

  const _StockLine({required this.product});

  @override
  Widget build(BuildContext context) {
    final inStock = product.countInStock > 0;
    final lowStock = inStock && product.countInStock <= 8;
    final tone = !inStock
        ? AppDesignSystem.error
        : lowStock
        ? AppDesignSystem.warning
        : AppDesignSystem.success;
    final label = !inStock
        ? 'Out of stock'
        : lowStock
        ? 'Only ${product.countInStock} left'
        : 'In stock';

    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppDesignSystem.bodySmall.copyWith(
              color: tone,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        if (inStock && product.numReviews > 0) ...[
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '· ${product.numReviews} reviews',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SellerCard extends StatelessWidget {
  final Product product;
  final VoidCallback onOpenShop;

  const _SellerCard({required this.product, required this.onOpenShop});

  @override
  Widget build(BuildContext context) {
    final sellerName = product.sellerName?.trim();
    final display = (sellerName == null || sellerName.isEmpty)
        ? 'MUDAY seller'
        : sellerName;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppDesignSystem.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.storefront_rounded,
              size: 22,
              color: AppDesignSystem.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  display,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppDesignSystem.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppDesignSystem.heading,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  product.isVerifiedSeller
                      ? 'Verified seller · Ethiopian marketplace'
                      : 'Local seller · Ethiopian marketplace',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onOpenShop,
            style: TextButton.styleFrom(
              foregroundColor: AppDesignSystem.primary,
              minimumSize: const Size(44, 44),
            ),
            child: const Text('Visit shop'),
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final VoidCallback onChat;
  final VoidCallback onCall;

  const _ContactRow({required this.onChat, required this.onCall});

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      foregroundColor: AppDesignSystem.heading,
      side: BorderSide(color: AppDesignSystem.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: AppDesignSystem.labelLarge.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onChat,
            style: style,
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('Chat seller'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onCall,
            style: style,
            icon: const Icon(Icons.call_outlined, size: 18),
            label: const Text('Call seller'),
          ),
        ),
      ],
    );
  }
}

class _HighlightList extends StatelessWidget {
  final List<String> items;
  final IconData icon;

  const _HighlightList({required this.items, this.icon = Icons.check_circle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    icon,
                    size: 18,
                    color: AppDesignSystem.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    items[i],
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.onSurface,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String eyebrow;
  final String title;

  const _SectionHeading({required this.eyebrow, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow.toUpperCase(),
            style: AppDesignSystem.labelSmall.copyWith(
              color: AppDesignSystem.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: AppDesignSystem.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppDesignSystem.heading,
              height: 1.2,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandableText extends StatefulWidget {
  final String text;
  final int collapsedLines;

  const _ExpandableText({required this.text, this.collapsedLines = 4});

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final canCollapse = widget.text.length > 220;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: Text(
            widget.text,
            maxLines: _expanded || !canCollapse ? null : widget.collapsedLines,
            overflow: _expanded || !canCollapse
                ? TextOverflow.clip
                : TextOverflow.ellipsis,
            style: AppDesignSystem.bodyLarge.copyWith(
              color: AppDesignSystem.onSurface,
              height: 1.65,
            ),
          ),
        ),
        if (canCollapse)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8),
                minimumSize: const Size(44, 44),
                foregroundColor: AppDesignSystem.primary,
                textStyle: AppDesignSystem.labelLarge.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(_expanded ? 'Show less' : 'Read more'),
            ),
          ),
      ],
    );
  }
}

class _SpecTable extends StatelessWidget {
  final List<MapEntry<String, String>> rows;

  const _SpecTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppDesignSystem.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : Border(
                        bottom: BorderSide(color: AppDesignSystem.border),
                      ),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 128,
                    child: Text(
                      rows[i].key,
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rows[i].value,
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.onSurface,
                        height: 1.4,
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
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppDesignSystem.border),
      ),
      child: Column(
        children: [
          _DeliveryRow(
            icon: Icons.local_shipping_outlined,
            title: 'Delivery',
            body:
                'Shipping options and costs are confirmed at checkout before you pay.',
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, thickness: 1),
          ),
          _DeliveryRow(
            icon: Icons.assignment_return_outlined,
            title: 'Returns',
            body: 'Message the seller to arrange a return or an exchange.',
          ),
        ],
      ),
    );
  }
}

class _DeliveryRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _DeliveryRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppDesignSystem.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppDesignSystem.titleSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppDesignSystem.heading,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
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
        const _SectionHeading(
          eyebrow: 'Reviews',
          title: 'What buyers are saying',
        ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppDesignSystem.border),
          ),
          child: ReviewsSection(productId: product.id),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder:
                      (context) => Scaffold(
                        backgroundColor: AppDesignSystem.background,
                        appBar: AppBar(
                          title: const Text('Reviews'),
                          backgroundColor: AppDesignSystem.surface,
                          surfaceTintColor: Colors.transparent,
                          foregroundColor: AppDesignSystem.heading,
                        ),
                        body: SafeArea(
                          child: SingleChildScrollView(
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: ReviewsSection(productId: product.id),
                            ),
                          ),
                        ),
                      ),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 50),
              side: const BorderSide(color: Color(0xFFE5E2DB)),
              foregroundColor: AppDesignSystem.heading,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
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
  final Future<List<Product>> productsFuture;
  final ValueChanged<Product> onOpenProduct;
  final double horizontalPadding;

  const _RecommendationList({
    required this.productsFuture,
    required this.onOpenProduct,
    this.horizontalPadding = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 32, horizontalPadding, 0),
      child: FutureBuilder<List<Product>>(
        future: productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildSkeleton(context);
          }
          final items = snapshot.data ?? const <Product>[];
          if (items.isEmpty) return const SizedBox.shrink();

          return LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = width >= 1000
                  ? 4
                  : width >= 640
                  ? 3
                  : 2;
              const spacing = 16.0;
              final itemWidth =
                  (width - spacing * (columns - 1)) / columns;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeading(
                    eyebrow: 'Discover',
                    title: 'You may also like',
                  ),
                  Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      for (final item in items.take(columns * 2))
                        SizedBox(
                          width: itemWidth,
                          child: _RecommendationCard(
                            product: item,
                            onTap: () => onOpenProduct(item),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSkeleton(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(eyebrow: 'Discover', title: 'You may also like'),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1000
                ? 4
                : constraints.maxWidth >= 640
                ? 3
                : 2;
            const spacing = 16.0;
            final itemWidth =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (var i = 0; i < columns * 2; i++)
                  SizedBox(
                    width: itemWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppDesignSystem.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppDesignSystem.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AspectRatio(
                            aspectRatio: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppDesignSystem.surfaceVariant,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 12,
                                  width: double.infinity,
                                  color: AppDesignSystem.surfaceVariant,
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  height: 12,
                                  width: itemWidth * 0.5,
                                  color: AppDesignSystem.surfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const _RecommendationCard({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppDesignSystem.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: AppDesignSystem.primary.withValues(alpha: 0.04),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppDesignSystem.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: ColoredBox(
                  color: AppDesignSystem.surfaceVariant,
                  child: product.imageUrl.isEmpty
                      ? Icon(
                          Icons.image_outlined,
                          size: 28,
                          color: AppDesignSystem.onSurfaceVariant,
                        )
                      : CachedNetworkImage(
                          imageUrl: normalizeImageUrlForDisplay(
                            product.imageUrl,
                          ),
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: AppDesignSystem.surfaceVariant,
                          ),
                          errorWidget: (context, url, error) => Icon(
                            Icons.image_outlined,
                            size: 28,
                            color: AppDesignSystem.onSurfaceVariant,
                          ),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.heading,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    PriceDisplay(
                      product.finalPrice,
                      sourceCurrency: product.currency,
                      style: AppDesignSystem.labelLarge.copyWith(
                        color: AppDesignSystem.heading,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopToolbar extends StatelessWidget {
  final Product product;
  final bool isInWishlist;
  final VoidCallback onHome;
  final VoidCallback onCategory;
  final VoidCallback onShare;
  final VoidCallback onToggleWishlist;
  final VoidCallback onReport;

  const _DesktopToolbar({
    required this.product,
    required this.isInWishlist,
    required this.onHome,
    required this.onCategory,
    required this.onShare,
    required this.onToggleWishlist,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppDesignSystem.bodySmall.copyWith(
      color: AppDesignSystem.onSurfaceVariant,
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(40, 18, 40, 10),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    InkWell(
                      onTap: onHome,
                      child: Text('Home', style: muted),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        Icons.chevron_right,
                        size: 14,
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                    InkWell(
                      onTap: onCategory,
                      child: Text('Products', style: muted),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        Icons.chevron_right,
                        size: 14,
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppDesignSystem.bodySmall.copyWith(
                          color: AppDesignSystem.heading,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              _ToolbarAction(
                icon: Icons.ios_share,
                label: 'Share',
                onTap: onShare,
              ),
              _ToolbarAction(
                icon: isInWishlist
                    ? Icons.favorite
                    : Icons.favorite_border,
                label: isInWishlist ? 'Saved' : 'Save',
                active: isInWishlist,
                onTap: onToggleWishlist,
              ),
              _ToolbarAction(
                icon: Icons.flag_outlined,
                label: 'Report',
                onTap: onReport,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolbarAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  const _ToolbarAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final tone = active ? AppDesignSystem.primary : AppDesignSystem.onSurface;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 16, color: tone),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: tone,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopBuyPanel extends StatelessWidget {
  final Product product;
  final VoidCallback onAddToCart;
  final VoidCallback onChat;
  final VoidCallback onCall;
  final VoidCallback onOpenShop;

  const _DesktopBuyPanel({
    required this.product,
    required this.onAddToCart,
    required this.onChat,
    required this.onCall,
    required this.onOpenShop,
  });

  @override
  Widget build(BuildContext context) {
    final inStock = product.countInStock > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ProductHeadline(product: product, large: true),
        const SizedBox(height: 20),
        _PriceRow(product: product, large: true),
        const SizedBox(height: 12),
        _StockLine(product: product),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton.icon(
            onPressed: inStock ? onAddToCart : null,
            style: FilledButton.styleFrom(
              backgroundColor: AppDesignSystem.heading,
              disabledBackgroundColor: AppDesignSystem.surfaceVariant,
              foregroundColor: Colors.white,
              disabledForegroundColor: AppDesignSystem.onSurfaceVariant,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: AppDesignSystem.titleSmall.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(Icons.shopping_bag_outlined, size: 20),
            label: Text(inStock ? 'Add to cart' : 'Out of stock'),
          ),
        ),
        const SizedBox(height: 12),
        _ContactRow(onChat: onChat, onCall: onCall),
        const SizedBox(height: 20),
        _SellerCard(product: product, onOpenShop: onOpenShop),
        const SizedBox(height: 16),
        const _DeliveryCard(),
      ],
    );
  }
}

class _MobileBuyBar extends StatelessWidget {
  final Product product;
  final VoidCallback onAddToCart;
  final VoidCallback onChat;

  const _MobileBuyBar({
    required this.product,
    required this.onAddToCart,
    required this.onChat,
  });

  @override
  Widget build(BuildContext context) {
    final inStock = product.countInStock > 0;
    final hasDiscount = product.price > product.finalPrice;

    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        border: Border(top: BorderSide(color: AppDesignSystem.border)),
        boxShadow: AppDesignSystem.shadowMD,
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  PriceDisplay(
                    product.finalPrice,
                    sourceCurrency: product.currency,
                    style: AppDesignSystem.titleLarge.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppDesignSystem.heading,
                      letterSpacing: -0.6,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (hasDiscount)
                    PriceDisplay(
                      product.price,
                      sourceCurrency: product.currency,
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                ],
              ),
            ),
            Material(
              color: AppDesignSystem.primary.withValues(alpha: 0.08),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onChat,
                child: Tooltip(
                  message: 'Chat with the seller',
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(
                      Icons.chat_bubble_outline,
                      size: 20,
                      color: AppDesignSystem.primary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: inStock ? onAddToCart : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.heading,
                  disabledBackgroundColor: AppDesignSystem.surfaceVariant,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: AppDesignSystem.onSurfaceVariant,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: AppDesignSystem.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                label: Text(inStock ? 'Add to cart' : 'Sold out'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChannelSheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<_ChannelOption> options;

  const _ChannelSheet({
    required this.title,
    required this.subtitle,
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppDesignSystem.titleLarge.copyWith(
                fontWeight: FontWeight.w800,
                color: AppDesignSystem.heading,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            for (final option in options)
              ListTile(
                contentPadding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: CircleAvatar(
                  backgroundColor: option.background,
                  child: Icon(option.icon, color: Colors.white, size: 20),
                ),
                title: Text(
                  option.title,
                  style: AppDesignSystem.titleSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppDesignSystem.heading,
                  ),
                ),
                subtitle: Text(
                  option.subtitle,
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
                onTap: option.onTap,
              ),
          ],
        ),
      ),
    );
  }
}

class _ChannelOption {
  final IconData icon;
  final Color background;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ChannelOption({
    required this.icon,
    required this.background,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}

enum _CallChannel { phone, whatsapp }

enum _ChatChannel { inApp, whatsapp }
