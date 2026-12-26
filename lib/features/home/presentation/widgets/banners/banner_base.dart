import 'dart:async';
import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/widgets/error_boundary_image.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/utils/product_filter.dart';

/// BannerBase is a reusable base widget for promotional banners.
/// Uses AppDesignSystem for design and LoggerService for error handling.
class BannerBase extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onTap;
  final String? imageUrl;
  final Color? backgroundColor;
  final bool isDark;
  final String? badgeText;
  final double heightScale;
  // Use a non-const constructor so adding/removing fields won't break hot reload
  const BannerBase({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onTap,
    this.imageUrl,
    this.backgroundColor,
    this.isDark = false,
    this.badgeText,
    this.heightScale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = AppDesignSystem.isMobile(context);
    final isTablet = AppDesignSystem.isTablet(context);

    // Establish the responsive base height before optional banner-specific scaling.
    double bannerHeight;
    if (isMobile) {
      bannerHeight = (screenWidth * 0.68).clamp(220.0, 280.0);
    } else if (isTablet) {
      bannerHeight = (screenWidth * 0.32).clamp(250.0, 310.0);
    } else {
      bannerHeight = (screenWidth * 0.22).clamp(280.0, 340.0);
    }

    bannerHeight *= heightScale;

    // isMobile handled inside _BannerContent where needed
    return Container(
      // The home hero is a full-bleed visual: let its image reach both
      // screen edges while keeping a small vertical separation from content.
      margin: EdgeInsets.symmetric(
        horizontal: 0,
        vertical: AppDesignSystem.spaceMD,
      ),
      height: bannerHeight, // Fixed height for proper rendering
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 24,
            spreadRadius: 0,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              try {
                onTap();
              } catch (e, stack) {
                LoggerService.logError(
                  'BannerBase: Error on banner tap',
                  error: e,
                  stackTrace: stack,
                );
              }
            },
            child: _BannerContent(
              title: title,
              subtitle: subtitle,
              buttonBuilder: _buildButton,
              onTap: onTap,
              imageUrl: imageUrl,
              backgroundColor: backgroundColor,
              isDark: isDark,
              badgeText: badgeText,
            ),
          ),
        ),
      ),
    );
  }

  /// Builds the banner button with error handling for tap events.
  Widget _buildButton(BuildContext context) {
    final isMobile = AppDesignSystem.isMobile(context);
    return Container(
      height:
          isMobile
              ? AppDesignSystem.buttonHeightSM
              : AppDesignSystem.buttonHeight,
      decoration: BoxDecoration(
        color: AppDesignSystem.warmGold,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            try {
              onTap();
            } catch (e, stack) {
              LoggerService.logError(
                'BannerBase: Error on button tap',
                error: e,
                stackTrace: stack,
              );
            }
          },
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.getResponsiveValue(
                context,
                mobile: AppDesignSystem.spaceLG,
                tablet: AppDesignSystem.spaceXL,
                desktop: AppDesignSystem.space2XL,
              ),
            ),
            child: Center(
              child: Text(
                buttonText,
                style: (isMobile
                        ? AppDesignSystem.labelMedium
                        : AppDesignSystem.labelLarge)
                    .copyWith(
                      color: AppDesignSystem.onSurface,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Extracted content widget to keep BannerBase small and support animated scale
class _BannerContent extends StatefulWidget {
  final String title;
  final String subtitle;
  final Widget Function(BuildContext) buttonBuilder;
  final String? imageUrl;
  final Color? backgroundColor;
  final bool isDark;
  final VoidCallback onTap;
  final String? badgeText;

  const _BannerContent({
    required this.title,
    required this.subtitle,
    required this.buttonBuilder,
    required this.onTap,
    this.imageUrl,
    this.backgroundColor,
    this.isDark = false,
    this.badgeText,
  });

  @override
  State<_BannerContent> createState() => _BannerContentState();
}

class _BannerContentState extends State<_BannerContent> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = AppDesignSystem.isMobile(context);

    return AnimatedScale(
      scale: _pressed ? 0.995 : 1.0,
      duration: AppDesignSystem.animationFast,
      child: GestureDetector(
        onTap: () {
          try {
            widget.onTap();
          } catch (e, stack) {
            LoggerService.logError(
              'BannerContent: Error on tap',
              error: e,
              stackTrace: stack,
            );
          }
        },
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background image with error boundary
            if (widget.imageUrl != null && widget.imageUrl!.isNotEmpty)
              Positioned.fill(
                child:
                    widget.imageUrl!.startsWith('assets/')
                        ? Image.asset(widget.imageUrl!, fit: BoxFit.cover)
                        : ErrorBoundaryImage(
                          imageUrl: normalizeImageUrlForDisplay(
                            widget.imageUrl!,
                          ),
                          fit: BoxFit.cover,
                        ),
              )
            else
              Positioned.fill(
                child: Container(
                  color:
                      widget.backgroundColor ??
                      (widget.isDark
                          ? AppDesignSystem.primary
                          : AppDesignSystem.surface),
                ),
              ),
            // Layered dark-to-clear treatment keeps photography visible while
            // protecting text contrast in both light and dark app themes.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    stops: const [0.0, 0.42, 0.78, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.88),
                      Colors.black.withValues(alpha: 0.68),
                      Colors.black.withValues(alpha: 0.22),
                      Colors.black.withValues(alpha: 0.08),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.28),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Subtle gold accent ties the campaign banners to Muday branding.
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 5,
                color: AppDesignSystem.warmGold,
              ),
            ),
            // Content is left-aligned with a controlled width so the image
            // remains a strong visual feature instead of sitting behind a poster.
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(
                  AppDesignSystem.getResponsiveValue(
                    context,
                    mobile: AppDesignSystem.spaceXL,
                    tablet: AppDesignSystem.space2XL,
                    desktop: AppDesignSystem.space2XL,
                  ),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: screenWidth * (isMobile ? 0.78 : 0.58),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 3,
                          margin: EdgeInsets.only(
                            bottom: AppDesignSystem.spaceMD,
                          ),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.warmGold,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        Text(
                          widget.title.toUpperCase(),
                          textAlign: TextAlign.left,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: (isMobile
                                  ? AppDesignSystem.headlineMedium
                                  : AppDesignSystem.displaySmall)
                              .copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                letterSpacing: isMobile ? 1.1 : 1.8,
                                height: 1.08,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    offset: const Offset(0, 2),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                        ),
                        SizedBox(height: AppDesignSystem.spaceSM),
                        Text(
                          widget.subtitle,
                          textAlign: TextAlign.left,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: (isMobile
                                  ? AppDesignSystem.bodyMedium
                                  : AppDesignSystem.bodyLarge)
                              .copyWith(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontWeight: FontWeight.w500,
                                height: 1.35,
                                letterSpacing: 0.2,
                              ),
                        ),
                        SizedBox(height: AppDesignSystem.spaceLG),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: widget.buttonBuilder(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Optional Badge
            if (widget.badgeText != null)
              Positioned(
                top: AppDesignSystem.spaceLG,
                right: AppDesignSystem.spaceLG,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceMD,
                    vertical: AppDesignSystem.spaceXS,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.warmGold,
                    borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    widget.badgeText!.toUpperCase(),
                    style: AppDesignSystem.labelSmall.copyWith(
                      color: AppDesignSystem.onSurface,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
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

/// A reusable full-bleed banner carousel with optional indicators and swipe support.
class BannerCarousel extends StatefulWidget {
  final List<String> images;
  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onTap;
  final Duration rotationInterval;
  final bool showIndicators;
  final bool enableSwipe;
  final bool isDark;

  const BannerCarousel({
    super.key,
    required this.images,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onTap,
    this.rotationInterval = const Duration(seconds: 5),
    this.showIndicators = true,
    this.enableSwipe = true,
    this.isDark = false,
  });

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

// Simple container for the pool and the selected product
class BannerSelection {
  final List<dynamic> pool;
  final dynamic product;

  BannerSelection({required this.pool, this.product});
}

/// Selects a daily banner product from the authenticated account's local catalogue.
/// A remote fetch is used only when the local catalogue is genuinely empty.
Future<BannerSelection> fetchDailySelection(
  ProductService productService,
  String cacheKeyPrefix, {
  int limit = 20,
  String? activePrimaryCategory,
}) async {
  try {
    // Home banners paint from the account-scoped SQLite catalogue first.
    var sourcePool = await productService.getCachedProducts(
      filter: ProductFilter(onSaleOnly: true, status: 'approved'),
      page: 1,
      limit: limit,
    );

    if (sourcePool.isEmpty) {
      sourcePool = await productService.getCachedProducts(
        filter: ProductFilter(status: 'approved'),
        page: 1,
        limit: limit,
      );
    }

    // Only a cold local catalogue needs a foreground fetch. The banner widget
    // itself keeps its editorial content visible while this request runs.
    if (sourcePool.isEmpty) {
      final saleResult = await productService.fetchProducts(
        filter: ProductFilter(onSaleOnly: true, status: 'approved'),
        limit: limit,
      );
      sourcePool =
          (saleResult['products'] as List?)?.whereType<Product>().toList() ??
          <Product>[];
      if (sourcePool.isEmpty) {
        final result = await productService.fetchProducts(
          filter: ProductFilter(status: 'approved'),
          limit: limit,
        );
        sourcePool =
            (result['products'] as List?)?.whereType<Product>().toList() ??
            <Product>[];
      }
    }

    var pool = sourcePool;
    if (activePrimaryCategory != null) {
      final category = activePrimaryCategory.toLowerCase();
      pool = sourcePool.where((product) {
        final value = '${product.category} ${product.brand}'.toLowerCase();
        if (category.contains('habesha') || category.contains('kemis')) {
          return value.contains('habesha') || value.contains('kemis');
        }
        if (category.contains('chiffon')) return value.contains('chiffon');
        if (category.contains('leather')) return value.contains('leather');
        if (category.contains('jewell') || category.contains('jewel') || category.contains('jewelry')) {
          return value.contains('jewell') || value.contains('jewel') || value.contains('jewelry');
        }
        return !value.contains('habesha') && !value.contains('kemis') &&
            !value.contains('chiffon') && !value.contains('leather') &&
            !value.contains('jewell') && !value.contains('jewel') &&
            !value.contains('jewelry');
      }).toList();
    }

    // If there are no cached sale items for this category, use its cached
    // catalogue products instead of waiting for a second network request.
    if (pool.isEmpty && activePrimaryCategory != null) {
      final cachedAll = await productService.getCachedProducts(
        filter: ProductFilter(status: 'approved'),
        page: 1,
        limit: limit,
      );
      final category = activePrimaryCategory.toLowerCase();
      pool = cachedAll.where((product) {
        final value = '${product.category} ${product.brand}'.toLowerCase();
        return value.contains(category) || category.contains(value);
      }).toList();
    }

    if (pool.isEmpty) return BannerSelection(pool: [], product: null);
    final selected = _selectDailySlice(pool, 1, seedSalt: cacheKeyPrefix);
    final product = selected.isNotEmpty ? selected.first : null;

    return BannerSelection(pool: pool, product: product);
  } catch (e, stack) {
    LoggerService.logError('fetchDailySelection failed', error: e, stackTrace: stack);
    return BannerSelection(pool: [], product: null);
  }
}

List<dynamic> _selectDailySlice(
  List<dynamic> items,
  int count, {
  String seedSalt = '',
}) {
  if (items.isEmpty) return [];
  final now = DateTime.now();
  final seed = int.parse(
    '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}',
  );
  final salt = seedSalt.codeUnits.fold<int>(0, (total, unit) => total + unit);
  final start = (seed + salt) % items.length;
  if (items.length <= count) return items;
  if (start + count <= items.length) {
    return items.sublist(start, start + count);
  }
  return items.sublist(start) +
      items.sublist(0, (start + count) % items.length);
}

class _BannerCarouselState extends State<BannerCarousel> {
  late final PageController _pageController;
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    if (widget.images.isNotEmpty) _startAutoPlay();
  }

  void _startAutoPlay() {
    _timer?.cancel();
    _timer = Timer.periodic(widget.rotationInterval, (_) {
      if (!mounted || widget.images.isEmpty) return;
      final next = (_currentPage + 1) % widget.images.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void didUpdateWidget(covariant BannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.images.length != widget.images.length) {
      _currentPage = 0;
      _pageController.jumpToPage(0);
      if (widget.images.isNotEmpty) {
        _startAutoPlay();
      } else {
        _timer?.cancel();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bannerHeight = AppDesignSystem.getResponsiveValue(
      context,
      mobile: 280.0,
      tablet: 320.0,
      desktop: 360.0,
    );
    return SizedBox(
      height: bannerHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.images.isEmpty)
            Container(
              color:
                  widget.isDark
                      ? AppDesignSystem.primary
                      : AppDesignSystem.surface,
            )
          else
            PageView.builder(
              controller: _pageController,
              physics:
                  widget.enableSwipe
                      ? null
                      : const NeverScrollableScrollPhysics(),
              itemCount: widget.images.length,
              onPageChanged: (idx) => setState(() => _currentPage = idx),
              itemBuilder: (context, index) {
                final url = widget.images[index].trim();
                if (url.isEmpty) {
                  return Container(
                    color: AppDesignSystem.surface,
                    width: double.infinity,
                    height: double.infinity,
                  );
                }
                return ErrorBoundaryImage(
                  imageUrl: normalizeImageUrlForDisplay(url),
                  fit: BoxFit.cover,
                );
              },
            ),
          // overlay content (centered)
          Positioned.fill(
            child: BannerOverlay(
              title: widget.title,
              subtitle: widget.subtitle,
              buttonText: widget.buttonText,
              onTap: widget.onTap,
              isDark: widget.isDark,
            ),
          ),
          if (widget.showIndicators && widget.images.length > 1)
            Positioned(
              bottom: AppDesignSystem.spaceSM,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(widget.images.length, (i) {
                  final active = i == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4.0),
                    width: active ? 12.0 : 8.0,
                    height: active ? 12.0 : 8.0,
                    decoration: BoxDecoration(
                      color:
                          active
                              ? AppDesignSystem.onPrimary
                              : AppDesignSystem.onSurface.withValues(
                                alpha: 0.6,
                              ),
                      shape: BoxShape.circle,
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }
}

/// Lightweight overlay used by BannerCarousel. Keeps the overlay centered and has no external margins.
class BannerOverlay extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onTap;
  final bool isDark;

  const BannerOverlay({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onTap,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = AppDesignSystem.isMobile(context);
    return Container(
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.getResponsiveValue(
          context,
          mobile: 2.0,
          tablet: 6.0,
          desktop: 12.0,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: (isMobile
                    ? AppDesignSystem.headlineMedium
                    : AppDesignSystem.displaySmall)
                .copyWith(
                  color:
                      isDark
                          ? AppDesignSystem.onPrimary
                          : AppDesignSystem.onSurface,
                  fontWeight: FontWeight.w700,
                ),
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: (isMobile
                    ? AppDesignSystem.bodyMedium
                    : AppDesignSystem.bodyLarge)
                .copyWith(
                  color: (isDark
                          ? AppDesignSystem.onPrimary
                          : AppDesignSystem.onSurface)
                      .withValues(alpha: 0.9),
                ),
          ),
          SizedBox(height: AppDesignSystem.spaceLG),
          ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isDark ? AppDesignSystem.primary : AppDesignSystem.surface,
              foregroundColor:
                  isDark
                      ? AppDesignSystem.onPrimary
                      : AppDesignSystem.onSurface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 2.0,
                vertical: AppDesignSystem.spaceSM,
              ),
              child: Text(
                buttonText,
                style: AppDesignSystem.labelLarge.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated shine effect that sweeps across the image
class _ShineEffect extends StatefulWidget {
  final bool isDark;

  const _ShineEffect({required this.isDark});

  @override
  State<_ShineEffect> createState() => _ShineEffectState();
}

class _ShineEffectState extends State<_ShineEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(period: const Duration(seconds: 4));

    _animation = Tween<double>(
      begin: -1.0,
      end: 2.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: [
                (_animation.value - 0.3).clamp(0.0, 1.0),
                _animation.value.clamp(0.0, 1.0),
                (_animation.value + 0.3).clamp(0.0, 1.0),
              ],
              colors: [
                Colors.transparent,
                Colors.white.withValues(alpha: widget.isDark ? 0.15 : 0.25),
                Colors.transparent,
              ],
            ),
          ),
        );
      },
    );
  }
}
