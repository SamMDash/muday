import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:zemen/utils/product_service.dart';
import 'package:zemen/utils/product_filter.dart';
import 'package:zemen/models/product.dart';
import 'package:zemen/services/analytics_service.dart';
import 'package:zemen/widgets/product_card.dart';
import 'package:zemen/services/offline_storage_service.dart';

class ProductSearchScreen extends StatefulWidget {
  final String? initialQuery;
  final String? categoryId;
  
  const ProductSearchScreen({
    Key? key, 
    this.initialQuery, 
    this.categoryId,
  }) : super(key: key);

  @override
  State<ProductSearchScreen> createState() => _ProductSearchScreenState();
}

class _ProductSearchScreenState extends State<ProductSearchScreen> {
  // Controllers and services
  final TextEditingController _searchController = TextEditingController();
  late ProductService _productService;
  late OfflineStorageService _offlineStorage;
  late AnalyticsService _analyticsService;
  
  // State variables
  List<Product> _products = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 1;
  final int _pageSize = 20;
  
  // Filter and sort variables
  ProductFilter _filter = ProductFilter.empty();
  String _sortOption = 'newest';
  RangeValues _priceRange = const RangeValues(0, 1000);
  double _minRating = 0;
  bool _onlyInStock = false;
  bool _onlyOnSale = false;
  String? _selectedCategory;
  String? _selectedBrand;
  
  // Filter UI state
  bool _isFilterVisible = false;
  
  @override
  void initState() {
    super.initState();
    
    // Initialize search controller with initial query if provided
    if (widget.initialQuery != null) {
      _searchController.text = widget.initialQuery!;
    }
    
    // Set category ID if provided
    if (widget.categoryId != null) {
      _selectedCategory = widget.categoryId;
    }
    
    // Initialize services
    _productService = ProductService();
    _initOfflineStorage();
    _initAnalyticsService();
    
    // Load products
    _loadProducts();
  }

  Future<void> _initOfflineStorage() async {
    _offlineStorage = await OfflineStorageService.getInstance();
  }

