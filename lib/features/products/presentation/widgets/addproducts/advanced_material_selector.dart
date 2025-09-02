import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/attribute_models.dart';
import '../../providers/attribute_provider.dart';

/// Advanced material selector widget with sustainability and care information
class AdvancedMaterialSelector extends ConsumerStatefulWidget {
  final String category;
  final List<String> selectedMaterialIds;
  final ValueChanged<List<String>> onSelectionChanged;
  final bool allowMultipleSelection;

  const AdvancedMaterialSelector({
    super.key,
    required this.category,
    required this.selectedMaterialIds,
    required this.onSelectionChanged,
    this.allowMultipleSelection = true,
  });

  @override
  ConsumerState<AdvancedMaterialSelector> createState() =>
      _AdvancedMaterialSelectorState();
}

class _AdvancedMaterialSelectorState
    extends ConsumerState<AdvancedMaterialSelector> {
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
    final availableMaterials = ref.watch(categoryMaterialsProvider);

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Materials',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children:
                  widget.selectedMaterialIds.isEmpty
                      ? [
                        Text(
                          'No materials selected',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ]
                      : widget.selectedMaterialIds.map((id) {
                        final material = availableMaterials.firstWhere(
                          (m) => m.id == id,
                          orElse:
                              () => AttributeValue(
                                id: id,
                                value: id,
                                displayName: id,
                              ),
                        );
                        return Chip(
                          label: Text(material.displayName),
                          onDeleted: () => _onMaterialTap(id),
                        );
                      }).toList(),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.list),
              label: const Text('Select Materials'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                _showMaterialSelectorModal(
                  context,
                  categoryAttributes,
                  availableMaterials,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showMaterialSelectorModal(
    BuildContext context,
    dynamic categoryAttributes,
    List<AttributeValue> availableMaterials,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        if (categoryAttributes.isLoading) {
          return const Padding(
            padding: EdgeInsets.all(32.0),
            child: Center(child: CircularProgressIndicator()),
          );
        } else if (categoryAttributes.error != null) {
          return Padding(
            padding: const EdgeInsets.all(32.0),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, color: Colors.red[300]),
                  const SizedBox(height: 8),
                  Text(
                    'Failed to load materials',
                    style: TextStyle(color: Colors.red[700]),
                  ),
                ],
              ),
            ),
          );
        } else if (availableMaterials.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(32.0),
            child: Center(
              child: Text('No materials available for this category'),
            ),
          );
        } else {
          return Padding(
            padding: const EdgeInsets.fromLTRB(0, 24, 0, 0),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 72),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.tune_outlined),
                            const SizedBox(width: 8),
                            Text(
                              'Select Materials',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ...availableMaterials
                            .map((material) => _buildMaterialTile(material))
                            .toList(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 6,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          );
        }
      },
    );
  }

  Widget _buildMaterialTile(AttributeValue materialAttribute) {
    final isSelected = widget.selectedMaterialIds.contains(
      materialAttribute.id,
    );
    final sustainabilityInfo = _getSustainabilityInfo(materialAttribute);
    final careInfo = _getCareInfo(materialAttribute);

    return Card(
      elevation: isSelected ? 2 : 0,
      color:
          isSelected
              ? Theme.of(context).primaryColor.withValues(alpha: 0.1)
              : null,
      child: CheckboxListTile(
        value: isSelected,
        onChanged: (selected) => _onMaterialTap(materialAttribute.id),
        title: Text(
          materialAttribute.displayName,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (sustainabilityInfo != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    _getSustainabilityIcon(sustainabilityInfo['rating']),
                    size: 16,
                    color: _getSustainabilityColor(
                      sustainabilityInfo['rating'],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    sustainabilityInfo['label'],
                    style: TextStyle(
                      fontSize: 12,
                      color: _getSustainabilityColor(
                        sustainabilityInfo['rating'],
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (careInfo != null) ...[
              const SizedBox(height: 4),
              Text(
                careInfo,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ],
        ),
        secondary: IconButton(
          icon: const Icon(Icons.info_outline),
          onPressed: () => _showMaterialInfo(materialAttribute),
        ),
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
  }

  void _onMaterialTap(String materialId) {
    List<String> newSelection = [...widget.selectedMaterialIds];

    if (widget.allowMultipleSelection) {
      if (newSelection.contains(materialId)) {
        newSelection.remove(materialId);
      } else {
        newSelection.add(materialId);
      }
    } else {
      newSelection = [materialId];
    }

    widget.onSelectionChanged(newSelection);
  }

  void _showMaterialInfo(AttributeValue material) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(material.displayName),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [_buildMaterialInfoContent(material)],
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

  Widget _buildMaterialInfoContent(AttributeValue material) {
    final metadata = material.metadata ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Description
        if (metadata['description'] != null) ...[
          Text(
            'Description',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(metadata['description']),
          const SizedBox(height: 16),
        ],

        // Properties
        if (metadata['properties'] != null) ...[
          Text(
            'Properties',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...((metadata['properties'] as List<dynamic>?)
                  ?.map<Widget>(
                    (prop) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check,
                            size: 16,
                            color: Colors.green,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(prop.toString())),
                        ],
                      ),
                    ),
                  )
                  .toList() ??
              []),
          const SizedBox(height: 16),
        ],

        // Care Instructions
        if (metadata['careInstructions'] != null) ...[
          Text(
            'Care Instructions',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...((metadata['careInstructions'] as List<dynamic>?)
                  ?.map<Widget>(
                    (instruction) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.local_laundry_service, size: 16),
                          const SizedBox(width: 8),
                          Expanded(child: Text(instruction.toString())),
                        ],
                      ),
                    ),
                  )
                  .toList() ??
              []),
          const SizedBox(height: 16),
        ],

        // Sustainability
        const Text(
          'Sustainability',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _buildSustainabilityInfo(material),
      ],
    );
  }

  Widget _buildSustainabilityInfo(AttributeValue material) {
    final sustainabilityInfo = _getSustainabilityInfo(material);

    if (sustainabilityInfo == null) {
      return const Text('No sustainability information available.');
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _getSustainabilityColor(
          sustainabilityInfo['rating'],
        ).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _getSustainabilityColor(
            sustainabilityInfo['rating'],
          ).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _getSustainabilityIcon(sustainabilityInfo['rating']),
            color: _getSustainabilityColor(sustainabilityInfo['rating']),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sustainabilityInfo['label'],
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _getSustainabilityColor(
                      sustainabilityInfo['rating'],
                    ),
                  ),
                ),
                if (sustainabilityInfo['description'] != null)
                  Text(
                    sustainabilityInfo['description'],
                    style: const TextStyle(fontSize: 12),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic>? _getSustainabilityInfo(AttributeValue material) {
    final metadata = material.metadata;
    if (metadata == null) return null;

    final sustainability = metadata['sustainability'] as Map<String, dynamic>?;
    if (sustainability == null) return null;

    final rating = sustainability['rating'] as String? ?? 'unknown';
    final labels = {
      'excellent': 'Eco-Friendly',
      'good': 'Sustainable',
      'fair': 'Moderately Sustainable',
      'poor': 'Low Sustainability',
      'unknown': 'Sustainability Unknown',
    };

    return {
      'rating': rating,
      'label': labels[rating] ?? 'Unknown',
      'description': sustainability['description'],
    };
  }

  String? _getCareInfo(AttributeValue material) {
    final metadata = material.metadata;
    if (metadata == null) return null;

    final careInstructions = metadata['careInstructions'] as List<dynamic>?;
    if (careInstructions == null || careInstructions.isEmpty) return null;

    return careInstructions.take(2).join(', ');
  }

  IconData _getSustainabilityIcon(String rating) {
    switch (rating) {
      case 'excellent':
        return Icons.eco;
      case 'good':
        return Icons.nature;
      case 'fair':
        return Icons.nature_outlined;
      case 'poor':
        return Icons.warning_outlined;
      default:
        return Icons.help_outline;
    }
  }

  Color _getSustainabilityColor(String rating) {
    switch (rating) {
      case 'excellent':
        return Colors.green[700]!;
      case 'good':
        return Colors.green[500]!;
      case 'fair':
        return Colors.orange[600]!;
      case 'poor':
        return Colors.red[600]!;
      default:
        return Colors.grey[600]!;
    }
  }
}
