import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/home/presentation/widgets/banners/banner_base.dart'
    show fetchDailySelection;
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/widgets/auth_action_buttons.dart';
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
  final PageController _pageController = PageController(viewportFraction: 0.96);
  List<Product> _featuredProducts = [];
  bool _isLoading = true;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadFeaturedProduct();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadFeaturedProduct() async {
    try {
      final selection = await fetchDailySelection(
        _productService,
        'subscription_banner_featured',
        limit: 12,
      );
      final products = selection.pool
          .whereType<Product>()
          .toList();
      if (products.isEmpty && selection.product != null) {
        products.add(selection.product as Product);
      }
      if (!mounted) return;
      setState(() {
        _featuredProducts = products.take(5).toList();
        _isLoading = false;
        _activeIndex = 0;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final isSubscribed =
        authState.user != null && !authState.pendingRegistrationFee;
    final isMobile = AppDesignSystem.isMobile(context);
    final isTablet = AppDesignSystem.isTablet(context);

    double height;
    if (isMobile) {
      height = 360;
    } else if (isTablet) {
      height = 420;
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
        isSubscribed: isSubscribed,
        isPendingRegistrationFee: authState.pendingRegistrationFee,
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
                child:
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : isSubscribed && _featuredProducts.isNotEmpty
                            ? _buildCarouselLayout()
                            : _buildSubscriptionPromptLayout(),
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
    required bool isSubscribed,
    required bool isPendingRegistrationFee,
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
            if (_isLoading)
              _buildMobileLoadingLayout()
            else if (isSubscribed && _featuredProducts.isNotEmpty)
              _buildMobileCarouselLayout()
            else
              _buildMobileMembershipLayout(isSubscribed, isPendingRegistrationFee),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileLoadingLayout() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/onboarding_1.jpg',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildFallbackImage(),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x44211C18), Color(0xEE211C18)],
            ),
          ),
        ),
        Positioned(
          left: AppDesignSystem.spaceLG,
          right: AppDesignSystem.spaceLG,
          bottom: AppDesignSystem.spaceLG,
          child: Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(AppDesignSystem.warmGold),
                ),
              ),
              const SizedBox(width: AppDesignSystem.spaceSM),
              Text(
                'CURATING THE LATEST EDIT',
                style: AppDesignSystem.labelSmall.copyWith(
                  color: Colors.white,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileMembershipLayout(
    bool isSubscribed,
    bool isPendingRegistrationFee,
  ) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/onboarding_1.jpg',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildFallbackImage(),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x33211C18), Color(0x55211C18), Color(0xF2211C18)],
              stops: [0.0, 0.34, 1.0],
            ),
          ),
        ),
        Positioned(
          top: AppDesignSystem.spaceLG,
          left: AppDesignSystem.spaceLG,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xB3211C18),
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.75)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppDesignSystem.warmGold,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'MUDAY  /  ETHIOPIAN LUXE',
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: Colors.white,
                    letterSpacing: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: AppDesignSystem.spaceLG,
          right: AppDesignSystem.spaceLG,
          bottom: AppDesignSystem.spaceLG,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'THE ETHIOPIAN EDIT',
                style: AppDesignSystem.labelSmall.copyWith(
                  color: AppDesignSystem.warmGold,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppDesignSystem.spaceSM),
              Text(
                widget.title ?? 'Heritage, reimagined.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppDesignSystem.headlineMedium.copyWith(
                  color: Colors.white,
                  fontSize: 30,
                  height: 1.08,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: AppDesignSystem.spaceSM),
              Text(
                widget.message ??
                    'Discover Ethiopian fashion and contemporary essentials, thoughtfully curated for you.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppDesignSystem.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.84),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppDesignSystem.spaceLG),
              if (isSubscribed)
                const SizedBox.shrink()
              else if (isPendingRegistrationFee)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => context.push('/registration-fee'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppDesignSystem.warmGold,
                      foregroundColor: const Color(0xFF211C18),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                      ),
                    ),
                    child: const Text(
                      'BECOME A MEMBER  ·  $10/YEAR',
                      style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.35),
                    ),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => context.push('/login'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.8)),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                          ),
                        ),
                        child: const Text('LOG IN', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(width: AppDesignSystem.spaceSM),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => context.push('/register'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppDesignSystem.warmGold,
                          foregroundColor: const Color(0xFF211C18),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                          ),
                        ),
                        child: const Text('JOIN MUDAY', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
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
          itemBuilder: (context, index) => Padding(
            padding: EdgeInsets.only(
              left: index == 0 ? 0 : AppDesignSystem.spaceSM,
              right: index == _featuredProducts.length - 1 ? 0 : AppDesignSystem.spaceSM,
            ),
            child: _FeaturedMotionProductCard(
              product: _featuredProducts[index],
              isActive: index == _activeIndex,
              isMobile: true,
              onTap: () => context.push('/product/${_featuredProducts[index].id}'),
            ),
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

  Widget _buildSubscriptionPromptLayout() {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.title ?? 'Explore Authentic\nEthiopian Products',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppDesignSystem.warmBrown,
                    height: 1.3,
                  ),
                ),
                SizedBox(height: AppDesignSystem.spaceSM),
                Text(
                  widget.message ??
                      'Discover the culture of Ethiopia, buy authentic goods',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppDesignSystem.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: AppDesignSystem.spaceLG),
                const AuthActionButtons(),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(24),
              bottomRight: Radius.circular(24),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/onboarding_1.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return _buildFallbackImage();
                  },
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        AppDesignSystem.warmCream.withValues(alpha: 0.7),
                        AppDesignSystem.warmCream.withValues(alpha: 0.3),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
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
    if (widget.isMobile) return _buildMobileEditorialCard();

    final card = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        onTap: widget.onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_isVideoFormat && _controller != null && _controller!.value.isInitialized)
                Positioned.fill(child: VideoPlayer(_controller!))
              else if (_mediaUrl.toLowerCase().endsWith('.gif') || _mediaUrl.toLowerCase().contains('gif'))
                Positioned.fill(
                  child: CachedNetworkImage(
                    imageUrl: _mediaUrl,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(color: AppDesignSystem.surfaceVariant),
                    errorWidget: (context, url, error) => _buildFallbackImage(),
                  ),
                )
              else
                Positioned.fill(
                  child: widget.product.imageUrl.isNotEmpty
                      ? ErrorBoundaryImage(
                          imageUrl: normalizeImageUrlForDisplay(widget.product.imageUrl),
                          fit: BoxFit.cover,
                        )
                      : _buildFallbackImage(),
                ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.1),
                        Colors.black.withValues(alpha: 0.52),
                        Colors.black.withValues(alpha: 0.82),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: AppDesignSystem.spaceMD,
                left: AppDesignSystem.spaceMD,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceSM,
                    vertical: AppDesignSystem.spaceXS,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.38),
                    borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                  ),
                  child: Text(
                    widget.product.brand.isNotEmpty ? widget.product.brand.toUpperCase() : 'FEATURED',
                    style: AppDesignSystem.labelSmall.copyWith(
                      color: Colors.white,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.product.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppDesignSystem.titleMedium.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: AppDesignSystem.spaceXS),
                            Text(
                              widget.product.category,
                              style: AppDesignSystem.bodyMedium.copyWith(
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                            SizedBox(height: AppDesignSystem.spaceSM),
                            Text(
                              '${widget.product.price.toStringAsFixed(0)} Br',
                              style: AppDesignSystem.titleSmall.copyWith(
                                color: AppDesignSystem.warmGold,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.spaceMD,
                          vertical: AppDesignSystem.spaceSM,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
                        ),
                        child: Text(
                          'Shop now',
                          style: AppDesignSystem.labelLarge.copyWith(
                            color: AppDesignSystem.primary,
                            fontWeight: FontWeight.w700,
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
      ),
    );

    return AnimatedScale(
      scale: widget.isActive ? 1.0 : 0.98,
      duration: AppDesignSystem.animationFast,
      child: card,
    );
  }

  Widget _buildMobileEditorialCard() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_isVideoFormat && _controller != null && _controller!.value.isInitialized)
              VideoPlayer(_controller!)
            else if (_mediaUrl.toLowerCase().contains('gif') && _mediaUrl.isNotEmpty)
              CachedNetworkImage(
                imageUrl: _mediaUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => _buildFallbackImage(),
                errorWidget: (context, url, error) => _buildFallbackImage(),
              )
            else if (widget.product.imageUrl.isNotEmpty)
              ErrorBoundaryImage(
                imageUrl: normalizeImageUrlForDisplay(widget.product.imageUrl),
                fit: BoxFit.cover,
              )
            else
              _buildFallbackImage(),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x55211C18), Color(0x10211C18), Color(0xF2211C18)],
                  stops: [0.0, 0.42, 1.0],
                ),
              ),
            ),
            Positioned(
              top: AppDesignSystem.spaceLG,
              left: AppDesignSystem.spaceLG,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xB3211C18),
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
                  border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.75)),
                ),
                child: Text(
                  widget.product.brand.isNotEmpty
                      ? widget.product.brand.toUpperCase()
                      : 'MUDAY SELECT',
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: Colors.white,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Positioned(
              left: AppDesignSystem.spaceLG,
              right: AppDesignSystem.spaceLG,
              bottom: AppDesignSystem.spaceLG,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'THE FEATURED PIECE',
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: AppDesignSystem.warmGold,
                            letterSpacing: 1.7,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: AppDesignSystem.spaceSM),
                        Text(
                          widget.product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppDesignSystem.headlineMedium.copyWith(
                            color: Colors.white,
                            fontSize: 27,
                            height: 1.08,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: AppDesignSystem.spaceXS),
                        Text(
                          widget.product.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppDesignSystem.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                        const SizedBox(height: AppDesignSystem.spaceSM),
                        Text(
                          '${widget.product.price.toStringAsFixed(0)} Br',
                          style: AppDesignSystem.titleMedium.copyWith(
                            color: AppDesignSystem.warmGold,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDesignSystem.spaceSM),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppDesignSystem.warmGold,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.arrow_outward_rounded, color: Color(0xFF211C18)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppDesignSystem.spaceMD,
            vertical: AppDesignSystem.spaceSM,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            border: Border(
              top: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.lock_outline, size: 20, color: AppDesignSystem.warmBrown),
              SizedBox(width: AppDesignSystem.spaceSM),
              Expanded(
                child: Text(
                  message ?? 'Preview mode • Become a Member to unlock full access',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.warmBrown,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (showActions)
                FilledButton(
                  onPressed: onJoinTap ?? () => context.push('/registration-fee'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppDesignSystem.warmBrown,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDesignSystem.spaceMD,
                    ),
                  ),
                  child: Text(
                    'Join - \$9.99/Year',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
