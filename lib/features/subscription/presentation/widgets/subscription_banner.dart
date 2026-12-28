import 'dart:async';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/subscription/utils/featured_product_curator.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/widgets/error_boundary_image.dart';

/// A fashion-forward featured product carousel for the Home screen.
/// It prefers muted looping video when available and gracefully falls back to
/// still photography when the product has no motion media.
class SubscriptionBanner extends ConsumerStatefulWidget {
  final String? title;
  final String? message;
  final double heightScale;

  const SubscriptionBanner({
    super.key,
    this.title,
    this.message,
    this.heightScale = 1.0,
  });

  @override
  ConsumerState<SubscriptionBanner> createState() => _SubscriptionBannerState();
}

class _SubscriptionBannerState extends ConsumerState<SubscriptionBanner> {
  final ProductService _productService = ProductService();
  final PageController _pageController = PageController(viewportFraction: 1.0);
  List<Product> _featuredProducts = [];
  int _activeIndex = 0;
  Timer? _autoAdvanceTimer;

  @override
  void initState() {
    super.initState();
    _loadFeaturedProduct();
  }

  @override
  void dispose() {
    _autoAdvanceTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadFeaturedProduct() async {
    // First paint comes from the account-scoped local SQLite catalogue.
    try {
      final cached = await _productService.getCachedProducts(
        filter: ProductFilter(status: 'approved'),
        page: 1,
        limit: 40,
      );
      if (!mounted) return;
      if (cached.isNotEmpty) _applyFeaturedProducts(cached);
    } catch (_) {
      // A cold cache falls through to the background refresh below.
    }

    // Refresh quietly. Never replace a visible local carousel with a loader.
    try {
      final result = await _productService.fetchProducts(
        filter: ProductFilter(status: 'approved'),
        limit: 40,
      );
      final products = (result['products'] as List?)?.whereType<Product>().toList() ?? <Product>[];
      if (mounted && products.isNotEmpty) _applyFeaturedProducts(products);
    } catch (_) {
      // Offline is a valid state: keep cached content or the static hero.
    }
  }

  void _applyFeaturedProducts(List<Product> products) {
    final curated = FeaturedProductCurator.select(products, limit: 5);
    if (!mounted || curated.isEmpty) return;
    setState(() {
      _featuredProducts = curated;
      _activeIndex = 0;
    });
    _startAutoAdvance();
  }
  void _startAutoAdvance() {
    _autoAdvanceTimer?.cancel();
    if (_featuredProducts.length < 2) return;
    _autoAdvanceTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextIndex = (_activeIndex + 1) % _featuredProducts.length;
      _pageController.animateToPage(nextIndex,
        duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppDesignSystem.isMobile(context);
    final isTablet = AppDesignSystem.isTablet(context);

    double height;
    if (isMobile) {
      height = 400;
    } else if (isTablet) {
      height = 440;
    } else {
      height = 470;
    }
    height *= widget.heightScale;

    // Keep the compact storefront hero native to the Muday app design.
    // The existing wide layout remains unchanged for desktop Flutter web.
    if (isMobile || isTablet) {
      return _buildMobileHero(
        context,
        height: height,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          margin: EdgeInsets.symmetric(
            horizontal: isMobile
                ? 3
                : isTablet
                    ? 8
                    : AppDesignSystem.spaceMD,
            vertical: AppDesignSystem.spaceMD,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
            border: Border.all(
              color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              SizedBox(
                height: height,
                child: _featuredProducts.isNotEmpty
                    ? _buildCarouselLayout()
                    : _buildEmptySelectionLayout(),
              ),
              _buildDecorativeBorder(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileHero(
    BuildContext context, {
    required double height,
  }) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.getHomeContentInset(context),
        vertical: AppDesignSystem.spaceMD,
      ),
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF211C18),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusXL),
        border: Border.all(
          color: AppDesignSystem.warmGold.withValues(alpha: 0.48),
          width: 1,
        ),
        boxShadow: AppDesignSystem.shadowMD,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusXL),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_featuredProducts.isNotEmpty)
              _buildMobileCarouselLayout()
            else
              _buildMobileEmptySelectionLayout(),
          ],
        ),
      ),
    );
  }


  Widget _buildMobileEmptySelectionLayout() {
    return Stack(fit: StackFit.expand, children: [
      Image.asset('assets/images/onboarding_1.jpg', fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildFallbackImage()),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0x44211C18), Color(0xEE211C18)]))),
      Positioned(left: AppDesignSystem.spaceLG, right: AppDesignSystem.spaceLG,
        bottom: AppDesignSystem.spaceLG, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
          children: [
            Text('MUDAY CURATED', style: AppDesignSystem.labelSmall.copyWith(
              color: AppDesignSystem.warmGold, letterSpacing: 2, fontWeight: FontWeight.w800)),
            const SizedBox(height: AppDesignSystem.spaceSM),
            Text('A considered edit of Ethiopian style.',
              style: AppDesignSystem.headlineMedium.copyWith(
                color: Colors.white, fontWeight: FontWeight.w800, height: 1.1)),
          ],
        )),
    ]);
  }

  Widget _buildMobileCarouselLayout() {
    return Stack(
      children: [
        PageView.builder(
          controller: _pageController,
          itemCount: _featuredProducts.length,
          padEnds: false,
          pageSnapping: true,
          onPageChanged: (index) => setState(() => _activeIndex = index),
          itemBuilder: (context, index) => _FeaturedMotionProductCard(
            product: _featuredProducts[index],
            isActive: index == _activeIndex,
            isMobile: true,
            onTap: () => context.push('/product/${_featuredProducts[index].id}'),
          ),
        ),
        Positioned(
          top: AppDesignSystem.spaceMD,
          right: AppDesignSystem.spaceMD,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xB3211C18),
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.7)),
            ),
            child: Text(
              '${_activeIndex + 1} / ${_featuredProducts.length}',
              style: AppDesignSystem.labelSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCarouselLayout() {
    return Stack(
      children: [
        PageView.builder(
          controller: _pageController,
          itemCount: _featuredProducts.length,
          padEnds: false,
          pageSnapping: true,
          onPageChanged: (index) => setState(() => _activeIndex = index),
          itemBuilder: (context, index) {
            final product = _featuredProducts[index];
            final isActive = index == _activeIndex;
            return Padding(
              padding: EdgeInsets.only(
                left: index == 0 ? 2 : AppDesignSystem.spaceSM,
                right: index == _featuredProducts.length - 1 ? 2 : AppDesignSystem.spaceSM,
              ),
              child: _FeaturedMotionProductCard(
                product: product,
                isActive: isActive,
                onTap: () => context.push('/product/${product.id}'),
              ),
            );
          },
        ),
        Positioned(
          bottom: AppDesignSystem.spaceMD,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_featuredProducts.length, (index) {
              final isActive = index == _activeIndex;
              return AnimatedContainer(
                duration: AppDesignSystem.animationMedium,
                width: isActive ? 22 : 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptySelectionLayout() {
    return Stack(fit: StackFit.expand, children: [
      Image.asset('assets/images/onboarding_1.jpg', fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildFallbackImage()),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.centerLeft, end: Alignment.centerRight,
        colors: [Color(0xEE211C18), Color(0x55211C18)]))),
      Padding(padding: EdgeInsets.all(AppDesignSystem.spaceXL),
        child: Align(alignment: Alignment.centerLeft, child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('MUDAY CURATED', style: AppDesignSystem.labelSmall.copyWith(
              color: AppDesignSystem.warmGold, letterSpacing: 2, fontWeight: FontWeight.w800)),
            const SizedBox(height: AppDesignSystem.spaceSM),
            Text('A considered edit of Ethiopian style.',
              style: AppDesignSystem.headlineMedium.copyWith(
                color: Colors.white, fontWeight: FontWeight.w800)),
          ],
        ))),
    ]);
  }

  Widget _buildFallbackImage() {
    return Container(
      color: AppDesignSystem.warmGoldLight,
      child: Icon(
        Icons.shopping_bag,
        size: 60,
        color: AppDesignSystem.warmBrown,
      ),
    );
  }

  Widget _buildDecorativeBorder() {
    return Column(
      children: [
        Container(
          height: 1,
          color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
        ),
        Container(
          height: 12,
          padding: const EdgeInsets.symmetric(vertical: 2),
          color: Colors.white.withValues(alpha: 0.2),
          child: Row(
            children: List.generate(
              30,
              (index) => Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: index % 3 == 0
                        ? AppDesignSystem.warmGold
                        : index % 3 == 1
                            ? AppDesignSystem.warmBrown.withValues(alpha: 0.6)
                            : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
        Container(
          height: 1,
          color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
        ),
      ],
    );
  }
}

class _FeaturedMotionProductCard extends StatefulWidget {
  final Product product;
  final bool isActive;
  final bool isMobile;
  final VoidCallback onTap;

  const _FeaturedMotionProductCard({
    required this.product,
    required this.isActive,
    this.isMobile = false,
    required this.onTap,
  });

  @override
  State<_FeaturedMotionProductCard> createState() => _FeaturedMotionProductCardState();
}

class _FeaturedMotionProductCardState extends State<_FeaturedMotionProductCard> {
  VideoPlayerController? _controller;

  String get _mediaUrl => widget.product.primaryMotionMediaUrl;
  bool get _isVideoFormat =>
      widget.product.primaryVideoUrl.isNotEmpty &&
      widget.product.primaryVideoUrl.toLowerCase().contains(RegExp(r'\.(mp4|mov|webm)(\?|$)'));

  @override
  void initState() {
    super.initState();
    _initializeMedia();
  }

  @override
  void didUpdateWidget(covariant _FeaturedMotionProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _syncPlayback();
    }
  }

  Future<void> _initializeMedia() async {
    if (!_isVideoFormat || _mediaUrl.isEmpty) {
      return;
    }

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(_mediaUrl),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _controller = controller;

    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      if (!mounted) return;
      setState(() {});
      _syncPlayback();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _controller?.dispose();
        _controller = null;
      });
    }
  }

  void _syncPlayback() {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (widget.isActive) {
      _controller!.play();
    } else {
      _controller!.pause();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep every slide edge-to-edge inside its banner viewport. Scaling
    // inactive slides inward exposed the banner background as a visible gutter.
    return SizedBox.expand(child: _buildEditorialCard(context));
  }

  /// Editorial split card: photography stays uncluttered while all product
  /// information lives on a solid, theme-aware surface for reliable contrast.
  Widget _buildEditorialCard(BuildContext context) {
    final hasDiscount = widget.product.discountPercentage > 0;
    return Material(
      // Match the information surface used by Shop the Latest ProductCards.
      color: Theme.of(context).colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        side: BorderSide(
          color: AppDesignSystem.warmGold.withValues(alpha: 0.42),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildFeaturedMedia(),
                  Positioned(
                    top: AppDesignSystem.spaceMD,
                    left: AppDesignSystem.spaceMD,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xE6211C18),
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.radiusFull,
                        ),
                        border: Border.all(
                          color: AppDesignSystem.warmGold.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Text(
                        widget.product.brand.trim().isNotEmpty
                            ? widget.product.brand.toUpperCase()
                            : 'MUDAY SELECT',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppDesignSystem.labelSmall.copyWith(
                          color: Colors.white,
                          letterSpacing: 1.15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  if (hasDiscount)
                    Positioned(
                      top: AppDesignSystem.spaceMD,
                      right: AppDesignSystem.spaceMD,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8F3028),
                          borderRadius: BorderRadius.circular(
                            AppDesignSystem.radiusFull,
                          ),
                        ),
                        child: Text(
                          '-${widget.product.discountPercentage.toStringAsFixed(0)}%',
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  if (_isVideoFormat &&
                      _controller != null &&
                      _controller!.value.isInitialized)
                    Positioned(
                      right: AppDesignSystem.spaceMD,
                      bottom: AppDesignSystem.spaceMD,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xB3211C18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(7),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 1,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppDesignSystem.spaceLG,
                  AppDesignSystem.spaceMD,
                  AppDesignSystem.spaceMD,
                  AppDesignSystem.spaceMD,
                ),
                child: Row(
                   children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.product.category.trim().isNotEmpty
                                ? widget.product.category.toUpperCase()
                                : 'FEATURED PIECE',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppDesignSystem.labelSmall.copyWith(
                              color: AppDesignSystem.onSurfaceVariant,
                              letterSpacing: 1.25,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            widget.product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppDesignSystem.titleLarge.copyWith(
                              color: AppDesignSystem.heading,
                              fontWeight: FontWeight.w800,
                              height: 1.08,
                              letterSpacing: -0.35,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            '${widget.product.price.toStringAsFixed(0)} Br',
                            maxLines: 1,
                            style: AppDesignSystem.titleMedium.copyWith(
                              color: hasDiscount
                                  ? AppDesignSystem.error
                                  : AppDesignSystem.primary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppDesignSystem.spaceSM),
                    Semantics(
                      label: 'View ${widget.product.name}',
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppDesignSystem.warmGold,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.arrow_outward_rounded,
                          color: Color(0xFF211C18),
                          size: 21,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedMedia() {
    if (_isVideoFormat &&
        _controller != null &&
        _controller!.value.isInitialized) {
      return VideoPlayer(_controller!);
    }
    if (_mediaUrl.toLowerCase().contains('gif') && _mediaUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: _mediaUrl,
        fit: BoxFit.cover,
        placeholder: (context, url) => _buildFallbackImage(),
        errorWidget: (context, url, error) => _buildFallbackImage(),
      );
    }
    if (widget.product.imageUrl.isNotEmpty) {
      return ErrorBoundaryImage(
        imageUrl: normalizeImageUrlForDisplay(widget.product.imageUrl),
        fit: BoxFit.cover,
      );
    }
    return _buildFallbackImage();
  }

  Widget _buildFallbackImage() {
    return Container(
      color: AppDesignSystem.surfaceVariant,
      child: Center(
        child: Icon(Icons.image_not_supported_outlined, size: 48, color: AppDesignSystem.onSurfaceVariant),
      ),
    );
  }
}

/// A compact banner for bottom navigation or inline use
class SubscriptionPromptBar extends ConsumerWidget {
  final String? message;
  final bool showActions;
  final VoidCallback? onJoinTap;

  const SubscriptionPromptBar({
    super.key,
    this.message,
    this.showActions = true,
    this.onJoinTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppDesignSystem.spaceMD,
        AppDesignSystem.spaceSM,
        AppDesignSystem.spaceMD,
        AppDesignSystem.spaceSM,
      ),
      child: MudayGlassSurface(
        borderRadius: 18,
        blur: 16,
        padding: EdgeInsets.all(AppDesignSystem.spaceMD),
        shadow: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final messageStyle = AppDesignSystem.bodyMedium.copyWith(
              color: isDark
                  ? AppDesignSystem.darkOnSurface
                  : AppDesignSystem.onSurface,
              fontWeight: FontWeight.w600,
              height: 1.3,
            );
            final lockIcon = Icon(
              Icons.lock_outline_rounded,
              size: 20,
              color: AppDesignSystem.primary,
            );
            final action = showActions
                ? FilledButton(
                    onPressed: onJoinTap ??
                        () => context.push('/registration-fee'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppDesignSystem.primary,
                      foregroundColor: AppDesignSystem.onPrimary,
                      elevation: 0,
                      minimumSize: const Size(0, 42),
                      padding: EdgeInsets.symmetric(
                        horizontal: AppDesignSystem.spaceMD,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      'Become a member',
                      maxLines: 1,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  )
                : const SizedBox.shrink();

            final previewCopy = Text(
              message ??
                  'Preview mode. Become a member to unlock the full Muday experience.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: messageStyle,
            );

            // On narrow phones, place the CTA on its own row. This prevents
            // the copy and button from competing for the same horizontal space.
            if (constraints.maxWidth < 360) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: lockIcon,
                      ),
                      SizedBox(width: AppDesignSystem.spaceSM),
                      Expanded(child: previewCopy),
                    ],
                  ),
                  if (showActions) ...[
                    SizedBox(height: AppDesignSystem.spaceSM),
                    Align(
                      alignment: Alignment.centerRight,
                      child: action,
                    ),
                  ],
                ],
              );
            }

            return Row(
              children: [
                lockIcon,
                SizedBox(width: AppDesignSystem.spaceSM),
                Expanded(child: previewCopy),
                if (showActions) ...[
                  SizedBox(width: AppDesignSystem.spaceSM),
                  action,
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
