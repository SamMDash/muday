import 'package:flutter/material.dart';
import 'dart:collection';

/// Manages product filtering and sorting functionality
class ProductFilter {
  // Filter parameters
  Map<String, dynamic> _filterParams = {};
  SortOption _sortOption = SortOption.newest;
  String _searchQuery = '';
  RangeValues? _priceRange;
  List<String> _selectedCategories = [];
  List<String> _selectedBrands = [];
  double? _minRating;
  bool _onlyInStock = false;
  bool _onlyOnSale = false;

  // Getters
  Map<String, dynamic> get filterParams => UnmodifiableMapView(_filterParams);
  SortOption get sortOption => _sortOption;
  String get searchQuery => _searchQuery;
  RangeValues? get priceRange => _priceRange;
  List<String> get selectedCategories => List.unmodifiable(_selectedCategories);
  List<String> get selectedBrands => List.unmodifiable(_selectedBrands);
  double? get minRating => _minRating;
  bool get onlyInStock => _onlyInStock;
  bool get onlyOnSale => _onlyOnSale;

  // Check if any filters are active
  bool get hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _priceRange != null ||
      _selectedCategories.isNotEmpty ||
      _selectedBrands.isNotEmpty ||
      _minRating != null ||
      _onlyInStock ||
      _onlyOnSale;

  // Constructor
  ProductFilter();

  // Reset all filters
  void resetFilters() {
    _filterParams = {};
    _searchQuery = '';
    _priceRange = null;
    _selectedCategories = [];
    _selectedBrands = [];
    _minRating = null;
    _onlyInStock = false;
    _onlyOnSale = false;
  }

  // Update search query
  void setSearchQuery(String query) {
    _searchQuery = query;
    _updateFilterParams();
  }

  // Update sort option
  void setSortOption(SortOption option) {
    _sortOption = option;
    _updateFilterParams();
  }

  // Update price range
  void setPriceRange(RangeValues range) {
    _priceRange = range;
    _updateFilterParams();
  }

  // Update categories
  void setCategories(List<String> categories) {
    _selectedCategories = List.from(categories);
    _updateFilterParams();
  }

  // Toggle a single category
  void toggleCategory(String category) {
    if (_selectedCategories.contains(category)) {
      _selectedCategories.remove(category);
    } else {
      _selectedCategories.add(category);
    }
    _updateFilterParams();
  }

  // Update brands
  void setBrands(List<String> brands) {
    _selectedBrands = List.from(brands);
    _updateFilterParams();
  }

  // Toggle a single brand
  void toggleBrand(String brand) {
    if (_selectedBrands.contains(brand)) {
      _selectedBrands.remove(brand);
    } else {
      _selectedBrands.add(brand);
    }
    _updateFilterParams();
  }

  // Set minimum rating
  void setMinRating(double rating) {
    _minRating = rating;
    _updateFilterParams();
  }

  // Toggle in-stock only
  void setOnlyInStock(bool value) {
    _onlyInStock = value;
    _updateFilterParams();
  }

  // Toggle on-sale only
  void setOnlyOnSale(bool value) {
    _onlyOnSale = value;
    _updateFilterParams();
  }

  // Update filter parameters for API requests
  void _updateFilterParams() {
    final Map<String, dynamic> params = {};

    // Add search query if not empty
    if (_searchQuery.isNotEmpty) {
      params['query'] = _searchQuery;
    }

    // Add sort parameter
    params['sort'] = _sortOption.value;

    // Add price range if set
    if (_priceRange != null) {
      params['minPrice'] = _priceRange!.start;
      params['maxPrice'] = _priceRange!.end;
    }

    // Add categories if selected
    if (_selectedCategories.isNotEmpty) {
      params['categories'] = _selectedCategories.join(',');
    }

    // Add brands if selected
    if (_selectedBrands.isNotEmpty) {
      params['brands'] = _selectedBrands.join(',');
    }

    // Add minimum rating if set
    if (_minRating != null) {
      params['minRating'] = _minRating;
    }

    // Add stock status filter
    if (_onlyInStock) {
      params['inStock'] = true;
    }

    // Add sale status filter
    if (_onlyOnSale) {
      params['onSale'] = true;
    }

    _filterParams = params;
  }

  // Clone the current filter
  ProductFilter clone() {
    final newFilter = ProductFilter();
    newFilter._filterParams = Map.from(_filterParams);
    newFilter._sortOption = _sortOption;
    newFilter._searchQuery = _searchQuery;
    newFilter._priceRange = _priceRange;
    newFilter._selectedCategories = List.from(_selectedCategories);
    newFilter._selectedBrands = List.from(_selectedBrands);
    newFilter._minRating = _minRating;
    newFilter._onlyInStock = _onlyInStock;
    newFilter._onlyOnSale = _onlyOnSale;
    return newFilter;
  }
}

/// Sort options for product listings
enum SortOption {
  newest('newest', 'Newest'),
  priceAsc('price_asc', 'Price: Low to High'),
  priceDesc('price_desc', 'Price: High to Low'),
  popular('popular', 'Most Popular'),
  rating('rating', 'Highest Rated');

  final String value;
  final String label;

  const SortOption(this.value, this.label);

  static SortOption fromString(String value) {
    return SortOption.values.firstWhere(
      (option) => option.value == value,
      orElse: () => SortOption.newest,
    );
  }
}

/// Widget for displaying filter options UI
class ProductFilterView extends StatefulWidget {
  final ProductFilter initialFilter;
  final List<String> availableCategories;
  final List<String> availableBrands;
  final RangeValues priceRangeLimit;
  final Function(ProductFilter) onApplyFilter;

