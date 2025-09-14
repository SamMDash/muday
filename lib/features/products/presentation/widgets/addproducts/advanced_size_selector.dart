import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../data/models/attribute_models.dart';
import '../../providers/attribute_provider.dart';

/// Modern size selector widget with category-specific sizes and measurements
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

    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        border: Border.all(color: AppDesignSystem.outline),
      ),
      padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: AppDesignSystem.spaceMD),
          _buildContent(categoryAttributes, availableSizes),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Sizes',
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppDesignSystem.onSurface,
          ),
        ),
        IconButton(
          onPressed: _showSizeGuide,
          icon: Icon(
            Icons.info_outline_rounded,
            color: AppDesignSystem.onSurfaceVariant,
          ),
          tooltip: 'Size Guide',
          style: IconButton.styleFrom(
            backgroundColor: AppDesignSystem.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(
    CategoryAttributesState categoryAttributes,
    List<AttributeValue> availableSizes,
  ) {
    if (categoryAttributes.isLoading) {
      return _buildLoadingState();
    } else if (categoryAttributes.error != null) {
      return _buildErrorState();
    } else if (availableSizes.isEmpty) {
      return _buildEmptyState();
    } else {
      return _buildSizeGrid(availableSizes);
    }
  }

  Widget _buildLoadingState() {
    return Container(
      height: 120,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: AppDesignSystem.primary,
            strokeWidth: 2,
          ),
          const SizedBox(height: AppDesignSystem.spaceSM),
          Text(
            'Loading sizes...',
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      height: 120,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: AppDesignSystem.error,
            size: 32,
          ),
          const SizedBox(height: AppDesignSystem.spaceSM),
          Text(
            'Failed to load sizes',
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.error,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      height: 120,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            color: AppDesignSystem.onSurfaceVariant,
            size: 32,
          ),
          const SizedBox(height: AppDesignSystem.spaceSM),
          Text(
            'No sizes available for this category',
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSizeGrid(List<AttributeValue> sizes) {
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
                    style: AppDesignSystem.labelSmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppDesignSystem.onSurfaceVariant,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: AppDesignSystem.spaceSM),
                ],
                Wrap(
                  spacing: AppDesignSystem.spaceSM,
                  runSpacing: AppDesignSystem.spaceSM,
                  children:
                      categorySizes
                          .map((size) => _buildSizeChip(size))
                          .toList(),
                ),
                if (groupedSizes.length > 1)
                  const SizedBox(height: AppDesignSystem.spaceMD),
              ],
            );
          }).toList(),
    );
  }

  Widget _buildSizeChip(AttributeValue sizeAttribute) {
    final isSelected = widget.selectedSizeIds.contains(sizeAttribute.id);

    return Material(
      borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
        onTap: () => _onSizeTap(sizeAttribute.id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDesignSystem.spaceMD,
            vertical: AppDesignSystem.spaceSM,
          ),
          decoration: BoxDecoration(
            color:
                isSelected
                    ? AppDesignSystem.primary
                    : AppDesignSystem.surfaceContainer,
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
            border: Border.all(
              color:
                  isSelected
                      ? AppDesignSystem.primary
                      : AppDesignSystem.outline,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected) ...[
                Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: AppDesignSystem.onPrimary,
                ),
                const SizedBox(width: AppDesignSystem.space1),
              ],
              Text(
                sizeAttribute.displayName,
                style: AppDesignSystem.bodyMedium.copyWith(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color:
                      isSelected
                          ? AppDesignSystem.onPrimary
                          : AppDesignSystem.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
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
            backgroundColor: AppDesignSystem.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusXL),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
              padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDialogHeader(),
                  const SizedBox(height: AppDesignSystem.spaceMD),
                  Flexible(child: _buildSizeGuideContent()),
                  const SizedBox(height: AppDesignSystem.spaceLG),
                  _buildDialogActions(),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildDialogHeader() {
    return Row(
      children: [
        Icon(
          Icons.straighten_rounded,
          color: AppDesignSystem.primary,
          size: 24,
        ),
        const SizedBox(width: AppDesignSystem.spaceSM),
        Expanded(
          child: Text(
            'Size Guide',
            style: AppDesignSystem.headlineSmall.copyWith(
              fontWeight: FontWeight.w600,
              color: AppDesignSystem.onSurface,
            ),
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(
            Icons.close_rounded,
            color: AppDesignSystem.onSurfaceVariant,
          ),
          style: IconButton.styleFrom(
            backgroundColor: AppDesignSystem.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDialogActions() {
    return Row(
      children: [
        Expanded(
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: AppDesignSystem.primary,
              foregroundColor: AppDesignSystem.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
              ),
              padding: const EdgeInsets.symmetric(
                vertical: AppDesignSystem.spaceMD,
              ),
            ),
            child: Text(
              'Got it',
              style: AppDesignSystem.bodyLarge.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSizeGuideContent() {
    final availableSizes = ref.watch(categorySizesProvider);

    if (availableSizes.isEmpty) {
      return _buildEmptyGuideState();
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
            decoration: BoxDecoration(
              color: AppDesignSystem.infoContainer,
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppDesignSystem.info,
                  size: 20,
                ),
                const SizedBox(width: AppDesignSystem.spaceSM),
                Expanded(
                  child: Text(
                    'Size Chart for ${widget.category.toUpperCase()}',
                    style: AppDesignSystem.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppDesignSystem.info,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          _buildSizeTable(availableSizes),
          const SizedBox(height: AppDesignSystem.spaceMD),
          _buildSizeNote(),
        ],
      ),
    );
  }

  Widget _buildEmptyGuideState() {
    return Container(
      height: 200,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            color: AppDesignSystem.onSurfaceVariant,
            size: 48,
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          Text(
            'No size information available',
            style: AppDesignSystem.bodyLarge.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSizeTable(List<AttributeValue> sizes) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppDesignSystem.outline),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
      ),
      child: Column(
        children: [
          _buildTableHeader(),
          ...sizes.asMap().entries.map((entry) {
            final index = entry.key;
            final size = entry.value;
            return _buildTableRow(size, index.isEven);
          }),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    return Container(
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceContainer,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(AppDesignSystem.radiusLG),
          topRight: Radius.circular(AppDesignSystem.radiusLG),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: Text(
              'Size',
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppDesignSystem.onSurface,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'Measurements',
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppDesignSystem.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow(AttributeValue size, bool isEven) {
    return Container(
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color:
            isEven ? AppDesignSystem.surface : AppDesignSystem.surfaceVariant,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 1,
            child: Text(
              size.displayName,
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w500,
                color: AppDesignSystem.onSurface,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _formatMeasurements(size),
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSizeNote() {
    return Container(
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.warningContainer,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: AppDesignSystem.warning,
            size: 16,
          ),
          const SizedBox(width: AppDesignSystem.spaceSM),
          Expanded(
            child: Text(
              'Measurements may vary slightly between brands. Please refer to individual product pages for specific sizing information.',
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.warning,
                height: 1.4,
              ),
            ),
          ),
        ],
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
