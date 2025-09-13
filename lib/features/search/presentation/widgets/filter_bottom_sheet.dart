import 'package:flutter/material.dart';
import '../../../../core/design/app_design_system.dart';
import '../../models/search_filters.dart';

/// Bottom sheet for configuring search filters
class FilterBottomSheet extends StatefulWidget {
  final SearchFilters currentFilters;
  final Function(SearchFilters) onFiltersApplied;

  const FilterBottomSheet({
    super.key,
    required this.currentFilters,
    required this.onFiltersApplied,
  });

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late SearchFilters _filters;
  
  // Sample filter options - in real app, these would come from the API
  final List<String> _availableCategories = [
    'Traditional Clothing',
    'Modern Wear',
    'Accessories',
    'Jewelry',
    'Home Decor',
    'Handcrafts',
  ];
  
  final List<String> _availableBrands = [
    'Ethiopian Traditions',
    'Addis Craft',
    'Highland Weavers',
    'Sheba Collections',
    'Heritage Designs',
  ];
  
  final List<String> _availableColors = [
    'Red', 'Blue', 'Green', 'Yellow', 'Black', 'White', 'Brown', 'Orange'
  ];
  
  final List<String> _availableSizes = [
    'XS', 'S', 'M', 'L', 'XL', 'XXL'
  ];

  @override
  void initState() {
    super.initState();
    _filters = widget.currentFilters;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDesignSystem.space4),
        ),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppDesignSystem.outline),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
                Expanded(
                  child: Text(
                    'Filters',
                    style: AppDesignSystem.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _filters = const SearchFilters();
                    });
                  },
                  child: const Text('Clear All'),
                ),
              ],
            ),
          ),
          
          // Filter content
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(AppDesignSystem.spaceMD),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Categories
                  _buildFilterSection(
                    'Categories',
                    _availableCategories,
                    _filters.categories,
                    (selected) => setState(() {
                      _filters = _filters.copyWith(categories: selected);
                    }),
                  ),
                  
                  SizedBox(height: AppDesignSystem.spaceLG),
                  
                  // Brands
                  _buildFilterSection(
                    'Brands',
                    _availableBrands,
                    _filters.brands,
                    (selected) => setState(() {
                      _filters = _filters.copyWith(brands: selected);
                    }),
                  ),
                  
                  SizedBox(height: AppDesignSystem.spaceLG),
                  
                  // Price Range
                  _buildPriceRangeSection(),
                  
                  SizedBox(height: AppDesignSystem.spaceLG),
                  
                  // Colors
                  _buildColorSection(),
                  
                  SizedBox(height: AppDesignSystem.spaceLG),
                  
                  // Sizes
                  _buildFilterSection(
                    'Sizes',
                    _availableSizes,
                    _filters.sizes,
                    (selected) => setState(() {
                      _filters = _filters.copyWith(sizes: selected);
                    }),
                  ),
                  
                  SizedBox(height: AppDesignSystem.spaceLG),
                  
                  // Toggle filters
                  _buildToggleSection(),
                ],
              ),
            ),
          ),
          
          // Apply button
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: AppDesignSystem.outline),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  widget.onFiltersApplied(_filters);
                  Navigator.pop(context);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.primary,
                  padding: EdgeInsets.symmetric(
                    vertical: AppDesignSystem.spaceMD,
                  ),
                ),
                child: Text(
                  'Apply Filters (${_filters.activeFilterCount})',
                  style: AppDesignSystem.titleMedium.copyWith(
                    color: AppDesignSystem.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection(
    String title,
    List<String> options,
    List<String> selected,
    Function(List<String>) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppDesignSystem.titleMedium,
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        Wrap(
          spacing: AppDesignSystem.spaceSM,
          runSpacing: AppDesignSystem.spaceSM,
          children: options.map((option) {
            final isSelected = selected.contains(option);
            return FilterChip(
              label: Text(option),
              selected: isSelected,
              onSelected: (value) {
                final newSelected = List<String>.from(selected);
                if (value) {
                  newSelected.add(option);
                } else {
                  newSelected.remove(option);
                }
                onChanged(newSelected);
              },
              selectedColor: AppDesignSystem.primary.withValues(alpha: 0.2),
              checkmarkColor: AppDesignSystem.primary,
              labelStyle: TextStyle(
                color: isSelected ? AppDesignSystem.primary : AppDesignSystem.onSurface,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPriceRangeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Price Range',
          style: AppDesignSystem.titleMedium,
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: InputDecoration(
                  labelText: 'Min Price',
                  prefixText: '\$',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                  ),
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final price = double.tryParse(value);
                  setState(() {
                    _filters = _filters.copyWith(minPrice: price);
                  });
                },
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceMD),
            Expanded(
              child: TextField(
                decoration: InputDecoration(
                  labelText: 'Max Price',
                  prefixText: '\$',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                  ),
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final price = double.tryParse(value);
                  setState(() {
                    _filters = _filters.copyWith(maxPrice: price);
                  });
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildColorSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Colors',
          style: AppDesignSystem.titleMedium,
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        Wrap(
          spacing: AppDesignSystem.spaceSM,
          runSpacing: AppDesignSystem.spaceSM,
          children: _availableColors.map((color) {
            final isSelected = _filters.colors.contains(color);
            return GestureDetector(
              onTap: () {
                final newColors = List<String>.from(_filters.colors);
                if (isSelected) {
                  newColors.remove(color);
                } else {
                  newColors.add(color);
                }
                setState(() {
                  _filters = _filters.copyWith(colors: newColors);
                });
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _getColorFromName(color),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppDesignSystem.primary : AppDesignSystem.outline,
                    width: isSelected ? 3 : 1,
                  ),
                ),
                child: isSelected
                    ? Icon(
                        Icons.check,
                        color: _getContrastColor(_getColorFromName(color)),
                        size: AppDesignSystem.iconSizeSM,
                      )
                    : null,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildToggleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Additional Filters',
          style: AppDesignSystem.titleMedium,
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        
        SwitchListTile(
          title: const Text('In Stock Only'),
          value: _filters.inStockOnly,
          onChanged: (value) {
            setState(() {
              _filters = _filters.copyWith(inStockOnly: value);
            });
          },
        ),
        
        SwitchListTile(
          title: const Text('On Sale Only'),
          value: _filters.onSaleOnly,
          onChanged: (value) {
            setState(() {
              _filters = _filters.copyWith(onSaleOnly: value);
            });
          },
        ),
        
        SwitchListTile(
          title: const Text('New Arrivals Only'),
          value: _filters.newArrivalsOnly,
          onChanged: (value) {
            setState(() {
              _filters = _filters.copyWith(newArrivalsOnly: value);
            });
          },
        ),
      ],
    );
  }

  Color _getColorFromName(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'red': return Colors.red;
      case 'blue': return Colors.blue;
      case 'green': return Colors.green;
      case 'yellow': return Colors.yellow;
      case 'black': return Colors.black;
      case 'white': return Colors.white;
      case 'brown': return Colors.brown;
      case 'orange': return Colors.orange;
      default: return Colors.grey;
    }
  }

  Color _getContrastColor(Color color) {
    return color.computeLuminance() > 0.5 ? Colors.black : Colors.white;
  }
}