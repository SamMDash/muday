import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/attribute_models.dart';
import '../providers/attribute_provider.dart';

/// Provider for the currently selected sizes (multiple selection)
final selectedSizesProvider = StateProvider<List<AttributeValue>>((ref) => []);

/// A simple size picker widget that shows standard sizes from server
class SimpleSizePicker extends ConsumerStatefulWidget {
  final Function(List<String> sizeIds)? onSizesChanged;

  const SimpleSizePicker({
    super.key,
    this.onSizesChanged,
  });

  @override
  ConsumerState<SimpleSizePicker> createState() => _SimpleSizePickerState();
}

class _SimpleSizePickerState extends ConsumerState<SimpleSizePicker> {
  @override
  Widget build(BuildContext context) {
    final standardSizes = ref.watch(categorySizesProvider);
    final selectedSizes = ref.watch(selectedSizesProvider);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sizes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            
            if (standardSizes.isEmpty)
              const Center(
                child: CircularProgressIndicator(),
              )
            else ...[
              // Standard sizes section
              const Text(
                'Available Sizes',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              _buildSizeGrid(standardSizes, selectedSizes),
            ],
            
            // Selected sizes display
            if (selectedSizes.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Selected Sizes',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: selectedSizes.map((size) => _buildSelectedSizeChip(size)).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSizeGrid(List<AttributeValue> sizes, List<AttributeValue> selectedSizes) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: sizes.map((size) => _buildSizeItem(size, selectedSizes)).toList(),
    );
  }

  Widget _buildSizeItem(AttributeValue size, List<AttributeValue> selectedSizes) {
    final isSelected = selectedSizes.any((selected) => selected.id == size.id);
    
    return GestureDetector(
      onTap: () => _toggleSizeSelection(size),
      child: Container(
        width: 60,
        height: 40,
        decoration: BoxDecoration(
          color: isSelected 
            ? Theme.of(context).primaryColor 
            : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected 
              ? Theme.of(context).primaryColor 
              : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: Theme.of(context).primaryColor.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
          ],
        ),        child: Center(
          child: Text(
            size.displayName,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.black87,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedSizeChip(AttributeValue size) {
    return Chip(
      label: Text(size.displayName),
      onDeleted: () => _toggleSizeSelection(size),
      deleteIcon: const Icon(Icons.close, size: 18),
    );
  }

  void _toggleSizeSelection(AttributeValue size) {
    final currentSelection = ref.read(selectedSizesProvider);
    final isSelected = currentSelection.any((selected) => selected.id == size.id);
    
    List<AttributeValue> newSelection;
    if (isSelected) {
      newSelection = currentSelection.where((selected) => selected.id != size.id).toList();
    } else {
      newSelection = [...currentSelection, size];
    }
    
    ref.read(selectedSizesProvider.notifier).state = newSelection;
    
    // Notify parent widget
    if (widget.onSizesChanged != null) {
      final sizeIds = newSelection.map((size) => size.id).toList();
      widget.onSizesChanged!(sizeIds);
    }
  }
}
