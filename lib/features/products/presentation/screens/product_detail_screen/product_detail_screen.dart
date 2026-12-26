import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'package:zemen/features/moderation/data/models/report_model.dart';
import 'package:zemen/features/moderation/presentation/widgets/report_content_dialog.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/providers/recently_viewed_provider.dart';
import 'package:zemen/features/products/presentation/widgets/full_screen_image_viewer.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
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

/// Product detail — rebuilt for phone, tablet and desktop on the Clean
/// Marketplace system. One job: judge and buy this product with confidence.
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

  late Future<Product> _productFuture;
  late Future<List<Product>> _relatedProductsFuture = Future.value([]);

  @override
  void initState() {
    super.initState();
    _productFuture = _fetchProductDetails();
    _initRelatedProducts();
    final recentlyViewed = ref.read(recentlyViewedProvider.notifier);
    _productFuture.then((product) {
      if (!mounted) return;
      recentlyViewed.addProduct(product);
    }).ignore();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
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

  // ---------------------------------------------------------------- actions

  Future<void> _openRegistrationFeeGate() async {
    await showRegistrationFeeModalSheet(context);
  }

  String _buildProductAppShareUrl(Product product) {
    return 'zemen://product/${product.id}';
  }

  String _buildProductWebShareUrl(Product product) {
    return 'https://app.mudayshop.com/product/${product.id}';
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
    // Safety reporting must remain available to every signed-in account,
    // including users with limited marketplace access.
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

  // ------------------------------------------------------------------ build

  bool _isAllowedInLimitedAccess() {
    if (widget.allowInLimitedAccess) return true;
    final authState = ref.read(authServiceProvider);
    return authState.isAuthenticated;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // The site composition is width-driven, so a wide window (browser or a
    // native tablet) gets the same two-column product page.
    final isDesktopWeb =
        WebLayout.isDesktopWeb(context) || width >= WebLayout.desktopBreakpoint;
    final isWide = isDesktopWeb;

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: FutureBuilder<Product>(
        future: _productFuture,
        builder: (context, snapshot) {
          Widget child;
          if (snapshot.connectionState == ConnectionState.waiting) {
            child = SkeletonLoading.productDetail(context);
          } else if (snapshot.hasError || !snapshot.hasData) {
            child = _buildErrorDisplay(snapshot.error ?? 'Product not found');
          } else if (!_isAllowedInLimitedAccess()) {
            child = _buildLimitedAccessBlocked(snapshot.data!);
          } else if (isWide) {
            child = _DesktopDetail(
              product: snapshot.data!,
              relatedFuture: _relatedProductsFuture,
              onBack: _goBack,
              onShare: _shareProduct,
              onToggleWishlist: _toggleWishlist,
              onReport: _reportProduct,
              onAddToCart: _addToCart,
              onOpenShop: _openShop,
              onChat: _showChatChannelChooser,
              onCall: _showCallChannelChooser,
            );
          } else {
            child = _MobileDetail(
              product: snapshot.data!,
              relatedFuture: _relatedProductsFuture,
              onBack: _goBack,
              onShare: _shareProduct,
              onToggleWishlist: _toggleWishlist,
              onReport: _reportProduct,
              onAddToCart: _addToCart,
              onOpenShop: _openShop,
              onChat: _showChatChannelChooser,
              onCall: _showCallChannelChooser,
            );
          }

          if (!isDesktopWeb) return isWide ? SafeArea(child: child) : child;
          return Column(
            children: [
              const ModernWebHeader(selectedIndex: 0),
              Divider(height: 1, color: AppDesignSystem.border),
              Expanded(child: child),
            ],
          );
        },
      ),
    );
  }

  Widget _buildErrorDisplay(Object error) {
    return CustomErrorWidget(
      message: 'We could not load this product. Check your connection and '
          'try again.',
      icon: Icons.cloud_off_outlined,
      onRetry: () {
        setState(() {
          _productFuture = _fetchProductDetails();
        });
        _initRelatedProducts();
      },
    );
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
                  'Complete your seller registration to browse every product '
                  'on MUDAY.',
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

  // ------------------------------------------------------- chat & call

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
              onTap: () =>
                  Navigator.pop(sheetContext, _CallChannel.whatsapp),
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
              onTap: () =>
                  Navigator.pop(sheetContext, _ChatChannel.whatsapp),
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
          originalPrice:
              product.discountPercentage > 0 ? product.price : null,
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

enum _CallChannel { phone, whatsapp }

enum _ChatChannel { inApp, whatsapp }

List<String> galleryImages(Product product) {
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

/// "key: value" rows from the raw specification strings.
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
  return rows;
}

// ======================================================================
//  Mobile composition
// ======================================================================

class _MobileDetail extends ConsumerWidget {
  final Product product;
  final Future<List<Product>> relatedFuture;
  final VoidCallback onBack;
  final void Function(Product) onShare;
  final void Function(Product, {required bool isLimitedAccess})
      onToggleWishlist;
  final void Function(Product, {required bool isLimitedAccess}) onReport;
  final void Function(Product, {required bool isLimitedAccess}) onAddToCart;
  final void Function(Product, {required bool isLimitedAccess}) onOpenShop;
  final void Function(Product, {required bool isLimitedAccess}) onChat;
  final void Function(Product, {required bool isLimitedAccess}) onCall;

  const _MobileDetail({
    required this.product,
    required this.relatedFuture,
    required this.onBack,
    required this.onShare,
    required this.onToggleWishlist,
    required this.onReport,
    required this.onAddToCart,
    required this.onOpenShop,
    required this.onChat,
    required this.onCall,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inWishlist = ref.watch(
      wishlistProvider.select((s) => s.isInWishlist(product.id)),
    );
    final images = galleryImages(product);
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppDesignSystem.background,
        extendBody: true,
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: statusBarHeight + 76,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.48),
                                  Colors.black.withValues(alpha: 0.16),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      _Gallery(images: images, product: product),
                      Positioned(
                        top: statusBarHeight + 12,
                        left: 12,
                        child: _GlassChip(
                          icon: Icons.arrow_back,
                          tooltip: 'Back',
                          onTap: onBack,
                          iconColor: AppDesignSystem.heading,
                        ),
                      ),
                      Positioned(
                        top: statusBarHeight + 12,
                        right: 12,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _GlassChip(
                              icon: Icons.ios_share,
                              tooltip: 'Share',
                              onTap: () => onShare(product),
                              iconColor: AppDesignSystem.heading,
                            ),
                            const SizedBox(width: 8),
                            _GlassChip(
                              icon: Icons.more_vert,
                              tooltip: 'Report',
                              onTap: () =>
                                  onReport(product, isLimitedAccess: false),
                              iconColor: AppDesignSystem.heading,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Transform.translate(
                    offset: const Offset(0, -24),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppDesignSystem.surface,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SellerCard(
                            product: product,
                            onOpenShop: () =>
                                onOpenShop(product, isLimitedAccess: false),
                          ),
                          _HeadlineBlock(product: product),
                          _TrustStrip(product: product),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 46,
                                    child: OutlinedButton.icon(
                                      onPressed: () => onToggleWishlist(
                                        product,
                                        isLimitedAccess: false,
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        side: BorderSide(
                                          color: AppDesignSystem.border,
                                        ),
                                        foregroundColor: inWishlist
                                            ? AppDesignSystem.error
                                            : AppDesignSystem.heading,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            AppDesignSystem.radiusMD,
                                          ),
                                        ),
                                      ),
                                      icon: Icon(
                                        inWishlist
                                            ? Icons.favorite
                                            : Icons.favorite_border,
                                        size: 18,
                                      ),
                                      label: Text(
                                        inWishlist ? 'Wishlisted' : 'Wishlist',
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: SizedBox(
                                    height: 46,
                                    child: ElevatedButton.icon(
                                      onPressed: product.countInStock > 0
                                          ? () => onAddToCart(
                                              product,
                                              isLimitedAccess: false,
                                            )
                                          : null,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppDesignSystem.primary,
                                        foregroundColor:
                                            AppDesignSystem.onPrimary,
                                        disabledBackgroundColor:
                                            AppDesignSystem.primary.withValues(
                                          alpha: 0.35,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            AppDesignSystem.radiusMD,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.add_shopping_cart_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Add to cart'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _AboutBlock(product: product),
                          const _SizeGuideLink(),
                          _SpecsBlock(product: product),
                          _CareBlock(product: product),
                          const _DeliveryBlock(),
                          ReviewSection(product: product),
                          _RecommendationList(
                            productsFuture: relatedFuture,
                            onOpenProduct: (p) =>
                                context.push('/product/${p.id}'),
                            horizontalPadding: 20,
                          ),
                          const SizedBox(height: 132),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: _BuyBar(
          onCall: () => onCall(product, isLimitedAccess: false),
          onChat: () => onChat(product, isLimitedAccess: false),
        ),
      ),
    );
  }
}

// ======================================================================
//  Gallery
// ======================================================================

class _Gallery extends StatefulWidget {
  final List<String> images;
  final Product product;

  const _Gallery({required this.images, required this.product});

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _index = 0;
  PageController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final discount = widget.product.discountPercentage.round();

    _controller ??= PageController();

    return AspectRatio(
      // Restore the legacy edge-to-edge square hero image. It occupies the
      // full available width instead of shrinking to the source image ratio.
      aspectRatio: 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: AppDesignSystem.surfaceVariant,
            child: images.isEmpty
                ? Icon(
                    Icons.image_outlined,
                    size: 56,
                    color: AppDesignSystem.onSurfaceVariant,
                  )
                : PageView.builder(
                    controller: _controller,
                    itemCount: images.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (context, i) {
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => FullScreenImageViewer.open(
                          context,
                          images: images,
                          initialIndex: i,
                          title: widget.product.name,
                        ),
                        child: CachedNetworkImage(
                          imageUrl: images[i],
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => Container(
                            color: AppDesignSystem.surfaceVariant,
                          ),
                          errorWidget: (_, _, _) => Container(
                            color: AppDesignSystem.surfaceVariant,
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              color: AppDesignSystem.onSurfaceVariant,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        if (discount > 0)
          Positioned(
            top: 72,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppDesignSystem.error,
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
              ),
              child: Text(
                '-$discount%',
                style: AppDesignSystem.labelLarge.copyWith(
                  color: AppDesignSystem.onError,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        if (images.length > 1)
          Positioned(
            bottom: 34,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(images.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active
                        ? AppDesignSystem.primary
                        : AppDesignSystem.primary.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ),
        if (images.isNotEmpty)
          Positioned(
            bottom: 30,
            right: 16,
            child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppDesignSystem.heading.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
            ),
            child: Text(
              '${_index + 1}/${images.length}',
              style: AppDesignSystem.labelMedium.copyWith(
                color: Colors.white,
              ),
            ),
          ),
        ),
        ],
      ),
    );
  }
}

// ======================================================================
//  Content blocks
// ======================================================================

class _HeadlineBlock extends StatelessWidget {
  final Product product;

  const _HeadlineBlock({required this.product});

  @override
  Widget build(BuildContext context) {
    final hasDiscount = product.discountPercentage > 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 16, AppDesignSystem.getResponsivePadding(context).left, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  product.category.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppDesignSystem.labelMedium.copyWith(
                    color: AppDesignSystem.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              if (product.isNewArrival) ...[
                const SizedBox(width: 8),
                _Pill(label: 'New', color: AppDesignSystem.primary),
              ],
              if (product.isBestseller) ...[
                const SizedBox(width: 6),
                _Pill(label: 'Bestseller', color: AppDesignSystem.warning),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            product.name,
            style: AppDesignSystem.headlineLarge.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppDesignSystem.heading,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          if (product.numReviews > 0 && product.rating > 0)
            Row(
              children: [
              Icon(Icons.star_rounded, size: 18, color: const Color(0xFFF5A623)),
              const SizedBox(width: 4),
              Text(
                product.rating.toStringAsFixed(1),
                style: AppDesignSystem.titleSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppDesignSystem.heading,
                ),
              ),
              Text(
                ' (${product.numReviews} reviews)',
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: PriceDisplay(
                  product.finalPrice,
                  sourceCurrency: product.currency,
                  style: AppDesignSystem.headlineLarge.copyWith(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    color: AppDesignSystem.heading,
                  ),
                ),
              ),
              if (hasDiscount) ...[
                const SizedBox(width: 10),
                Flexible(
                  child: PriceDisplay(
                    product.price,
                    sourceCurrency: product.currency,
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (product.pricingStrategy == 'negotiable' ||
              product.pricingStrategy == 'dynamic') ...[
            const SizedBox(height: 8),
            Text(
              product.pricingStrategy == 'negotiable'
                  ? 'Price is negotiable — chat with the seller.'
                  : 'Live price — moves with the market.',
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;

  const _Pill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
      ),
      child: Text(
        label,
        style: AppDesignSystem.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  final Product product;

  const _TrustStrip({required this.product});

  @override
  Widget build(BuildContext context) {
    final inStock = product.countInStock > 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 16, AppDesignSystem.getResponsivePadding(context).left, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppDesignSystem.surface,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          border: Border.all(color: AppDesignSystem.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: _TrustItem(
                icon: Icons.verified_user_outlined,
                label: product.isVerifiedSeller ? 'Verified' : 'Seller',
              ),
            ),
            Container(width: 1, height: 24, color: AppDesignSystem.border),
            Expanded(
              child: _TrustItem(
                icon: Icons.inventory_2_outlined,
                label: inStock
                    ? '${product.countInStock} in stock'
                    : 'Out of stock',
                highlight: inStock ? null : AppDesignSystem.error,
              ),
            ),
            Container(width: 1, height: 24, color: AppDesignSystem.border),
            Expanded(
              child: _TrustItem(
                icon: Icons.chat_bubble_outline,
                label: 'Contact seller',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? highlight;

  const _TrustItem({
    required this.icon,
    required this.label,
    this.highlight,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 16, color: highlight ?? AppDesignSystem.primary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppDesignSystem.labelMedium.copyWith(
              color: highlight ?? AppDesignSystem.heading,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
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
    final name = product.sellerName?.trim().isNotEmpty == true ? product.sellerName!.trim() : 'Seller';
    final avatar = product.sellerAvatarUrl?.trim();
    return Padding(
      padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 16, AppDesignSystem.getResponsivePadding(context).left, 0),
      child: Material(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13), onTap: onOpenShop,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              CircleAvatar(radius: 19,
                backgroundColor: AppDesignSystem.primary.withValues(alpha: .10),
                backgroundImage: avatar != null && avatar.isNotEmpty ? CachedNetworkImageProvider(avatar) : null,
                child: avatar == null || avatar.isEmpty ? Text(name[0].toUpperCase(),
                  style: AppDesignSystem.labelLarge.copyWith(color: AppDesignSystem.primary, fontWeight: FontWeight.w700)) : null),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.w700, color: AppDesignSystem.heading))),
                  if (product.isVerifiedSeller) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.verified_rounded, size: 14, color: AppDesignSystem.primary),
                  ],
                ]),
                const SizedBox(height: 1),
                Text('Seller · View profile and shop',
                  style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.onSurfaceVariant)),
              ])),
              Icon(Icons.arrow_forward_ios_rounded, size: 13, color: AppDesignSystem.onSurfaceVariant),
            ]),
          ),
        ),
      ),
    );
  }
}

class _AboutBlock extends StatefulWidget {
  final Product product;

  const _AboutBlock({required this.product});

  @override
  State<_AboutBlock> createState() => _AboutBlockState();
}

class _AboutBlockState extends State<_AboutBlock> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final description = widget.product.description.trim();
    if (description.isEmpty && widget.product.features.isEmpty) {
      return const SizedBox.shrink();
    }

    final long = description.length > 220;
    final shown = (_expanded || !long)
        ? description
        : '${description.substring(0, 220)}…';

    return _Section(
      eyebrow: 'Overview',
      title: 'About this product',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (description.isNotEmpty) ...[
            Text(
              shown,
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurface,
                height: 1.6,
              ),
            ),
            if (long)
              TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 36),
                ),
                child: Text(
                  _expanded ? 'Show less' : 'Read more',
                  style: AppDesignSystem.labelLarge.copyWith(
                    color: AppDesignSystem.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
          if (widget.product.features.isNotEmpty)
            _HighlightList(items: widget.product.features),
        ],
      ),
    );
  }
}

class _SpecsBlock extends StatelessWidget {
  final Product product;

  const _SpecsBlock({required this.product});

  @override
  Widget build(BuildContext context) {
    final rows = _specRows(product);
    if (rows.isEmpty) return const SizedBox.shrink();

    return _Section(
      eyebrow: 'Specifications',
      title: 'Product details',
      child: Container(
        decoration: BoxDecoration(
          color: AppDesignSystem.surface,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          border: Border.all(color: AppDesignSystem.border),
        ),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, color: AppDesignSystem.border),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        rows[i].key,
                        style: AppDesignSystem.bodySmall.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        rows[i].value,
                        style: AppDesignSystem.bodyMedium.copyWith(
                          color: AppDesignSystem.heading,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CareBlock extends StatelessWidget {
  final Product product;

  const _CareBlock({required this.product});

  @override
  Widget build(BuildContext context) {
    if (product.careInstructions.isEmpty) return const SizedBox.shrink();

    return _Section(
      eyebrow: 'Care',
      title: 'Looking after it',
      child: _HighlightList(items: product.careInstructions),
    );
  }
}

class _DeliveryBlock extends StatelessWidget {
  const _DeliveryBlock();

  @override
  Widget build(BuildContext context) {
    return const _Section(
      eyebrow: 'Delivery',
      title: 'Getting it to you',
      child: _DeliveryCard(),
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
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: AppDesignSystem.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.local_shipping_outlined,
              size: 20, color: AppDesignSystem.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Confirm delivery with the seller',
                  style: AppDesignSystem.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppDesignSystem.heading,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Delivery availability, timing and charges may vary by location. Contact the seller before placing your order.',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                    height: 1.5,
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

// ======================================================================
//  Sticky buy bar (phone)
// ======================================================================

class _BuyBar extends StatelessWidget {
  final VoidCallback onCall;
  final VoidCallback onChat;

  const _BuyBar({
    required this.onCall,
    required this.onChat,
  });

  @override
  Widget build(BuildContext context) {
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
    );

    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        border: Border(top: BorderSide(color: AppDesignSystem.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: onCall,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppDesignSystem.border),
                      foregroundColor: AppDesignSystem.heading,
                      shape: buttonShape,
                    ),
                    icon: const Icon(Icons.call_outlined, size: 18),
                    label: const Text('Call seller'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: onChat,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppDesignSystem.primary,
                      foregroundColor: AppDesignSystem.onPrimary,
                      shape: buttonShape,
                    ),
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: const Text('Chat seller'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================================
//  Desktop composition (web, >= 1024)
// ======================================================================

class _DesktopDetail extends ConsumerWidget {
  final Product product;
  final Future<List<Product>> relatedFuture;
  final VoidCallback onBack;
  final void Function(Product) onShare;
  final void Function(Product, {required bool isLimitedAccess})
      onToggleWishlist;
  final void Function(Product, {required bool isLimitedAccess}) onReport;
  final void Function(Product, {required bool isLimitedAccess}) onAddToCart;
  final void Function(Product, {required bool isLimitedAccess}) onOpenShop;
  final void Function(Product, {required bool isLimitedAccess}) onChat;
  final void Function(Product, {required bool isLimitedAccess}) onCall;

  const _DesktopDetail({
    required this.product,
    required this.relatedFuture,
    required this.onBack,
    required this.onShare,
    required this.onToggleWishlist,
    required this.onReport,
    required this.onAddToCart,
    required this.onOpenShop,
    required this.onChat,
    required this.onCall,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inWishlist = ref.watch(
      wishlistProvider.select((s) => s.isInWishlist(product.id)),
    );
    final images = galleryImages(product);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: SingleChildScrollView(
              controller: ScrollController(),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DesktopBreadcrumb(
                        product: product,
                        onBack: onBack,
                        onShare: () => onShare(product),
                        onSave: () =>
                            onToggleWishlist(product, isLimitedAccess: false),
                        inWishlist: inWishlist,
                        onReport: () =>
                            onReport(product, isLimitedAccess: false),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 8, AppDesignSystem.getResponsivePadding(context).left, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 55,
                              child: _DesktopGallery(
                                images: images,
                                product: product,
                              ),
                            ),
                            const SizedBox(width: 48),
                            Expanded(
                              flex: 45,
                              child: _DesktopBuyPanel(
                                product: product,
                                inWishlist: inWishlist,
                                onAddToCart: () => onAddToCart(
                                    product,
                                    isLimitedAccess: false),
                                onChat: () =>
                                    onChat(product, isLimitedAccess: false),
                                onCall: () =>
                                    onCall(product, isLimitedAccess: false),
                                onOpenShop: () =>
                                    onOpenShop(product, isLimitedAccess: false),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 24, AppDesignSystem.getResponsivePadding(context).left, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (product.specifications.isNotEmpty ||
                                product.features.isNotEmpty ||
                                product.description.isNotEmpty)
                              _DesktopDetailsBand(product: product),
                            ReviewSection(product: product),
                            _RecommendationList(
                              productsFuture: relatedFuture,
                              onOpenProduct: (p) =>
                                  context.push('/product/${p.id}'),
                              horizontalPadding: 0,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 48),
                      if (kIsWeb) const WebFooter(),
                    ],
                  ),
                ),
              ),
            ),
          );
  }
}

class _DesktopBreadcrumb extends StatelessWidget {
  final Product product;
  final VoidCallback onBack;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onReport;
  final bool inWishlist;

  const _DesktopBreadcrumb({
    required this.product,
    required this.onBack,
    required this.onShare,
    required this.onSave,
    required this.onReport,
    required this.inWishlist,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 12, AppDesignSystem.getResponsivePadding(context).left, 8),
      child: Row(
        children: [
          InkWell(
            onTap: () => context.go('/'),
            borderRadius: BorderRadius.circular(4),
            child: Text(
              'Home',
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ),
          Text('  /  ',
              style: TextStyle(color: AppDesignSystem.onSurfaceVariant)),
          Flexible(
            child: Text(
              product.category,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ),
          Text('  /  ',
              style: TextStyle(color: AppDesignSystem.onSurfaceVariant)),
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
          const Spacer(),
          _GhostAction(
            icon: Icons.ios_share,
            label: 'Share',
            onTap: onShare,
          ),
          _GhostAction(
            icon: inWishlist ? Icons.favorite : Icons.favorite_border,
            label: inWishlist ? 'Saved' : 'Save',
            onTap: onSave,
          ),
          _GhostAction(
            icon: Icons.flag_outlined,
            label: 'Report',
            onTap: onReport,
          ),
        ],
      ),
    );
  }
}

class _GhostAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _GhostAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: AppDesignSystem.onSurfaceVariant,
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        icon: Icon(icon, size: 16),
        label: Text(label, style: AppDesignSystem.labelMedium),
      ),
    );
  }
}

class _DesktopGallery extends StatefulWidget {
  final List<String> images;
  final Product product;

  const _DesktopGallery({required this.images, required this.product});

  @override
  State<_DesktopGallery> createState() => _DesktopGalleryState();
}

class _DesktopGalleryState extends State<_DesktopGallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final discount = widget.product.discountPercentage.round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: images.isEmpty
                  ? Container(
                      color: AppDesignSystem.surfaceVariant,
                      child: Icon(Icons.image_outlined,
                          size: 56, color: AppDesignSystem.onSurfaceVariant),
                    )
                  : GestureDetector(
                      onTap: () => FullScreenImageViewer.open(
                        context,
                        images: images,
                        initialIndex: _index,
                        title: widget.product.name,
                      ),
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AppDesignSystem.radiusXL),
                        child: CachedNetworkImage(
                          imageUrl: images[_index.clamp(0, images.length - 1)],
                          fit: BoxFit.cover,
                          placeholder: (_, _) => Container(
                            color: AppDesignSystem.surfaceVariant,
                          ),
                          errorWidget: (_, _, _) => Container(
                            color: AppDesignSystem.surfaceVariant,
                            child: Icon(Icons.image_not_supported_outlined,
                                color: AppDesignSystem.onSurfaceVariant),
                          ),
                        ),
                      ),
                    ),
            ),
            if (discount > 0)
              Positioned(
                top: 16,
                left: 16,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.error,
                    borderRadius:
                        BorderRadius.circular(AppDesignSystem.radiusSM),
                  ),
                  child: Text(
                    '-$discount%',
                    style: AppDesignSystem.labelLarge.copyWith(
                      color: AppDesignSystem.onError,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 72,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: images.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: 10),
                    itemBuilder: (context, i) {
                      final active = i == _index;
                      return GestureDetector(
                        onTap: () => setState(() => _index = i),
                        child: Container(
                          width: 72,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                                AppDesignSystem.radiusSM),
                            border: Border.all(
                              color: active
                                  ? AppDesignSystem.primary
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                                AppDesignSystem.radiusSM - 2),
                            child: CachedNetworkImage(
                              imageUrl: images[i],
                              fit: BoxFit.cover,
                              placeholder: (_, _) => Container(
                                color: AppDesignSystem.surfaceVariant,
                              ),
                              errorWidget: (_, _, _) => Container(
                                color: AppDesignSystem.surfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _DesktopBuyPanel extends StatelessWidget {
  final Product product;
  final bool inWishlist;
  final VoidCallback onAddToCart;
  final VoidCallback onChat;
  final VoidCallback onCall;
  final VoidCallback onOpenShop;

  const _DesktopBuyPanel({
    required this.product,
    required this.inWishlist,
    required this.onAddToCart,
    required this.onChat,
    required this.onCall,
    required this.onOpenShop,
  });

  @override
  Widget build(BuildContext context) {
    final inStock = product.countInStock > 0;
    final hasDiscount = product.discountPercentage > 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        border: Border.all(color: AppDesignSystem.border),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.heading.withValues(alpha: 0.035),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        _SellerCard(product: product, onOpenShop: onOpenShop),
        const SizedBox(height: 8),
        Text(
          product.category.toUpperCase(),
          style: AppDesignSystem.labelMedium.copyWith(
            color: AppDesignSystem.primary,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          product.name,
          style: AppDesignSystem.headlineLarge.copyWith(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            color: AppDesignSystem.heading,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        if (product.numReviews > 0 && product.rating > 0)
          Row(
            children: [
            Icon(Icons.star_rounded, size: 18, color: const Color(0xFFF5A623)),
            const SizedBox(width: 4),
            Text(
              '${product.rating.toStringAsFixed(1)} (${product.numReviews} reviews)',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            PriceDisplay(
              product.finalPrice,
              sourceCurrency: product.currency,
              style: AppDesignSystem.headlineLarge.copyWith(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: AppDesignSystem.heading,
              ),
            ),
            if (hasDiscount) ...[
              const SizedBox(width: 12),
              PriceDisplay(
                product.price,
                sourceCurrency: product.currency,
                style: AppDesignSystem.bodyLarge.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface,
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            border: Border.all(color: AppDesignSystem.border),
          ),
          child: Column(
            children: [
              _BuyPanelRow(
                icon: Icons.inventory_2_outlined,
                text: inStock
                    ? '${product.countInStock} in stock'
                    : 'Out of stock',
                color: inStock ? AppDesignSystem.primary : AppDesignSystem.error,
              ),
              if (product.isVerifiedSeller) ...[
                const SizedBox(height: 10),
                _BuyPanelRow(
                  icon: Icons.verified_outlined,
                  text: 'Verified seller',
                  color: AppDesignSystem.primary,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _SizeGuideLink(),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: inStock ? onAddToCart : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppDesignSystem.primary,
                    foregroundColor: AppDesignSystem.onPrimary,
                    disabledBackgroundColor:
                        AppDesignSystem.primary.withValues(alpha: 0.35),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDesignSystem.radiusMD),
                    ),
                  ),
                  child: Text(
                    'Add to cart',
                    style: AppDesignSystem.labelLarge.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: onChat,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppDesignSystem.border),
                  foregroundColor: AppDesignSystem.heading,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppDesignSystem.radiusMD),
                  ),
                ),
                child: const Icon(Icons.chat_bubble_outline, size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
      ),
    );
  }
}

class _BuyPanelRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _BuyPanelRow({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.heading,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _DesktopDetailsBand extends StatelessWidget {
  final Product product;

  const _DesktopDetailsBand({required this.product});

  @override
  Widget build(BuildContext context) {
    final rows = _specRows(product);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        border: Border.all(color: AppDesignSystem.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionHeading(
                  eyebrow: 'Overview',
                  title: 'About this product',
                ),
                const SizedBox(height: 12),
                Text(
                  product.description,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onSurface,
                    height: 1.6,
                  ),
                ),
                if (product.features.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _HighlightList(items: product.features),
                ],
              ],
            ),
          ),
          const SizedBox(width: 40),
          if (rows.isNotEmpty)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeading(
                    eyebrow: 'Specifications',
                    title: 'Product details',
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0)
                      Divider(height: 1, color: AppDesignSystem.border),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 130,
                            child: Text(
                              rows[i].key,
                              style: AppDesignSystem.bodySmall.copyWith(
                                color: AppDesignSystem.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              rows[i].value,
                              style: AppDesignSystem.bodyMedium.copyWith(
                                color: AppDesignSystem.heading,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SizeGuideLink extends StatelessWidget {
  const _SizeGuideLink();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppDesignSystem.primary.withValues(alpha: 0.075),
      borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
      child: InkWell(
        onTap: () => context.push('/size-guide'),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            border: Border.all(
              color: AppDesignSystem.primary.withValues(alpha: 0.28),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.straighten_outlined,
                size: 20,
                color: AppDesignSystem.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Not sure about your size?',
                      style: AppDesignSystem.labelLarge.copyWith(
                        color: AppDesignSystem.heading,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'View measurement charts and save your measurements',
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: AppDesignSystem.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================================
//  Shared pieces
// ======================================================================

class _GlassChip extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? iconColor;

  const _GlassChip({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppDesignSystem.surface.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        elevation: 1,
        shadowColor: Colors.black26,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: iconColor ?? AppDesignSystem.heading),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String eyebrow;
  final String title;
  final Widget child;

  const _Section({
    required this.eyebrow,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeading(eyebrow: eyebrow, title: title),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String eyebrow;
  final String title;

  const _SectionHeading({required this.eyebrow, required this.title});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: AppDesignSystem.labelMedium.copyWith(
            color: AppDesignSystem.primary,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: AppDesignSystem.headlineSmall.copyWith(
            fontWeight: FontWeight.w700,
            color: AppDesignSystem.heading,
          ),
        ),
      ],
    );
  }
}

class _HighlightList extends StatelessWidget {
  final List<String> items;

  const _HighlightList({required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          if (item.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(Icons.check_circle, size: 16, color: AppDesignSystem.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.trim(),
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
            return const SizedBox(
              height: 260,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          final items = snapshot.data ?? const <Product>[];
          if (items.isEmpty) return const SizedBox.shrink();

          final width = MediaQuery.sizeOf(context).width;
          final columns = width >= 1000
              ? 4
              : width >= 720
                  ? 3
                  : 2;
          final cardWidth =
              (width - horizontalPadding * 2 - (columns - 1) * 14) / columns;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionHeading(
                eyebrow: 'Keep looking',
                title: 'You may also like',
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 320,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: items.take(10).length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, i) {
                    final item = items[i];
                    return SizedBox(
                      width: cardWidth,
                      child: ProductCard.fromProduct(
                        product: item,
                        onPress: () => onOpenProduct(item),
                        showSellerInfo: true,
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChannelSheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> options;

  const _ChannelSheet({
    required this.title,
    required this.subtitle,
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppDesignSystem.headlineSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppDesignSystem.heading,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          ...options,
        ],
      ),
    );
  }
}

class _ChannelOption extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppDesignSystem.background,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              border: Border.all(color: AppDesignSystem.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius:
                        BorderRadius.circular(AppDesignSystem.radiusSM),
                  ),
                  child: Icon(icon, size: 20, color: Colors.white),
                ),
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
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppDesignSystem.bodySmall.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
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
    );
  }
}

// ======================================================================
//  Reviews entry (kept as the public widget tests import)
// ======================================================================

class ReviewSection extends StatelessWidget {
  final Product product;
  const ReviewSection({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    if (product.id.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
        child: ReviewsSection(productId: product.id, compact: true)),
      const SizedBox(height: 12),
      Align(child: OutlinedButton.icon(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => _ProductReviewsPage(productId: product.id, productName: product.name))),
        icon: const Icon(Icons.arrow_forward_rounded, size: 16),
        label: const Text('View All Reviews'),
        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          side: BorderSide(color: AppDesignSystem.border),
          foregroundColor: AppDesignSystem.heading,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          textStyle: AppDesignSystem.labelMedium.copyWith(fontWeight: FontWeight.w600)),
      )),
      const SizedBox(height: 12),
    ]);
  }
}

class _ProductReviewsPage extends StatelessWidget {
  final String productId;
  final String productName;
  const _ProductReviewsPage({required this.productId, required this.productName});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppDesignSystem.background,
    appBar: AppBar(toolbarHeight: 58, elevation: 0, scrolledUnderElevation: 0,
      backgroundColor: AppDesignSystem.background, surfaceTintColor: Colors.transparent,
      foregroundColor: AppDesignSystem.heading, titleSpacing: 4,
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Reviews', style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w700)),
        Text(productName, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.onSurfaceVariant)),
      ])),
    body: SafeArea(top: false, child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 860),
      child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: ReviewsSection(productId: productId)),
    ))),
  );
}