  const ProductFilterView({
    Key? key,
    required this.initialFilter,
    required this.availableCategories,
    required this.availableBrands,
    required this.priceRangeLimit,
    required this.onApplyFilter,
  }) : super(key: key);

  @override
  _ProductFilterViewState createState() => _ProductFilterViewState();
}

class _ProductFilterViewState extends State<ProductFilterView> {
  late ProductFilter _filter;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter.clone();
  }

  void _applyFilters() {
    widget.onApplyFilter(_filter);
    Navigator.pop(context);
  }

  void _resetFilters() {
    setState(() {
      _filter.resetFilters();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Filter Products',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              TextButton(
                onPressed: _resetFilters,
                child: const Text('Reset All'),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Price Range Filter
                  const Text(
                    'Price Range',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (_filter.priceRange != null)
                    RangeSlider(
                      values: _filter.priceRange!,
                      min: widget.priceRangeLimit.start,
                      max: widget.priceRangeLimit.end,
                      divisions: 100,
                      labels: RangeLabels(
                        '\$${_filter.priceRange!.start.toStringAsFixed(0)}',
                        '\$${_filter.priceRange!.end.toStringAsFixed(0)}',
                      ),
                      onChanged: (RangeValues values) {
                        setState(() {
                          _filter.setPriceRange(values);
                        });
                      },
                    ),
                  if (_filter.priceRange == null)
                    RangeSlider(
                      values: widget.priceRangeLimit,
                      min: widget.priceRangeLimit.start,
                      max: widget.priceRangeLimit.end,
                      divisions: 100,
                      labels: RangeLabels(
                        '\$${widget.priceRangeLimit.start.toStringAsFixed(0)}',
                        '\$${widget.priceRangeLimit.end.toStringAsFixed(0)}',
                      ),
                      onChanged: (RangeValues values) {
                        setState(() {
                          _filter.setPriceRange(values);
                        });
                      },
                    ),
                  const SizedBox(height: 16),

                  // Sort Options
                  const Text(
                    'Sort By',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: SortOption.values.map((option) {
                      return ChoiceChip(
                        label: Text(option.label),
                        selected: _filter.sortOption == option,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _filter.setSortOption(option);
                            });
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Category Filter
                  const Text(
                    'Categories',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: widget.availableCategories.map((category) {
                      return FilterChip(
                        label: Text(category),
                        selected: _filter.selectedCategories.contains(category),
                        onSelected: (selected) {
                          setState(() {
                            _filter.toggleCategory(category);
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Brand Filter (if there are any brands)
                  if (widget.availableBrands.isNotEmpty) ...[
                    const Text(
                      'Brands',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: widget.availableBrands.map((brand) {
                        return FilterChip(
                          label: Text(brand),
                          selected: _filter.selectedBrands.contains(brand),
                          onSelected: (selected) {
                            setState(() {
                              _filter.toggleBrand(brand);
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Rating Filter
                  const Text(
                    'Minimum Rating',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: _filter.minRating ?? 0.0,
                    min: 0.0,
                    max: 5.0,
                    divisions: 5,
                    label: _filter.minRating == null
                        ? 'Any'
                        : '${_filter.minRating} Stars',
                    onChanged: (value) {
                      setState(() {
                        _filter.setMinRating(value == 0.0 ? null : value);
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  // Additional Filters
                  const Text(
                    'Additional Filters',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  CheckboxListTile(
                    title: const Text('In Stock Only'),
                    value: _filter.onlyInStock,
                    onChanged: (value) {
                      setState(() {
                        _filter.setOnlyInStock(value ?? false);
                      });
                    },
                  ),
                  CheckboxListTile(
                    title: const Text('On Sale Only'),
                    value: _filter.onlyOnSale,
                    onChanged: (value) {
                      setState(() {
                        _filter.setOnlyOnSale(value ?? false);
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _applyFilters,
              child: const Text('Apply Filters'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Function to show the filter dialog
Future<void> showFilterDialog({
  required BuildContext context,
  required ProductFilter currentFilter,
  required List<String> availableCategories,
  required List<String> availableBrands,
  required RangeValues priceRangeLimit,
  required Function(ProductFilter) onApplyFilter,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (context) => SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: ProductFilterView(
        initialFilter: currentFilter,
        availableCategories: availableCategories,
        availableBrands: availableBrands,
        priceRangeLimit: priceRangeLimit,
        onApplyFilter: onApplyFilter,
      ),
    ),
  );
}

/// Class to hold filter result state for UI
class FilterResultState {
  final ProductFilter filter;
  final bool isLoading;
  final String? errorMessage;
  final int totalResults;
  final bool hasMoreResults;

  const FilterResultState({
    required this.filter,
    this.isLoading = false,
    this.errorMessage,
    this.totalResults = 0,
    this.hasMoreResults = false,
  });

  FilterResultState copyWith({
    ProductFilter? filter,
    bool? isLoading,
    String? errorMessage,
    int? totalResults,
    bool? hasMoreResults,
  }) {
    return FilterResultState(
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      totalResults: totalResults ?? this.totalResults,
      hasMoreResults: hasMoreResults ?? this.hasMoreResults,
    );
  }

  FilterResultState withError(String message) {
    return copyWith(
      isLoading: false,
      errorMessage: message,
    );
  }

  FilterResultState withLoading() {
    return copyWith(
      isLoading: true,
      errorMessage: null,
    );
  }

  FilterResultState withResults(int count, bool hasMore) {
    return copyWith(
      isLoading: false,
      errorMessage: null,
      totalResults: count,
      hasMoreResults: hasMore,
    );
  }
}