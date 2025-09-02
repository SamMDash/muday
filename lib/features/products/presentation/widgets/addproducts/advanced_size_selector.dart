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
  ConsumerState<AdvancedSizeSelector> createState() =>
      _AdvancedSizeSelectorState();
}

class _AdvancedSizeSelectorState extends ConsumerState<AdvancedSizeSelector> {
  @override
  void initState() {
    super.initState();
    // Load attributes for the category when widget initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(categoryAttributesProvider.notifier)
          .loadCategoryAttributes(widget.category);
    });
  }

  @override
  Widget build(BuildContext context) {
    final categoryAttributes = ref.watch(categoryAttributesProvider);
    final availableSizes = ref.watch(categorySizesProvider);

    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sizes',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                IconButton(
                  onPressed: _showSizeGuide,
                  icon: const Icon(Icons.info_outline, size: 24),
                  tooltip: 'Size Guide',
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
            const SizedBox(height: 18),

            if (categoryAttributes.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (categoryAttributes.error != null)
              Center(
                child: Column(
                  children: [
                    Icon(Icons.error_outline, color: Colors.redAccent),
                    const SizedBox(height: 8),
                    Text(
                      'Failed to load sizes',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              )
            else if (availableSizes.isEmpty)
              const Center(child: Text('No sizes available for this category'))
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
      children:
          groupedSizes.entries.map((entry) {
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
                  children:
                      categorySizes
                          .map((size) => _buildSizeChip(size))
                          .toList(),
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
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color:
              isSelected
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.onSurface,
          letterSpacing: 0.5,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) => _onSizeTap(sizeAttribute.id),
      selectedColor: Theme.of(context).colorScheme.primary,
      checkmarkColor: Theme.of(context).colorScheme.onPrimary,
      backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
      side: BorderSide(
        color:
            isSelected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outlineVariant,
        width: isSelected ? 2 : 1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      elevation: isSelected ? 2 : 0,
      showCheckmark: isSelected,
    );
  }

  Map<String, List<AttributeValue>> _groupSizesByCategory(
    List<AttributeValue> sizes,
  ) {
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
      builder:
          (context) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            backgroundColor: Theme.of(context).colorScheme.surface,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Size Guide',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildSizeGuideContent(),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildSizeGuideContent() {
    final availableSizes = ref.watch(categorySizesProvider);

    if (availableSizes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'No size information available.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Size Chart for ${widget.category.toUpperCase()}',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Table(
            columnWidths: const {0: FlexColumnWidth(1), 1: FlexColumnWidth(2)},
            children: [
              TableRow(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                children: [
                  _buildTableCell('Size', isHeader: true),
                  _buildTableCell('Measurements', isHeader: true),
                ],
              ),
              ...availableSizes.map(
                (size) => TableRow(
                  children: [
                    _buildTableCell(size.displayName),
                    _buildTableCell(_formatMeasurements(size)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Note: Measurements may vary slightly between brands. Please refer to individual product pages for specific sizing information.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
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
