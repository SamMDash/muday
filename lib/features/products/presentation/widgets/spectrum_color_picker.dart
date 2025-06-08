import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/attribute_models.dart';
import '../providers/attribute_provider.dart';

/// Provider for the currently selected colors (multiple selection)
final selectedColorsProvider = StateProvider<List<AttributeValue>>((ref) => []);

/// Provider for custom colors added by user
final customColorsProvider = StateProvider<List<AttributeValue>>((ref) => []);

/// A full-spectrum color picker widget that shows standard colors from server
/// and allows users to select custom colors using a color wheel
class SpectrumColorPicker extends ConsumerStatefulWidget {
  final Function(List<String> colorIds)? onColorsChanged;

  const SpectrumColorPicker({
    super.key,
    this.onColorsChanged,
  });

  @override
  ConsumerState<SpectrumColorPicker> createState() => _SpectrumColorPickerState();
}

class _SpectrumColorPickerState extends ConsumerState<SpectrumColorPicker> {
  @override
  Widget build(BuildContext context) {
    final standardColors = ref.watch(categoryColorsProvider);
    final customColors = ref.watch(customColorsProvider);
    final selectedColors = ref.watch(selectedColorsProvider);
    
    // Combine standard and custom colors
    final allColors = [...standardColors, ...customColors];
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Colors',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            
            if (allColors.isEmpty)
              const Center(
                child: CircularProgressIndicator(),
              )
            else ...[
              // Standard colors section
              if (standardColors.isNotEmpty) ...[
                const Text(
                  'Standard Colors',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                _buildColorGrid(standardColors, selectedColors),
                const SizedBox(height: 16),
              ],
              
              // Custom colors section
              if (customColors.isNotEmpty) ...[
                const Text(
                  'Custom Colors',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                _buildColorGrid(customColors, selectedColors),
                const SizedBox(height: 16),
              ],
              
              // Add custom color button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _showCustomColorPicker,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Custom Color'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    side: BorderSide(
                      color: Theme.of(context).primaryColor.withOpacity(0.5),
                      style: BorderStyle.solid,
                    ),
                  ),
                ),
              ),
            ],
            
            // Selected colors display
            if (selectedColors.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Selected Colors',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: selectedColors.map((color) => _buildSelectedColorChip(color)).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildColorGrid(List<AttributeValue> colors, List<AttributeValue> selectedColors) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: colors.map((color) => _buildColorItem(color, selectedColors)).toList(),
    );
  }

  Widget _buildColorItem(AttributeValue color, List<AttributeValue> selectedColors) {
    final isSelected = selectedColors.any((selected) => selected.id == color.id);
    final colorValue = _parseColor(color.hexCode ?? color.value);
    
    return GestureDetector(
      onTap: () => _toggleColorSelection(color),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: colorValue,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected 
              ? Theme.of(context).primaryColor 
              : Colors.grey.shade300,
            width: isSelected ? 3 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: Theme.of(context).primaryColor.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: isSelected
          ? Icon(
              Icons.check,
              color: _getContrastingColor(colorValue),
              size: 24,
            )
          : null,
      ),
    );
  }

  Widget _buildSelectedColorChip(AttributeValue color) {
    final colorValue = _parseColor(color.hexCode ?? color.value);
    
    return Chip(
      avatar: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: colorValue,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.shade300),
        ),
      ),
      label: Text(color.displayName),
      onDeleted: () => _toggleColorSelection(color),
      deleteIcon: const Icon(Icons.close, size: 18),
    );
  }

  Color _parseColor(String? colorValue) {
    if (colorValue == null) return Colors.grey;
    
    try {
      // Handle hex color codes
      if (colorValue.startsWith('#')) {
        return Color(int.parse(colorValue.substring(1), radix: 16) + 0xFF000000);
      }
      // Handle color names (basic colors)
      switch (colorValue.toLowerCase()) {
        case 'red':
          return Colors.red;
        case 'blue':
          return Colors.blue;
        case 'green':
          return Colors.green;
        case 'yellow':
          return Colors.yellow;
        case 'purple':
          return Colors.purple;
        case 'orange':
          return Colors.orange;
        case 'pink':
          return Colors.pink;
        case 'black':
          return Colors.black;
        case 'white':
          return Colors.white;
        case 'grey':
        case 'gray':
          return Colors.grey;
        default:
          return Colors.grey;
      }
    } catch (e) {
      return Colors.grey;
    }
  }

  Color _getContrastingColor(Color color) {
    // Calculate relative luminance
    final luminance = (0.299 * color.red + 0.587 * color.green + 0.114 * color.blue) / 255;
    return luminance > 0.5 ? Colors.black : Colors.white;
  }

  void _toggleColorSelection(AttributeValue color) {
    final currentSelection = ref.read(selectedColorsProvider);
    final isSelected = currentSelection.any((selected) => selected.id == color.id);
    
    List<AttributeValue> newSelection;
    if (isSelected) {
      newSelection = currentSelection.where((selected) => selected.id != color.id).toList();
    } else {
      newSelection = [...currentSelection, color];
    }
    
    ref.read(selectedColorsProvider.notifier).state = newSelection;
    
    // Notify parent widget
    if (widget.onColorsChanged != null) {
      final colorIds = newSelection.map((color) => color.id).toList();
      widget.onColorsChanged!(colorIds);
    }
  }

  void _showCustomColorPicker() {
    Color selectedColor = Colors.red;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pick Custom Color'),
        content: SizedBox(
          width: 300,
          child: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: selectedColor,
              onColorChanged: (Color color) {
                selectedColor = color;
              },
              colorPickerWidth: 300,
              pickerAreaHeightPercent: 0.7,
              enableAlpha: false,
              displayThumbColor: true,
              paletteType: PaletteType.hueWheel,
              labelTypes: const [ColorLabelType.hsl, ColorLabelType.rgb],
              pickerAreaBorderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _addCustomColor(selectedColor);
              Navigator.of(context).pop();
            },
            child: const Text('Add Color'),
          ),
        ],
      ),
    );
  }
  void _addCustomColor(Color color) async {
    final hexColor = _colorToHex(color);
    final customColorName = 'Custom $hexColor';
    
    try {
      // Try to add the custom color via the service
      final attributeService = ref.read(attributeServiceProvider);
      final customColor = await attributeService.addCustomColor(customColorName, hexColor);
      
      if (customColor != null) {
        // Add to custom colors
        final currentCustomColors = ref.read(customColorsProvider);
        ref.read(customColorsProvider.notifier).state = [...currentCustomColors, customColor];
        
        // Auto-select the new custom color
        _toggleColorSelection(customColor);
        
        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Custom color "$customColorName" added successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      // Fallback: create a local custom color
      final customColor = AttributeValue(
        id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
        value: hexColor,
        displayName: customColorName,
        hexCode: hexColor,
        sortOrder: 999,
      );
      
      // Add to custom colors
      final currentCustomColors = ref.read(customColorsProvider);
      ref.read(customColorsProvider.notifier).state = [...currentCustomColors, customColor];
      
      // Auto-select the new custom color
      _toggleColorSelection(customColor);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Custom color "$customColorName" added locally'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  String _colorToHex(Color color) {
    final int argb = color.value;
    return '#${argb.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
  }
}
