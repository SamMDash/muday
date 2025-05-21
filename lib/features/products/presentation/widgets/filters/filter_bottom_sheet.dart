import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/app/constants/dimensions.dart';
import 'package:zemen/features/products/presentation/providers/search_provider.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/products/presentation/widgets/filters/category_filter_widget.dart';
import 'package:zemen/features/products/presentation/widgets/filters/price_range_filter_widget.dart';
import 'package:zemen/features/products/presentation/widgets/filters/rating_filter_widget.dart';
import 'package:zemen/features/products/presentation/widgets/filters/sort_options_widget.dart';
import 'package:zemen/features/products/presentation/widgets/filters/toggle_filter_widget.dart';

class FilterBottomSheet extends ConsumerStatefulWidget {
  const FilterBottomSheet({super.key});

  @override
  ConsumerState<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends ConsumerState<FilterBottomSheet> {
  late ProductFilter _workingFilter;
  final Map<String, bool> _toggleFilters = {
    'inStockOnly': false,
    'onSaleOnly': false,
    'featuredOnly': false,
  };
  int _activeFilterCount = 0;

  @override
  void initState() {
    super.initState();
    final searchState = ref.read(searchProvider);
    _workingFilter = searchState.activeFilters;

    // Initialize the toggle filters from the active filters
    _toggleFilters['inStockOnly'] = _workingFilter.inStockOnly ?? false;
    _toggleFilters['onSaleOnly'] = _workingFilter.onSaleOnly ?? false;
    _toggleFilters['featuredOnly'] = _workingFilter.featuredOnly ?? false;
    
    _calculateActiveFilterCount();
  }

  void _calculateActiveFilterCount() {
    int count = 0;
    
    // Count category filters
    if (_workingFilter.categoryIds != null && _workingFilter.categoryIds!.isNotEmpty) {
      count += _workingFilter.categoryIds!.length;
    }
    
    // Count price filter if not at default range
    final searchState = ref.read(searchProvider);
    final allProducts = searchState.allProducts;
    if (allProducts.isNotEmpty && _workingFilter.priceRange != null) {
      final defaultPriceRange = ProductFilter.getPriceRange(allProducts);
      if (_workingFilter.priceRange!.start > defaultPriceRange['min']! ||
          _workingFilter.priceRange!.end < defaultPriceRange['max']!) {
        count += 1;
      }
    }
    
    // Count rating filter
    if (_workingFilter.minRating != null && _workingFilter.minRating! > 0) {
      count += 1;
    }
    
    // Count toggle filters
    if (_workingFilter.inStockOnly == true) count += 1;
    if (_workingFilter.onSaleOnly == true) count += 1;
    if (_workingFilter.featuredOnly == true) count += 1;
    
    setState(() {
      _activeFilterCount = count;
    });
  }
  
  void _applyFilters() {
    final searchNotifier = ref.read(searchProvider.notifier);
    searchNotifier.updateFilters(_workingFilter);
    Navigator.pop(context);
  }

  void _resetFilters() {
    final searchNotifier = ref.read(searchProvider.notifier);
    searchNotifier.resetFilters();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final searchState = ref.watch(searchProvider);
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding = mediaQuery.padding.bottom;
    
    // Define our toggle filter options
    final List<ToggleFilterOption> toggleOptions = [
      const ToggleFilterOption(
        id: 'inStockOnly',
        label: 'In Stock Only',
        icon: Icons.inventory_2,
        description: 'Show only items that are currently in stock',
      ),
      const ToggleFilterOption(
        id: 'onSaleOnly',
        label: 'On Sale',
        icon: Icons.local_offer,
        description: 'Show only items with active discounts',
      ),
      const ToggleFilterOption(
        id: 'featuredOnly',
        label: 'Featured',
        icon: Icons.star,
        description: 'Show only featured products',
      ),
    ];

    // Get the price range for the slider
    final priceRange = searchState.allProducts.isNotEmpty
        ? ProductFilter.getPriceRange(searchState.allProducts)
        : {'min': 0.0, 'max': 1000.0};
    
    return Container(
      height: mediaQuery.size.height * 0.85,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with title and close button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filter Products',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Close',
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Filters content - scrollable
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sort options
                  SortOptionsWidget(
                    onSortOptionSelected: (sortOption) {
                      setState(() {
                        _workingFilter = _workingFilter.copyWith(
                          sortBy: sortOption,
                        );
                      });
                    },
                  ),
                  
                  const Divider(height: 1),
                  
                  // Toggle filters
                  ToggleFiltersWidget(
                    options: toggleOptions,
                    currentValues: _toggleFilters,
                    onToggleChanged: (optionId, isActive) {
                      setState(() {
                        _toggleFilters[optionId] = isActive;
                        
                        switch (optionId) {
                          case 'inStockOnly':
                            _workingFilter = _workingFilter.copyWith(
                              inStockOnly: isActive,
                            );
                            break;
                          case 'onSaleOnly':
                            _workingFilter = _workingFilter.copyWith(
                              onSaleOnly: isActive,
                            );
                            break;
                          case 'featuredOnly':
                            _workingFilter = _workingFilter.copyWith(
                              featuredOnly: isActive,
                            );
                            break;
                        }
                        
                        _calculateActiveFilterCount();
                      });
                    },
                  ),
                  
                  // Categories filter
                  if (searchState.availableFilters['categories']?.isNotEmpty ?? false)
                    CategoryFilterWidget(
                      categories: searchState.availableFilters['categories']!,
                      onCategoriesSelected: (categoryIds) {
                        setState(() {
                          _workingFilter = _workingFilter.copyWith(
                            categoryIds: categoryIds,
                          );
                          _calculateActiveFilterCount();
                        });
                      },
                    ),
                  
                  const Divider(height: 1),
                  
                  // Price range filter
                  PriceRangeFilterWidget(
                    minPrice: priceRange['min']!,
                    maxPrice: priceRange['max']!,
                    onRangeSelected: (range) {
                      setState(() {
                        _workingFilter = _workingFilter.copyWith(
                          priceRange: range,
                        );
                        _calculateActiveFilterCount();
                      });
                    },
                  ),
                  
                  const Divider(height: 1),
                  
                  // Rating filter
                  RatingFilterWidget(
                    onRatingSelected: (rating) {
                      setState(() {
                        _workingFilter = _workingFilter.copyWith(
                          minRating: rating,
                        );
                        _calculateActiveFilterCount();
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          
          // Bottom buttons
          Container(
            padding: EdgeInsets.only(
              left: 16, 
              right: 16, 
              top: 16, 
              bottom: 16 + bottomPadding,
            ),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha((0.05 * 255).round()),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _resetFilters,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Reset'),
                  ),
                ),
                AppSizes.gapW16,
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _applyFilters,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      _activeFilterCount > 0 
                          ? 'Apply ($_activeFilterCount)' 
                          : 'Apply',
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

/// Helper function to show the filter bottom sheet
void showFilterBottomSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const FilterBottomSheet(),
  );
}