  Future<void> _initAnalyticsService() async {
    _analyticsService = await AnalyticsService.getInstance();
    _analyticsService.logScreenView('Product Search');
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
  
  // Load products with current filters
  Future<void> _loadProducts({bool refresh = false}) async {
    if (_isLoading) return;
    
    if (refresh) {
      setState(() {
        _currentPage = 1;
        _hasMore = true;
        _products = [];
      });
    }
    
    if (!_hasMore) return;
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Build filter based on current state
      final newFilter = _buildFilter();
      
      // Get products from service or offline storage
      final List<Product> newProducts;
      
      if (_offlineStorage != null) {
        newProducts = await _offlineStorage.getProducts(
          categoryId: _selectedCategory,
          page: _currentPage,
          limit: _pageSize,
        );
      } else {
        // Fallback to direct API call
        final result = await _productService.fetchProducts(
          filter: newFilter,
          page: _currentPage,
          limit: _pageSize,
        );
        
        final List<dynamic> productsJson = result['products'];
        newProducts = productsJson.map((json) => Product.fromJson(json)).toList();
      }
      
      // Apply client-side filtering and sorting if needed
      final filteredProducts = _applyClientSideFilters(newProducts);
      
      setState(() {
        if (refresh) {
          _products = filteredProducts;
        } else {
          _products.addAll(filteredProducts);
        }
        
        _currentPage++;
        _hasMore = filteredProducts.length >= _pageSize;
        _isLoading = false;
      });
      
      // Log search event
      if (_searchController.text.isNotEmpty) {
        _analyticsService.logSearch(_searchController.text);
      }
      
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load products. Please try again.'))
      );
    }
  }
  
  // Build filter based on current state
  ProductFilter _buildFilter() {
    return ProductFilter(
      searchQuery: _searchController.text.isNotEmpty ? _searchController.text : null,
      priceRange: _priceRange.start > 0 || _priceRange.end < 1000 ? _priceRange : null,
      categoryIds: _selectedCategory != null ? [_selectedCategory!] : null,
      minRating: _minRating > 0 ? _minRating : null,
      sortBy: _sortOption,
      inStockOnly: _onlyInStock ? true : null,
      onSaleOnly: _onlyOnSale ? true : null,
    );
  }
  
  // Apply additional client-side filters/sorting if needed
  List<Product> _applyClientSideFilters(List<Product> products) {
    // Start with the products provided
    List<Product> result = List<Product>.from(products);
    
    // Apply brand filter if selected
    if (_selectedBrand != null && _selectedBrand!.isNotEmpty) {
      result = ProductFilter.filterByBrand(result, _selectedBrand!);
    }
    
    // Apply additional filters if needed
    if (_onlyInStock) {
      result = ProductFilter.filterByAvailability(result);
    }
    
    if (_onlyOnSale) {
      result = ProductFilter.filterByDiscount(result);
    }
    
    // Apply client-side sort
    result = ProductFilter.sortProducts(result, _sortOption);
    
    return result;
  }
  
  // Refresh products on filter change
  void _onFilterChanged() {
    _loadProducts(refresh: true);
  }
  
  // Show filter bottom sheet
  void _showFilterSheet() {
    setState(() {
      _isFilterVisible = !_isFilterVisible;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Search'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          if (_isFilterVisible) _buildFilterPanel(),
          _buildSortBar(),
          Expanded(
            child: _buildProductGrid(),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search products...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isNotEmpty 
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  _onFilterChanged();
                },
              )
            : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
          filled: true,
          fillColor: Colors.grey[100],
        ),
        onSubmitted: (_) => _onFilterChanged(),
      ),
    );
  }
  
  Widget _buildFilterPanel() {
    return Container(
      padding: const EdgeInsets.all(12.0),
      color: Colors.grey[100],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Filters',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          
          // Price Range Slider
          Row(
            children: [
              const Text('Price Range: '),
              Text(
                '\$${_priceRange.start.toInt()} - \$${_priceRange.end.toInt()}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          RangeSlider(
            values: _priceRange,
            min: 0,
            max: 1000,
            divisions: 100,
            labels: RangeLabels(
              '\$${_priceRange.start.toInt()}',
              '\$${_priceRange.end.toInt()}',
            ),
            onChanged: (RangeValues values) {
              setState(() {
                _priceRange = values;
              });
            },
            onChangeEnd: (_) => _onFilterChanged(),
          ),
          
          // Rating filter
          Row(
            children: [
              const Text('Min Rating: '),
              Text(
                '${_minRating.toInt()} stars',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Slider(
            value: _minRating,
            min: 0,
            max: 5,
            divisions: 5,
            label: '${_minRating.toInt()} stars',
            onChanged: (value) {
              setState(() {
                _minRating = value;
              });
            },
            onChangeEnd: (_) => _onFilterChanged(),
          ),
          
          // Checkboxes for availability and sale
          Row(
            children: [
              Checkbox(
                value: _onlyInStock,
                onChanged: (value) {
                  setState(() {
                    _onlyInStock = value ?? false;
                    _onFilterChanged();
                  });
                },
              ),
              const Text('In Stock Only'),
              
              const SizedBox(width: 16),
              
              Checkbox(
                value: _onlyOnSale,
                onChanged: (value) {
                  setState(() {
                    _onlyOnSale = value ?? false;
                    _onFilterChanged();
                  });
                },
              ),
              const Text('On Sale Only'),
            ],
          ),
          
          const SizedBox(height: 8),
          
          // Apply and Reset buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _priceRange = const RangeValues(0, 1000);
                    _minRating = 0;
                    _onlyInStock = false;
                    _onlyOnSale = false;
                    _selectedBrand = null;
                    _onFilterChanged();
                  });
                },
                child: const Text('Reset Filters'),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isFilterVisible = false;
                  });
                  _onFilterChanged();
                },
                child: const Text('Apply Filters'),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildSortBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      color: Colors.grey[200],
      child: Row(
        children: [
          const Text('Sort by: '),
          DropdownButton<String>(
            value: _sortOption,
            underline: Container(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                setState(() {
                  _sortOption = newValue;
                  _onFilterChanged();
                });
              }
            },
            items: const [
              DropdownMenuItem(value: 'newest', child: Text('Newest')),
              DropdownMenuItem(value: 'price_asc', child: Text('Price: Low to High')),
              DropdownMenuItem(value: 'price_desc', child: Text('Price: High to Low')),
              DropdownMenuItem(value: 'rating', child: Text('Top Rated')),
              DropdownMenuItem(value: 'popularity', child: Text('Popular')),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildProductGrid() {
    if (_isLoading && _products.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    
    if (_products.isEmpty) {
      return const Center(
        child: Text('No products found. Try different search or filters.'),
      );
    }
    
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification scrollInfo) {
        if (scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent && !_isLoading && _hasMore) {
          _loadProducts();
        }
        return false;
      },
      child: GridView.builder(
        padding: const EdgeInsets.all(8.0),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.7,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: _products.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index < _products.length) {
            return ProductCard(
              product: _products[index],
              onTap: () {
                // Navigate to product details
                // Navigator.push(...);
                
                // Log product view event
                _analyticsService.logViewProduct(
                  productId: _products[index].id,
                  productName: _products[index].name,
                  price: _products[index].price,
                  currency: 'USD', // Change as needed
                  category: _products[index].category,
                  brand: _products[index].brand,
                );
              },
            );
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }
}