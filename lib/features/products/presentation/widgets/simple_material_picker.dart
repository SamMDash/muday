import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/attribute_models.dart';
import '../providers/attribute_provider.dart';

/// A simple material picker widget that shows materials from server
/// and allows single selection
class SimpleMaterialPicker extends ConsumerStatefulWidget {
  final Function(String? materialId)? onMaterialChanged;

  const SimpleMaterialPicker({
    super.key,
    this.onMaterialChanged,
  });

  @override
  ConsumerState<SimpleMaterialPicker> createState() => _SimpleMaterialPickerState();
}

class _SimpleMaterialPickerState extends ConsumerState<SimpleMaterialPicker> {
  String? _selectedMaterialId;

  @override
  Widget build(BuildContext context) {
    final materials = ref.watch(categoryMaterialsProvider);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Material',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            
            if (materials.isEmpty)
              const Center(
                child: Text(
                  'No materials available for this category',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else ...[
              // Material options
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: materials.map((material) => _buildMaterialChip(material)).toList(),
              ),
              
              // Selected material display
              if (_selectedMaterialId != null) ...[
                const SizedBox(height: 16),
                const Text(
                  'Selected Material',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                _buildSelectedMaterialCard(),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMaterialChip(AttributeValue material) {
    final isSelected = _selectedMaterialId == material.id;
    
    return FilterChip(
      label: Text(material.displayName),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedMaterialId = selected ? material.id : null;
        });
        
        // Update the provider
        ref.read(productAttributesProvider.notifier)
            .updateSelectedMaterials(_selectedMaterialId != null ? [_selectedMaterialId!] : []);
        
        // Notify parent widget
        if (widget.onMaterialChanged != null) {
          widget.onMaterialChanged!(_selectedMaterialId);
        }
      },
      selectedColor: Theme.of(context).primaryColor.withOpacity(0.2),
      checkmarkColor: Theme.of(context).primaryColor,
      side: BorderSide(
        color: isSelected 
          ? Theme.of(context).primaryColor 
          : Colors.grey.shade300,
      ),
    );
  }

  Widget _buildSelectedMaterialCard() {
    final materials = ref.watch(categoryMaterialsProvider);
    final selectedMaterial = materials.firstWhere(
      (material) => material.id == _selectedMaterialId,
      orElse: () => AttributeValue(
        id: 'unknown',
        value: 'unknown',
        displayName: 'Unknown Material',
        sortOrder: 0,
      ),
    );
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).primaryColor.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [          Icon(
            Icons.texture,
            color: Theme.of(context).primaryColor,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              selectedMaterial.displayName,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _selectedMaterialId = null;
              });
              
              // Update the provider
              ref.read(productAttributesProvider.notifier)
                  .updateSelectedMaterials([]);
              
              // Notify parent widget
              if (widget.onMaterialChanged != null) {
                widget.onMaterialChanged!(null);
              }
            },
            icon: Icon(
              Icons.close,
              color: Theme.of(context).primaryColor,
              size: 18,
            ),
            constraints: const BoxConstraints(
              minWidth: 32,
              minHeight: 32,
            ),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}
