import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/services/logger_service.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/core/services/data_preloader.dart';
import 'package:zemen/features/home/presentation/utils/section_navigator.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/widgets/error_boundary_image.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';

/// CategorySpotlightSection displays featured categories with hero products
class CategorySpotlightSection extends ConsumerWidget {
  final List<dynamic>? products;
  final String? activePrimaryCategory;
  final bool isRestrictedAccess;
  final VoidCallback? onRestrictedTap;

  const CategorySpotlightSection({
    super.key,
    this.products,
    this.activePrimaryCategory,
    this.isRestrictedAccess = false,
    this.onRestrictedTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<List<dynamic>?>(
      future: DataPreloader.getPreloadedTopProducts(),
      builder: (context, cachedSnapshot) {
        final cachedProducts = cachedSnapshot.data ?? [];
        final productState = ref.watch(productProvider);

        // Use cached products if available, otherwise use fresh products
        final sourceProducts =
            products ??
            (cachedProducts.isNotEmpty
                ? cachedProducts
                : productState.products);
        final displayProducts = sourceProducts;
        final categories = _getFeaturedCategories(displayProducts);

        // Show skeleton loaders while loading
        if (categories.isEmpty && displayProducts.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceLG,
              vertical: AppDesignSystem.spaceMD,
            ),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: 4,
              itemBuilder: (context, index) => SkeletonLoading.productCard(),
            ),
          );
        }

        if (categories.isEmpty) {
          return const SizedBox.shrink();
        }

        final isMobile = AppDesignSystem.isMobile(context);

        return Container(
          margin: EdgeInsets.symmetric(
            horizontal: AppDesignSystem.getResponsiveValue(
              context,
              mobile: AppDesignSystem.spaceLG,
              tablet: AppDesignSystem.spaceXL,
              desktop: AppDesignSystem.space2XL,
            ),
          ),
          padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceLG),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              _buildHeader(
                context,
                isMobile,
                activePrimaryCategory,
                displayProducts,
              ),

              SizedBox(height: AppDesignSystem.spaceMD),

              // Categories grid
              _buildCategoriesGrid(
                context,
                categories,
                isMobile,
                displayProducts,
              ),
            ],
          ),
        );
      },
    );
  }

  List<Map<String, dynamic>> _getFeaturedCategories(List<dynamic> products) {
    final categoryGroups = <String, List<dynamic>>{};

    // Group products by category
    for (final product in products) {
      final category = (product.category ?? 'Other').toString();
      categoryGroups.putIfAbsent(category, () => []).add(product);
    }

    // Create spotlight categories with hero products using real categories in the dataset
    final spotlights = <Map<String, dynamic>>[];
    final sortedCategories =
        categoryGroups.entries.toList()
          ..sort((a, b) => b.value.length.compareTo(a.value.length));

    for (final entry in sortedCategories) {
      final categoryName = entry.key;
      final categoryProducts = entry.value;
      if (categoryProducts.isEmpty) continue;

      categoryProducts.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
      final heroProduct = categoryProducts.first;

      final categoryKey = categoryName.toLowerCase();
      IconData icon = Icons.category;
      Color color = AppDesignSystem.primary;
      if (categoryKey.contains('habesha') || categoryKey.contains('kemis')) {
        icon = Icons.checkroom;
        color = AppDesignSystem.primary;
      } else if (categoryKey.contains('chiffon')) {
        icon = Icons.style;
        color = AppDesignSystem.secondary;
      } else if (categoryKey.contains('leather')) {
        icon = Icons.business_center;
        color = AppDesignSystem.tertiary;
      } else if (categoryKey.contains('jewell') ||
          categoryKey.contains('jewel') ||
          categoryKey.contains('jewelry')) {
        icon = Icons.diamond;
        color = AppDesignSystem.warning;
      }

      spotlights.add({
        'name': categoryName,
        'icon': icon,
        'color': color,
        'heroProduct': heroProduct,
        'productCount': categoryProducts.length,
      });
    }

    return spotlights.take(4).toList();
  }

  Widget _buildHeader(
    BuildContext context,
    bool isMobile,
    String? activePrimaryCategory,
    List<dynamic> allProducts,
  ) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.warmGoldLight.withValues(
                        alpha: 0.15,
                      ),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusSM,
                      ),
                    ),
                    child: Icon(
                      Icons.category,
                      size: 16,
                      color: AppDesignSystem.warmBrown,
                    ),
                  ),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  Text(
                    'SHOP BY CATEGORY',
                    style: AppDesignSystem.labelLarge.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppDesignSystem.warmBrown,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppDesignSystem.spaceXS),
              Text(
                activePrimaryCategory != null
                    ? 'Top picks for $activePrimaryCategory'
                    : 'Explore our curated collections',
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),

        // View all button
        TextButton(
          onPressed: () {
            if (isRestrictedAccess) {
              onRestrictedTap?.call();
              return;
            }
            SectionNavigator.navigateToSection(
              context,
              title:
                  activePrimaryCategory != null
                      ? '$activePrimaryCategory Categories'
                      : 'Shop by Category',
              subtitle: 'All available products by category',
              products: allProducts,
            );
          },
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceMD,
              vertical: AppDesignSystem.spaceSM,
            ),
          ),
          child: Text(
            'View All',
            style: AppDesignSystem.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: AppDesignSystem.warmBrown,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoriesGrid(
    BuildContext context,
    List<Map<String, dynamic>> categories,
    bool isMobile,
    List<dynamic> allProducts,
  ) {
    final crossAxisCount = isMobile ? 2 : 4;
    final spacing = AppDesignSystem.spaceMD;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth =
            (constraints.maxWidth - (spacing * (crossAxisCount - 1))) /
            crossAxisCount;
        final columns = List.generate(crossAxisCount, (_) => <Widget>[]);
        for (var index = 0; index < categories.length; index++) {
          columns[index % crossAxisCount].add(
            Padding(
              padding: EdgeInsets.only(bottom: spacing),
              child: SizedBox(
                width: cardWidth,
                child: _buildCategoryCard(
                  context,
                  categories[index],
                  isMobile,
                  allProducts,
                ),
              ),
            ),
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < columns.length; index++) ...[
              Column(children: columns[index]),
              if (index < columns.length - 1) SizedBox(width: spacing),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCategoryCard(
    BuildContext context,
    Map<String, dynamic> category,
    bool isMobile,
    List<dynamic> allProducts,
  ) {
    final name = category['name'] as String;
    final icon = category['icon'] as IconData;
    final color = category['color'] as Color;
    final heroProduct = category['heroProduct'];
    final productCount = category['productCount'] as int;
    final imageUrl =
        heroProduct?.images?.isNotEmpty == true
            ? (heroProduct.images[0] as String)
            : null;

    return _CategoryCardWidget(
      name: name,
      icon: icon,
      color: color,
      imageUrl: imageUrl,
      productCount: productCount,
      isMobile: isMobile,
      onTap: () {
        try {
          if (isRestrictedAccess) {
            onRestrictedTap?.call();
            return;
          }
          final categoryProducts = _filterProductsByCategory(allProducts, name);
          if (categoryProducts.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('No products found for this category'),
              ),
            );
            return;
          }

          SectionNavigator.navigateToSection(
            context,
            title: name,
            subtitle: '$productCount products in $name',
            products: categoryProducts,
          );
        } catch (e, stack) {
          LoggerService.logError(
            'CategorySpotlightSection: Error navigating to category',
            error: e,
            stackTrace: stack,
          );
        }
      },
    );
  }

  List<dynamic> _filterProductsByCategory(
    List<dynamic> allProducts,
    String categoryName,
  ) {
    final target = categoryName.toLowerCase().trim();
    return allProducts.where((product) {
      final category = (product.category ?? '').toString().toLowerCase().trim();
      return category == target;
    }).toList();
  }
}

/// Animated category card widget with hover effects
class _CategoryCardWidget extends StatefulWidget {
  final String name;
  final IconData icon;
  final Color color;
  final String? imageUrl;
  final int productCount;
  final bool isMobile;
  final VoidCallback onTap;

  const _CategoryCardWidget({
    required this.name,
    required this.icon,
    required this.color,
    required this.imageUrl,
    required this.productCount,
    required this.isMobile,
    required this.onTap,
  });

  @override
  State<_CategoryCardWidget> createState() => _CategoryCardWidgetState();
}

class _CategoryCardWidgetState extends State<_CategoryCardWidget> {
  bool _isHovered = false;
  double? _imageAspectRatio;
  String? _resolvedImageUrl;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadImageAspectRatio();
  }

  @override
  void didUpdateWidget(covariant _CategoryCardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _removeImageListener();
      _resolvedImageUrl = null;
      _imageAspectRatio = null;
      _loadImageAspectRatio();
    }
  }

  @override
  void dispose() {
    _removeImageListener();
    super.dispose();
  }

  void _removeImageListener() {
    if (_imageStream != null && _imageListener != null) {
      _imageStream!.removeListener(_imageListener!);
    }
    _imageStream = null;
    _imageListener = null;
  }

  void _loadImageAspectRatio() {
    final rawImageUrl = widget.imageUrl;
    if (rawImageUrl == null || rawImageUrl.isEmpty) return;

    final imageUrl = normalizeImageUrlForDisplay(rawImageUrl);
    if (imageUrl == _resolvedImageUrl) return;

    _removeImageListener();
    _resolvedImageUrl = imageUrl;
    final stream = NetworkImage(
      imageUrl,
    ).resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener((imageInfo, _) {
      final image = imageInfo.image;
      if (!mounted || image.height == 0) return;
      setState(() {
        _imageAspectRatio = image.width / image.height;
      });
    }, onError: (_, __) {});

    _imageStream = stream;
    _imageListener = listener;
    stream.addListener(listener);
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: AppDesignSystem.animationFast,
        curve: Curves.easeOutCubic,
        transform:
            Matrix4.identity()
              ..setTranslationRaw(0.0, _isHovered ? -4.0 : 0.0, 0.0),
        decoration: BoxDecoration(
          color: AppDesignSystem.surface,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          border: Border.all(
            color:
                _isHovered
                    ? widget.color.withValues(alpha: 0.4)
                    : AppDesignSystem.warmBeigeLight.withValues(alpha: 0.2),
            width: _isHovered ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  _isHovered
                      ? widget.color.withValues(alpha: 0.15)
                      : Colors.black.withValues(alpha: 0.06),
              blurRadius: _isHovered ? 20 : 12,
              offset: Offset(0, _isHovered ? 8 : 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category image with overlay
                AspectRatio(
                  // Until the image loads, use a stable square placeholder.
                  // Once decoded, the card matches the image's own dimensions.
                  aspectRatio: _imageAspectRatio ?? 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Use error boundary image for graceful fallback
                      if (widget.imageUrl != null &&
                          widget.imageUrl!.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(AppDesignSystem.radiusMD),
                          ),
                          child: ErrorBoundaryImage(
                            imageUrl: normalizeImageUrlForDisplay(
                              widget.imageUrl!,
                            ),
                            fit: BoxFit.contain,
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(AppDesignSystem.radiusMD),
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                widget.color.withValues(alpha: 0.2),
                                widget.color.withValues(alpha: 0.1),
                              ],
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              widget.icon,
                              size: 48,
                              color: widget.color,
                            ),
                          ),
                        ),
                      // Gradient overlay
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(AppDesignSystem.radiusMD),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.5),
                            ],
                          ),
                        ),
                      ),

                      // Category icon and name overlay
                      Positioned(
                        bottom: AppDesignSystem.spaceSM,
                        left: AppDesignSystem.spaceSM,
                        right: AppDesignSystem.spaceSM,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedContainer(
                              duration: AppDesignSystem.animationFast,
                              padding: EdgeInsets.all(_isHovered ? 10 : 8),
                              decoration: BoxDecoration(
                                color: widget.color.withValues(alpha: 0.9),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: widget.color.withValues(alpha: 0.3),
                                    blurRadius: _isHovered ? 12 : 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                widget.icon,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: AppDesignSystem.spaceXS),
                            Text(
                              widget.name,
                              style: AppDesignSystem.titleMedium.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppDesignSystem.onPrimary,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Category details
                Padding(
                  padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 14,
                            color: widget.color,
                          ),
                          SizedBox(width: AppDesignSystem.spaceXS),
                          Text(
                            '${widget.productCount} products',
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: AppDesignSystem.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: AppDesignSystem.spaceSM),

                      // "View" CTA with arrow
                      Row(
                        children: [
                          Text(
                            'Explore',
                            style: AppDesignSystem.labelSmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: widget.color,
                            ),
                          ),
                          SizedBox(width: 4),
                          AnimatedRotation(
                            turns: _isHovered ? 0.0 : -0.125,
                            duration: AppDesignSystem.animationFast,
                            child: Icon(
                              Icons.arrow_forward,
                              size: 14,
                              color: widget.color,
                            ),
                          ),
                        ],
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
