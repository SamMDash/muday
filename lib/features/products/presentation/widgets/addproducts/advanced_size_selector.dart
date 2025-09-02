import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/attribute_models.dart';
import '../../providers/attribute_provider.dart';

/// Advanced size selector widget with category-specific sizes and measurements
class AdvancedSizeSelector extends ConsumerStatefulWidget {
  final String category;
  final List<String> selectedSizeIds;
  final ValueChanged<List<String>> onSelectionChanged;
  final bool allowMultipleSelection;

  const AdvancedSizeSelector({
    super.key,
    required this.category,
    required this.selectedSizeIds,
    required this.onSelectionChanged,
    this.allowMultipleSelection = true,
  });

  @override
  ConsumerState<AdvancedSizeSelector> createState() => _AdvancedSizeSelectorState();
}

class _AdvancedSizeSelectorState extends ConsumerState<AdvancedSizeSelector> {
  @override
  void initState() {
    super.initState();
    // Load attributes for the category when widget initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(categoryAttributesProvider.notifier).loadCategoryAttributes(widget.category);
    });
  }

  @override
  Widget build(BuildContext context) {
    final categoryAttributes = ref.watch(categoryAttributesProvider);
    final availableSizes = ref.watch(categorySizesProvider);

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sizes',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                IconButton(
                  onPressed: _showSizeGuide,
                  icon: const Icon(Icons.info_outline),
                  tooltip: 'Size Guide',
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (categoryAttributes.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (categoryAttributes.error != null)
              Center(
                child: Column(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red[300]),
                    const SizedBox(height: 8),
                    Text(
                      'Failed to load sizes',
                      style: TextStyle(color: Colors.red[700]),
                    ),
                  ],
                ),
              )
            else if (availableSizes.isEmpty)
              const Center(
                child: Text('No sizes available for this category'),
              )
            else
              _buildSizeGrid(availableSizes),
          ],
        ),
      ),
    );
  }

  Widget _buildSizeGrid(List<AttributeValue> sizes) {
    // Group sizes by category if needed
    final groupedSizes = _groupSizesByCategory(sizes);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: groupedSizes.entries.map((entry) {
        final categoryName = entry.key;
        final categorySizes = entry.value;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (groupedSizes.length > 1) ...[
              Text(
                categoryName.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categorySizes.map((size) => _buildSizeChip(size)).toList(),
            ),
            if (groupedSizes.length > 1) const SizedBox(height: 16),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildSizeChip(AttributeValue sizeAttribute) {
    final isSelected = widget.selectedSizeIds.contains(sizeAttribute.id);
    
    return FilterChip(
      label: Text(
        sizeAttribute.displayName,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          color: isSelected ? Colors.white : null,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) => _onSizeTap(sizeAttribute.id),
      selectedColor: Theme.of(context).primaryColor,
      checkmarkColor: Colors.white,
      backgroundColor: Colors.grey[100],
      side: BorderSide(
        color: isSelected 
            ? Theme.of(context).primaryColor 
            : Colors.grey[300]!,
        width: isSelected ? 2 : 1,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
  }

  Map<String, List<AttributeValue>> _groupSizesByCategory(List<AttributeValue> sizes) {
    final Map<String, List<AttributeValue>> grouped = {};
    
    for (final size in sizes) {
      // Extract category from metadata or use default
      final category = size.metadata?['category'] as String? ?? widget.category;
      
      grouped.putIfAbsent(category, () => []).add(size);
    }
    
    return grouped;
  }

  void _onSizeTap(String sizeId) {
    List<String> newSelection = [...widget.selectedSizeIds];

    if (widget.allowMultipleSelection) {
      if (newSelection.contains(sizeId)) {
        newSelection.remove(sizeId);
      } else {
        newSelection.add(sizeId);
      }
    } else {
      newSelection = [sizeId];
    }

    widget.onSelectionChanged(newSelection);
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
              _buildSizeGuideContent(),
            ],
          ),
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

  Widget _buildSizeGuideContent() {
    final availableSizes = ref.watch(categorySizesProvider);

    if (availableSizes.isEmpty) {
      return const Text('No size information available.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Size Chart for ${widget.category.toUpperCase()}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        
        // Build size chart table
        Table(
          border: TableBorder.all(color: Colors.grey[300]!),
          columnWidths: const {
            0: FlexColumnWidth(1),
            1: FlexColumnWidth(2),
          },
          children: [
            // Header
            TableRow(
              decoration: BoxDecoration(color: Colors.grey[100]),
              children: [
                _buildTableCell('Size', isHeader: true),
                _buildTableCell('Measurements', isHeader: true),
              ],
            ),
            // Size rows
            ...availableSizes.map((size) => TableRow(
              children: [
                _buildTableCell(size.displayName),
                _buildTableCell(_formatMeasurements(size)),
              ],
            )),
          ],
        ),
        
        const SizedBox(height: 16),
        Text(
          'Note: Measurements may vary slightly between brands. Please refer to individual product pages for specific sizing information.',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _buildTableCell(String text, {bool isHeader = false}) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  String _formatMeasurements(AttributeValue size) {
    final metadata = size.metadata;
    if (metadata == null) return 'No measurements available';
    
    final measurements = metadata['measurements'] as Map<String, dynamic>?;
    if (measurements == null || measurements.isEmpty) {
      return 'No measurements available';
    }
    
    return measurements.entries
        .map((entry) => '${entry.key}: ${entry.value}')
        .join(', ');
  }
}
