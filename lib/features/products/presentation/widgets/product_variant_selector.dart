import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/variants/product_variant.dart';

class ProductVariantSelector extends ConsumerStatefulWidget {
  final ProductWithVariants product;
  final Function(ProductVariant?) onVariantSelected;
  final ProductVariant? selectedVariant;

  const ProductVariantSelector({
    super.key,
    required this.product,
    required this.onVariantSelected,
    this.selectedVariant,
  });

  @override
  ConsumerState<ProductVariantSelector> createState() => _ProductVariantSelectorState();
}

class _ProductVariantSelectorState extends ConsumerState<ProductVariantSelector> {
  String? _selectedColor;
  String? _selectedSize;
  String? _selectedMaterial;

  @override
  void initState() {
    super.initState();
    // Initialize with selected variant if provided
    if (widget.selectedVariant != null) {
      _selectedColor = widget.selectedVariant!.color;
      _selectedSize = widget.selectedVariant!.size;
      _selectedMaterial = widget.selectedVariant!.material;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPricingSection(),
            const SizedBox(height: 20),
            if (widget.product.availableColors.isNotEmpty)
              _buildColorSelector(),
            if (widget.product.availableColors.isNotEmpty)
              const SizedBox(height: 20),
            if (widget.product.availableSizes.isNotEmpty)
              _buildSizeSelector(),
            if (widget.product.availableSizes.isNotEmpty)
              const SizedBox(height: 20),
            if (widget.product.availableMaterials.isNotEmpty)
              _buildMaterialSelector(),
            if (widget.product.availableMaterials.isNotEmpty)
              const SizedBox(height: 20),
            _buildSelectedVariantInfo(),
          ],
        ),
      ),
    );
  }

  Widget _buildPricingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pricing',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              widget.product.priceRange,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            if (_getSelectedVariant()?.hasDiscount == true) ...[
              const SizedBox(width: 8),
              Text(
                '\$${_getSelectedVariant()!.compareAtPrice!.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  decoration: TextDecoration.lineThrough,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_getSelectedVariant()!.discountPercentage.toStringAsFixed(0)}% OFF',
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (widget.product.hasVariantPricing)
          Text(
            'Price varies by selection',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.grey[600],
            ),
          ),
      ],
    );
  }

  Widget _buildColorSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Color',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: widget.product.availableColors.map((colorOption) {
            final isSelected = _selectedColor == colorOption.value;
            final isAvailable = _isColorAvailable(colorOption.value);
            
            return GestureDetector(
              onTap: isAvailable ? () => _selectColor(colorOption.value) : null,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _parseColor(colorOption.hexColor ?? colorOption.value),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                    color: isSelected 
                        ? Theme.of(context).primaryColor
                        : Colors.grey[300]!,
                    width: isSelected ? 3 : 1,
                  ),
                  boxShadow: isSelected ? [
                    BoxShadow(
                      color: Theme.of(context).primaryColor.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ] : null,
                ),
                child: !isAvailable ? Icon(
                  Icons.close,
                  color: Colors.white,
                  size: 20,
                ) : null,
              ),
            );
          }).toList(),
        ),
        if (_selectedColor != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Selected: $_selectedColor',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSizeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Size',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => _showSizeGuide(),
              child: const Text('Size Guide'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: widget.product.availableSizes.map((sizeOption) {
            final isSelected = _selectedSize == sizeOption.value;
            final isAvailable = _isSizeAvailable(sizeOption.value);
            
            return GestureDetector(
              onTap: isAvailable ? () => _selectSize(sizeOption.value) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? Theme.of(context).primaryColor
                      : isAvailable 
                          ? Colors.white 
                          : Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected 
                        ? Theme.of(context).primaryColor
                        : Colors.grey[300]!,
                  ),
                ),
                child: Text(
                  sizeOption.display,
                  style: TextStyle(
                    color: isSelected 
                        ? Colors.white
                        : isAvailable 
                            ? Colors.black 
                            : Colors.grey[400],
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMaterialSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Material',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: widget.product.availableMaterials.map((materialOption) {
            final isSelected = _selectedMaterial == materialOption.value;
            final isAvailable = _isMaterialAvailable(materialOption.value);
            
            return GestureDetector(
              onTap: isAvailable ? () => _selectMaterial(materialOption.value) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? Theme.of(context).primaryColor
                      : isAvailable 
                          ? Colors.white 
                          : Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected 
                        ? Theme.of(context).primaryColor
                        : Colors.grey[300]!,
                  ),
                ),
                child: Text(
                  materialOption.display,
                  style: TextStyle(
                    color: isSelected 
                        ? Colors.white
                        : isAvailable 
                            ? Colors.black 
                            : Colors.grey[400],
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSelectedVariantInfo() {
    final selectedVariant = _getSelectedVariant();
    
    if (selectedVariant == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.grey[600]),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Please select options to see availability',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: selectedVariant.isInStock 
            ? Colors.green[50] 
            : Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selectedVariant.isInStock 
              ? Colors.green[200]!
              : Colors.red[200]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                selectedVariant.isInStock 
                    ? Icons.check_circle
                    : Icons.error,
                color: selectedVariant.isInStock 
                    ? Colors.green[700]
                    : Colors.red[700],
              ),
              const SizedBox(width: 8),
              Text(
                selectedVariant.stockStatus,
                style: TextStyle(
                  color: selectedVariant.isInStock 
                      ? Colors.green[700]
                      : Colors.red[700],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'SKU: ${selectedVariant.sku}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (selectedVariant.isInStock) ...[
            const SizedBox(height: 4),
            Text(
              '${selectedVariant.stock} available',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.green[700],
              ),
            ),
          ],
          if (selectedVariant.isLowStock && selectedVariant.isInStock) ...[
            const SizedBox(height: 4),
            Text(
              'Only ${selectedVariant.stock} left!',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.orange[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _selectColor(String color) {
    setState(() {
      _selectedColor = color;
    });
    _updateSelectedVariant();
  }

  void _selectSize(String size) {
    setState(() {
      _selectedSize = size;
    });
    _updateSelectedVariant();
  }

  void _selectMaterial(String material) {
    setState(() {
      _selectedMaterial = material;
    });
    _updateSelectedVariant();
  }

  void _updateSelectedVariant() {
    if (_selectedColor != null && _selectedSize != null) {
      final variant = widget.product.getVariantBySizeAndColor(_selectedSize!, _selectedColor!);
      if (variant != null && 
          (_selectedMaterial == null || variant.material == _selectedMaterial)) {
        widget.onVariantSelected(variant);
      } else {
        widget.onVariantSelected(null);
      }
    } else {
      widget.onVariantSelected(null);
    }
  }

  ProductVariant? _getSelectedVariant() {
    if (_selectedColor != null && _selectedSize != null) {
      return widget.product.getVariantBySizeAndColor(_selectedSize!, _selectedColor!);
    }
    return null;
  }

  bool _isColorAvailable(String color) {
    if (_selectedSize == null) return true;
    return widget.product.getVariantsByColor(color)
        .any((variant) => variant.size == _selectedSize && variant.isInStock);
  }

  bool _isSizeAvailable(String size) {
    if (_selectedColor == null) return true;
    return widget.product.getVariantsBySize(size)
        .any((variant) => variant.color == _selectedColor && variant.isInStock);
  }

  bool _isMaterialAvailable(String material) {
    if (_selectedColor == null || _selectedSize == null) return true;
    return widget.product.variants
        .any((variant) => 
            variant.color == _selectedColor && 
            variant.size == _selectedSize && 
            variant.material == material && 
            variant.isInStock);
  }

  Color _parseColor(String colorString) {
    // Try to parse hex color
    if (colorString.startsWith('#')) {
      return Color(int.parse(colorString.substring(1, 7), radix: 16) + 0xFF000000);
    }
    
    // Try to parse named colors
    switch (colorString.toLowerCase()) {
      case 'red': return Colors.red;
      case 'blue': return Colors.blue;
      case 'green': return Colors.green;
      case 'yellow': return Colors.yellow;
      case 'purple': return Colors.purple;
      case 'orange': return Colors.orange;
      case 'pink': return Colors.pink;
      case 'brown': return Colors.brown;
      case 'grey': case 'gray': return Colors.grey;
      case 'black': return Colors.black;
      case 'white': return Colors.white;
      default: return Colors.grey;
    }
  }

  void _showSizeGuide() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Size Guide'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Size measurements for ${widget.product.category}:'),
              const SizedBox(height: 16),
              _buildSizeGuideTable(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildSizeGuideTable() {
    // Mock size guide data - in real app this would come from the product/category
    return Table(
      border: TableBorder.all(color: Colors.grey[300]!),
      children: const [
        TableRow(
          children: [
            Padding(padding: EdgeInsets.all(8), child: Text('Size', style: TextStyle(fontWeight: FontWeight.bold))),
            Padding(padding: EdgeInsets.all(8), child: Text('Chest (in)', style: TextStyle(fontWeight: FontWeight.bold))),
            Padding(padding: EdgeInsets.all(8), child: Text('Waist (in)', style: TextStyle(fontWeight: FontWeight.bold))),
          ],
        ),
        TableRow(children: [
          Padding(padding: EdgeInsets.all(8), child: Text('XS')),
          Padding(padding: EdgeInsets.all(8), child: Text('32-34')),
          Padding(padding: EdgeInsets.all(8), child: Text('26-28')),
        ]),
        TableRow(children: [
          Padding(padding: EdgeInsets.all(8), child: Text('S')),
          Padding(padding: EdgeInsets.all(8), child: Text('34-36')),
          Padding(padding: EdgeInsets.all(8), child: Text('28-30')),
        ]),
        TableRow(children: [
          Padding(padding: EdgeInsets.all(8), child: Text('M')),
          Padding(padding: EdgeInsets.all(8), child: Text('36-38')),
          Padding(padding: EdgeInsets.all(8), child: Text('30-32')),
        ]),
        TableRow(children: [
          Padding(padding: EdgeInsets.all(8), child: Text('L')),
          Padding(padding: EdgeInsets.all(8), child: Text('38-40')),
          Padding(padding: EdgeInsets.all(8), child: Text('32-34')),
        ]),
        TableRow(children: [
          Padding(padding: EdgeInsets.all(8), child: Text('XL')),
          Padding(padding: EdgeInsets.all(8), child: Text('40-42')),
          Padding(padding: EdgeInsets.all(8), child: Text('34-36')),
        ]),
      ],
    );
  }
}