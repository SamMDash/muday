import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import '../../../../core/utilities/performance_utility.dart';

class ProductGridScreen extends ConsumerStatefulWidget {
  final String brand;
  final String category;
  final String? subcategory;
  final Map<String, dynamic> initialFilters;

  const ProductGridScreen({
    super.key,
    required this.brand,
    required this.category,
    this.subcategory,
    this.initialFilters = const {},
  });

  @override
  ConsumerState<ProductGridScreen> createState() => _ProductGridScreenState();
}

class _ProductGridScreenState extends ConsumerState<ProductGridScreen> {
  late Map<String, dynamic> _activeFilters;
  String _sortBy = 'newest';
  String _viewMode = 'grid'; // 'grid' or 'list'

  // Mock products - in real app, this would come from your API
  late List<_MockProduct> _allProducts;
  late List<_MockProduct> _filteredProducts;

  @override
  void initState() {
    super.initState();
    _activeFilters = Map.from(widget.initialFilters);
    _initializeMockData();
    _applyFilters();
  }

  void _initializeMockData() {
    // Mock data that demonstrates rich product properties
    _allProducts = [
      _MockProduct(
        id: '1',
        name: 'Bodycon Midi Dress',
        brand: widget.brand,
        category: widget.category,
        subcategory: 'Bodycon Dresses',
        price: 45.99,
        originalPrice: 65.99,
        isNewIn: true,
        isBestseller: true,
        isOnSale: true,
        colors: ['Black', 'Red', 'Navy'],
        sizes: ['XS', 'S', 'M', 'L', 'XL'],
        tags: ['trending', 'date-night', 'party'],
        rating: 4.5,
        reviewCount: 124,
      ),
      _MockProduct(
        id: '2',
        name: 'Casual Maxi Dress',
        brand: widget.brand,
        category: widget.category,
        subcategory: 'Maxi Dresses',
        price: 39.99,
        originalPrice: 39.99,
        isNewIn: false,
        isBestseller: false,
        isOnSale: false,
        colors: ['Beige', 'White', 'Pink'],
        sizes: ['S', 'M', 'L', 'XL'],
        tags: ['casual', 'vacation', 'versatile'],
        rating: 4.2,
        reviewCount: 89,
      ),
      _MockProduct(
        id: '3',
        name: 'Party Mini Dress',
        brand: widget.brand,
        category: widget.category,
        subcategory: 'Mini Dresses',
        price: 29.99,
        originalPrice: 49.99,
        isNewIn: true,
        isBestseller: true,
        isOnSale: true,
        colors: ['Black', 'Gold', 'Silver'],
        sizes: ['XS', 'S', 'M', 'L'],
        tags: ['party', 'statement', 'limited-edition'],
        rating: 4.8,
        reviewCount: 203,
      ),
      // Add more mock products as needed
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildFilterBar(),
          _buildSortAndViewControls(),
          Expanded(child: _buildProductGrid()),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    String title = widget.subcategory ?? widget.category;

    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title),
          Text(
            '${widget.brand} • ${_filteredProducts.length} items',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      actions: [
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: _showSearchDialog,
        ),
        IconButton(
          icon: Icon(_viewMode == 'grid' ? Icons.view_list : Icons.grid_view),
          onPressed:
              () => setState(
                () => _viewMode = _viewMode == 'grid' ? 'list' : 'grid',
              ),
        ),
      ],
    );
  }

  Widget _buildFilterBar() {
    final activeFilterCount = _countActiveFilters();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip(
                    'All Filters',
                    activeFilterCount > 0 ? '$activeFilterCount' : null,
                    _showAllFiltersDialog,
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Price',
                    _getPriceFilterLabel(),
                    _showPriceFilter,
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Size',
                    _getSizeFilterLabel(),
                    _showSizeFilter,
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Color',
                    _getColorFilterLabel(),
                    _showColorFilter,
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Rating',
                    _getRatingFilterLabel(),
                    _showRatingFilter,
                  ),
                ],
              ),
            ),
          ),
          if (activeFilterCount > 0)
            TextButton(onPressed: _clearAllFilters, child: const Text('Clear')),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String? badge, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(16),
          color: badge != null ? Colors.black : Colors.white,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: badge != null ? Colors.white : Colors.black87,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSortAndViewControls() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          DropdownButton<String>(
            value: _sortBy,
            items: const [
              DropdownMenuItem(value: 'newest', child: Text('Newest')),
              DropdownMenuItem(
                value: 'price_low',
                child: Text('Price: Low to High'),
              ),
              DropdownMenuItem(
                value: 'price_high',
                child: Text('Price: High to Low'),
              ),
              DropdownMenuItem(value: 'rating', child: Text('Highest Rated')),
              DropdownMenuItem(value: 'popular', child: Text('Most Popular')),
            ],
            onChanged:
                (value) => setState(() {
                  _sortBy = value!;
                  _applySorting();
                }),
            underline: Container(),
          ),
          Text(
            '${_filteredProducts.length} results',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildProductGrid() {
    if (_filteredProducts.isEmpty) {
      return _buildEmptyState();
    }

    if (_viewMode == 'grid') {
      return GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio:
              0.6, // Further reduced to allow even more height for content
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: _filteredProducts.length,
        cacheExtent: PerformanceUtility.getOptimalCacheExtent(context),
        addAutomaticKeepAlives: true,
        addRepaintBoundaries: true,
        addSemanticIndexes: true,
        itemBuilder: (context, index) {
          return RepaintBoundary(
            key: ValueKey('grid_product_${_filteredProducts[index].id}'),
            child: _buildProductCard(_filteredProducts[index]),
          );
        },
      );
    } else {
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _filteredProducts.length,
        cacheExtent: PerformanceUtility.getOptimalCacheExtent(context),
        addAutomaticKeepAlives: true,
        addRepaintBoundaries: true,
        addSemanticIndexes: true,
        itemBuilder: (context, index) {
          return RepaintBoundary(
            key: ValueKey('list_product_${_filteredProducts[index].id}'),
            child: _buildProductListItem(_filteredProducts[index]),
          );
        },
      );
    }
  }

  Widget _buildProductCard(_MockProduct product) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: () => _viewProductDetails(product),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(8),
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.shopping_bag,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: _buildProductBadges(product),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton(
                      icon: const Icon(Icons.favorite_border),
                      onPressed: () => _toggleWishlist(product),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      PriceDisplay(
                        product.price,
                        sourceCurrency: 'USD',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (product.isOnSale) ...[
                        const SizedBox(width: 8),
                        PriceDisplay(
                          product.originalPrice,
                          sourceCurrency: 'USD',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Row(
                        children: List.generate(
                          5,
                          (i) => Icon(
                            i < product.rating.floor()
                                ? Icons.star
                                : Icons.star_border,
                            size: 12,
                            color: Colors.amber,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '(${product.reviewCount})',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade600,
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
    );
  }

  Widget _buildProductListItem(_MockProduct product) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _viewProductDetails(product),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.shopping_bag,
                  size: 32,
                  color: Colors.grey.shade400,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.subcategory,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        PriceDisplay(
                          product.price,
                          sourceCurrency: 'USD',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (product.isOnSale) ...[
                          const SizedBox(width: 8),
                          PriceDisplay(
                            product.originalPrice,
                            sourceCurrency: 'USD',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.favorite_border),
                onPressed: () => _toggleWishlist(product),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductBadges(_MockProduct product) {
    final badges = <Widget>[];

    if (product.isNewIn) {
      badges.add(_buildBadge('NEW', Colors.green));
    }
    if (product.isOnSale) {
      final discount =
          ((product.originalPrice - product.price) /
                  product.originalPrice *
                  100)
              .round();
      badges.add(_buildBadge('$discount% OFF', Colors.red));
    }
    if (product.isBestseller) {
      badges.add(_buildBadge('BESTSELLER', Colors.purple));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: badges,
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'No products found',
            style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your filters',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _clearAllFilters,
            child: const Text('Clear Filters'),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(
            '${_filteredProducts.length} items',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: _showAllFiltersDialog,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
            ),
            child: const Text('Filters'),
          ),
        ],
      ),
    );
  }

  // Filter and sort methods
  void _applyFilters() {
    _filteredProducts =
        _allProducts.where((product) {
          // Brand/Category filtering (already done by screen parameters)
          if (widget.subcategory != null &&
              product.subcategory != widget.subcategory) {
            return false;
          }

          // Apply dynamic filters
          for (final filter in _activeFilters.entries) {
            switch (filter.key) {
              case 'isNewIn':
                if (filter.value == true && !product.isNewIn) return false;
                break;
              case 'isBestseller':
                if (filter.value == true && !product.isBestseller) return false;
                break;
              case 'onSale':
                if (filter.value == true && !product.isOnSale) return false;
                break;
              case 'priceRange':
                final range = filter.value as List<double>;
                if (product.price < range[0] || product.price > range[1]) {
                  return false;
                }
                break;
              case 'sizes':
                final selectedSizes = filter.value as List<String>;
                if (!product.sizes.any(
                  (size) => selectedSizes.contains(size),
                )) {
                  return false;
                }
                break;
              case 'colors':
                final selectedColors = filter.value as List<String>;
                if (!product.colors.any(
                  (color) => selectedColors.contains(color),
                )) {
                  return false;
                }
                break;
              case 'minRating':
                if (product.rating < filter.value) {
                  return false;
                }
                break;
              case 'search':
                final query = filter.value.toString().toLowerCase();
                if (!product.name.toLowerCase().contains(query) &&
                    !product.subcategory.toLowerCase().contains(query) &&
                    !product.tags.any(
                      (tag) => tag.toLowerCase().contains(query),
                    )) {
                  return false;
                }
                break;
            }
          }

          return true;
        }).toList();

    _applySorting();
  }

  void _applySorting() {
    switch (_sortBy) {
      case 'newest':
        _filteredProducts.sort((a, b) => a.isNewIn ? -1 : 1);
        break;
      case 'price_low':
        _filteredProducts.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'price_high':
        _filteredProducts.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'rating':
        _filteredProducts.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'popular':
        _filteredProducts.sort(
          (a, b) => b.reviewCount.compareTo(a.reviewCount),
        );
        break;
    }
    setState(() {});
  }

  // Helper methods for filter labels
  int _countActiveFilters() {
    return _activeFilters.length;
  }

  String? _getPriceFilterLabel() {
    if (_activeFilters.containsKey('priceRange')) {
      final range = _activeFilters['priceRange'] as List<double>;
      return '${range[0].toInt()}-${range[1].toInt()} Birr';
    }
    return null;
  }

  String? _getSizeFilterLabel() {
    if (_activeFilters.containsKey('sizes')) {
      final sizes = _activeFilters['sizes'] as List<String>;
      return sizes.length == 1 ? sizes.first : '${sizes.length} sizes';
    }
    return null;
  }

  String? _getColorFilterLabel() {
    if (_activeFilters.containsKey('colors')) {
      final colors = _activeFilters['colors'] as List<String>;
      return colors.length == 1 ? colors.first : '${colors.length} colors';
    }
    return null;
  }

  String? _getRatingFilterLabel() {
    if (_activeFilters.containsKey('minRating')) {
      return '${_activeFilters['minRating']}+ stars';
    }
    return null;
  }

  void _clearAllFilters() {
    setState(() {
      _activeFilters.clear();
      _applyFilters();
    });
  }

  // Dialog methods (simplified for demo)
  void _showAllFiltersDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('All Filters'),
            content: const Text(
              'Comprehensive filter dialog would be implemented here with all filter options.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  void _showPriceFilter() {
    // Price range filter dialog
  }

  void _showSizeFilter() {
    // Size selection dialog
  }

  void _showColorFilter() {
    // Color selection dialog
  }

  void _showRatingFilter() {
    // Rating filter dialog
  }

  void _showSearchDialog() {
    // Search dialog
  }

  void _viewProductDetails(_MockProduct product) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Viewing ${product.name}')));
  }

  void _toggleWishlist(_MockProduct product) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product.name} added to wishlist')),
    );
  }
}

// Mock product class to demonstrate rich data structure
class _MockProduct {
  final String id;
  final String name;
  final String brand;
  final String category;
  final String subcategory;
  final double price;
  final double originalPrice;
  final bool isNewIn;
  final bool isBestseller;
  final bool isOnSale;
  final List<String> colors;
  final List<String> sizes;
  final List<String> tags;
  final double rating;
  final int reviewCount;

  _MockProduct({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.subcategory,
    required this.price,
    required this.originalPrice,
    required this.isNewIn,
    required this.isBestseller,
    required this.isOnSale,
    required this.colors,
    required this.sizes,
    required this.tags,
    required this.rating,
    required this.reviewCount,
  });
}
