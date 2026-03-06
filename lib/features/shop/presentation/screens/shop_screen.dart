import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/shared/models/navigation_model.dart';
import 'package:zemen/shared/providers/navigation_providers.dart';
import 'package:zemen/shared/services/navigation_service.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/widgets/error_boundary_image.dart';

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  final ProductService _productService = ProductService();

  List<Product> _allProducts = [];
  bool _isLoadingProducts = true;
  String? _productError;

  @override
  void initState() {
    super.initState();
    _loadAllProducts();
  }

  Future<void> _loadAllProducts() async {
    setState(() {
      _isLoadingProducts = true;
      _productError = null;
    });

    try {
      final result = await _productService.fetchProducts(
        filter: ProductFilter(status: 'approved'),
        page: 1,
        limit: 300,
      );

      final fetched =
          (result['products'] as List<dynamic>? ?? [])
              .map((item) => Product.fromJson(item as Map<String, dynamic>))
              .toList();

      if (!mounted) return;
      setState(() {
        _allProducts = fetched;
        _isLoadingProducts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _productError = e.toString();
        _isLoadingProducts = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryAsync = ref.watch(primaryCategoryProvider);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        title: const Text('Shop'),
      ),
      body: primaryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _buildPrimaryError(),
        data: (primaryCategories) {
          if (_isLoadingProducts) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_productError != null) {
            return _buildProductError();
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(primaryCategoryProvider);
              await _loadAllProducts();
            },
            child: ListView(
              padding: EdgeInsets.all(AppDesignSystem.spaceMD),
              children: [
                Text(
                  'Browse Catalog',
                  style: AppDesignSystem.headlineSmall.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: AppDesignSystem.spaceXS),
                Text(
                  'Category -> Subcategory -> Products',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: AppDesignSystem.spaceMD),
                ...primaryCategories.map(_buildPrimaryTile),
                SizedBox(height: AppDesignSystem.spaceXL),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPrimaryError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 56, color: AppDesignSystem.error),
          SizedBox(height: AppDesignSystem.spaceMD),
          Text('Failed to load categories', style: AppDesignSystem.titleMedium),
          SizedBox(height: AppDesignSystem.spaceSM),
          FilledButton(
            onPressed: () => ref.invalidate(primaryCategoryProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildProductError() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppDesignSystem.spaceLG),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 56, color: AppDesignSystem.error),
            SizedBox(height: AppDesignSystem.spaceMD),
            Text('Failed to load products', style: AppDesignSystem.titleMedium),
            SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              _productError ?? 'Unknown error',
              textAlign: TextAlign.center,
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceMD),
            FilledButton(
              onPressed: _loadAllProducts,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryTile(CatalogItem primary) {
    return Card(
      margin: EdgeInsets.only(bottom: AppDesignSystem.spaceSM),
      child: ExpansionTile(
        tilePadding: EdgeInsets.symmetric(
          horizontal: AppDesignSystem.spaceMD,
          vertical: AppDesignSystem.spaceXS,
        ),
        title: Text(
          primary.name,
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          primary.description ?? 'Browse ${primary.name}',
          style: AppDesignSystem.bodySmall.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        children: [
          FutureBuilder<List<CatalogItem>>(
            future: NavigationService.getSecondaryCategories(primary.name),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Padding(
                  padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                  child: const CircularProgressIndicator(),
                );
              }

              final secondary = snapshot.data ?? [];
              if (secondary.isEmpty) {
                return Padding(
                  padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                  child: Text(
                    'No subcategories found',
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
                );
              }

              return Column(
                children: secondary
                    .map((sec) => _buildSecondaryTile(primary.name, sec))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSecondaryTile(String primaryName, CatalogItem secondary) {
    return ExpansionTile(
      tilePadding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.spaceLG,
        vertical: 0,
      ),
      title: Text(
        secondary.name,
        style: AppDesignSystem.titleSmall.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        secondary.description ?? 'View products',
        style: AppDesignSystem.bodySmall.copyWith(
          color: AppDesignSystem.onSurfaceVariant,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      children: [
        // Navigation service currently uses 2-level structure by default.
        // If tertiary exists in future, this branch can render nested tiles.
        _buildProductListForPath(
          primary: primaryName,
          secondary: secondary.name,
        ),
      ],
    );
  }

  Widget _buildProductListForPath({
    required String primary,
    required String secondary,
    String? tertiary,
  }) {
    final products = _productsForPath(
      primary: primary,
      secondary: secondary,
      tertiary: tertiary,
    );

    if (products.isEmpty) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          AppDesignSystem.spaceXL,
          0,
          AppDesignSystem.spaceMD,
          AppDesignSystem.spaceSM,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'No products available under this category yet.',
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Column(
      children: products.take(20).map((product) {
        return ListTile(
          dense: true,
          contentPadding: EdgeInsets.fromLTRB(
            AppDesignSystem.spaceXL,
            AppDesignSystem.spaceXS,
            AppDesignSystem.spaceMD,
            AppDesignSystem.spaceXS,
          ),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
            child: SizedBox(
              width: 44,
              height: 44,
              child: (product.images.isNotEmpty)
                  ? ErrorBoundaryImage(
                      imageUrl: normalizeImageUrlForDisplay(product.images.first),
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: AppDesignSystem.surfaceVariant,
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        size: 18,
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
            ),
          ),
          title: Text(
            product.name,
            style: AppDesignSystem.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${product.brand} • ${product.category} • ETB ${product.finalPrice.toStringAsFixed(2)}',
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Icon(
            Icons.chevron_right,
            color: AppDesignSystem.onSurfaceVariant,
          ),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ProductDetailScreen(productId: product.id),
              ),
            );
          },
        );
      }).toList(),
    );
  }

  List<Product> _productsForPath({
    required String primary,
    required String secondary,
    String? tertiary,
  }) {
    final p = primary.toLowerCase().trim();
    final s = secondary.toLowerCase().trim();
    final t = (tertiary ?? '').toLowerCase().trim();

    List<Product> strict = _allProducts.where((product) {
      final brand = product.brand.toLowerCase();
      final category = product.category.toLowerCase();
      final section = product.section.toLowerCase();
      final tags = product.tags.map((e) => e.toLowerCase()).toList();

      final matchSecondary =
          category.contains(s) || section.contains(s) || tags.any((x) => x.contains(s));
      final matchPrimary =
          brand.contains(p) || category.contains(p) || section.contains(p) || tags.any((x) => x.contains(p));
      final matchTertiary =
          t.isEmpty ||
          category.contains(t) ||
          section.contains(t) ||
          tags.any((x) => x.contains(t));

      return matchPrimary && matchSecondary && matchTertiary;
    }).toList();

    if (strict.isNotEmpty) {
      strict.sort((a, b) => b.rating.compareTo(a.rating));
      return strict;
    }

    // Fallback: match by secondary only, so each branch still shows useful products.
    final fallback = _allProducts.where((product) {
      final category = product.category.toLowerCase();
      final section = product.section.toLowerCase();
      final tags = product.tags.map((e) => e.toLowerCase()).toList();
      return category.contains(s) || section.contains(s) || tags.any((x) => x.contains(s));
    }).toList();

    fallback.sort((a, b) => b.rating.compareTo(a.rating));
    return fallback;
  }
}
