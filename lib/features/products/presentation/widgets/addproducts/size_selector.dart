import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../data/models/attribute_models.dart';
import '../../providers/attribute_provider.dart';

/// Simplified size selector widget
class SizeSelector extends ConsumerStatefulWidget {
  final String category;
  final List<String> selectedSizeIds;
  final ValueChanged<List<String>> onSelectionChanged;

  const SizeSelector({
    super.key,
    required this.category,
    required this.selectedSizeIds,
    required this.onSelectionChanged,
  });

  @override
  ConsumerState<SizeSelector> createState() => _SizeSelectorState();
}

class _SizeSelectorState extends ConsumerState<SizeSelector> {
  @override
  void initState() {
    super.initState();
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

    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        border: Border.all(color: AppDesignSystem.outline),
      ),
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            children: [
              Icon(Icons.straighten, color: AppDesignSystem.primary, size: 20),
              const SizedBox(width: AppDesignSystem.spaceSM),
              Text(
                'Sizes',
                style: AppDesignSystem.titleSmall.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (availableSizes.isNotEmpty)
                IconButton(
                  onPressed: _showSizeGuide,
                  icon: const Icon(Icons.info_outline, size: 18),
                  tooltip: 'Size Guide',
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),

          // Content
          if (categoryAttributes.isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(AppDesignSystem.spaceLG),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (availableSizes.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
                child: Text(
                  'No sizes available',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            Wrap(
              spacing: AppDesignSystem.spaceSM,
              runSpacing: AppDesignSystem.spaceSM,
              children:
                  availableSizes.map((size) => _buildSizeChip(size)).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildSizeChip(AttributeValue size) {
    final isSelected = widget.selectedSizeIds.contains(size.id);

    return FilterChip(
      label: Text(size.displayName),
      selected: isSelected,
      onSelected: (_) => _toggleSize(size.id),
      selectedColor: AppDesignSystem.primary,
      checkmarkColor: AppDesignSystem.onPrimary,
      labelStyle: AppDesignSystem.bodyMedium.copyWith(
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        color:
            isSelected ? AppDesignSystem.onPrimary : AppDesignSystem.onSurface,
      ),
      visualDensity: VisualDensity.compact,
    );
  }

  void _toggleSize(String sizeId) {
    final newSelection = [...widget.selectedSizeIds];
    if (newSelection.contains(sizeId)) {
      newSelection.remove(sizeId);
    } else {
      newSelection.add(sizeId);
    }
    widget.onSelectionChanged(newSelection);
  }

  void _showSizeGuide() {
    final availableSizes = ref.read(categorySizesProvider);

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(
                  Icons.straighten,
                  color: AppDesignSystem.primary,
                  size: 20,
                ),
                const SizedBox(width: AppDesignSystem.spaceSM),
                const Text('Size Guide'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppDesignSystem.spaceSM),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.infoContainer,
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusMD,
                      ),
                    ),
                    child: Text(
                      'Size Chart for ${widget.category.toUpperCase()}',
                      style: AppDesignSystem.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppDesignSystem.info,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDesignSystem.spaceMD),
                  ...availableSizes.map(
                    (size) => Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppDesignSystem.spaceSM,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 60,
                            child: Text(
                              size.displayName,
                              style: AppDesignSystem.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              _formatMeasurements(size),
                              style: AppDesignSystem.bodySmall.copyWith(
                                color: AppDesignSystem.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDesignSystem.spaceSM),
                  Container(
                    padding: const EdgeInsets.all(AppDesignSystem.spaceSM),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.warningContainer,
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusMD,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber,
                          color: AppDesignSystem.warning,
                          size: 16,
                        ),
                        const SizedBox(width: AppDesignSystem.spaceSM),
                        Expanded(
                          child: Text(
                            'Measurements may vary between brands.',
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: AppDesignSystem.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Got it'),
              ),
            ],
          ),
    );
  }

  String _formatMeasurements(AttributeValue size) {
    final metadata = size.metadata;
    if (metadata == null) return 'No measurements';

    final measurements = metadata['measurements'] as Map<String, dynamic>?;
    if (measurements == null || measurements.isEmpty) {
      return 'No measurements available';
    }

    return measurements.entries.map((e) => '${e.key}: ${e.value}').join(', ');
  }
}
