import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../../data/models/attribute_models.dart';
import '../providers/attribute_provider.dart';

/// Advanced color picker widget with visual swatches and custom color support
class AdvancedColorPicker extends ConsumerStatefulWidget {
  final String category;
  final List<String> selectedColorIds;
  final ValueChanged<List<String>> onSelectionChanged;
  final bool allowMultipleSelection;
  final bool allowCustomColors;

  const AdvancedColorPicker({
    super.key,
    required this.category,
    required this.selectedColorIds,
    required this.onSelectionChanged,
    this.allowMultipleSelection = true,
    this.allowCustomColors = true,
  });

  @override
  ConsumerState<AdvancedColorPicker> createState() => _AdvancedColorPickerState();
}

class _AdvancedColorPickerState extends ConsumerState<AdvancedColorPicker> {
  bool _showCustomColorPicker = false;
  Color _customColor = Colors.red;
  final TextEditingController _colorNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Load attributes for the category when widget initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(categoryAttributesProvider.notifier).loadCategoryAttributes(widget.category);
    });
  }

  @override
  void dispose() {
    _colorNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoryAttributes = ref.watch(categoryAttributesProvider);
    final availableColors = ref.watch(categoryColorsProvider);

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
                  'Colors',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (widget.allowCustomColors)
                  TextButton.icon(
                    onPressed: () => setState(() => _showCustomColorPicker = true),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Custom'),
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
                      'Failed to load colors',
                      style: TextStyle(color: Colors.red[700]),
                    ),
                  ],
                ),
              )
            else if (availableColors.isEmpty)
              const Center(
                child: Text('No colors available for this category'),
              )
            else ...[
              // Color grid
              _buildColorGrid(availableColors),
              
              // Custom color picker
              if (_showCustomColorPicker) ...[
                const SizedBox(height: 16),
                _buildCustomColorPicker(),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildColorGrid(List<AttributeValue> colors) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 6,
        childAspectRatio: 1,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: colors.length,
      itemBuilder: (context, index) {
        final color = colors[index];
        final isSelected = widget.selectedColorIds.contains(color.id);
        
        return _buildColorSwatch(color, isSelected);
      },
    );
  }

  Widget _buildColorSwatch(AttributeValue colorAttribute, bool isSelected) {
    final hexCode = colorAttribute.hexCode ?? '#000000';
    final color = _hexToColor(hexCode);

    return GestureDetector(
      onTap: () => _onColorTap(colorAttribute.id),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected 
                ? Theme.of(context).primaryColor 
                : Colors.grey[300]!,
            width: isSelected ? 3 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: isSelected
            ? const Icon(
                Icons.check,
                color: Colors.white,
                size: 20,
              )
            : null,
      ),
    );
  }

  Widget _buildCustomColorPicker() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Add Custom Color',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          
          // Color preview and picker
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _customColor,
                  border: Border.all(color: Colors.grey[400]!),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _showColorPickerDialog,
                  child: const Text('Pick Color'),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Color name input
          TextField(
            controller: _colorNameController,
            decoration: const InputDecoration(
              labelText: 'Color Name',
              hintText: 'e.g., Sunset Orange',
              border: OutlineInputBorder(),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => setState(() => _showCustomColorPicker = false),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _addCustomColor,
                child: const Text('Add Color'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showColorPickerDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pick a Color'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: _customColor,
            onColorChanged: (Color color) {
              setState(() => _customColor = color);
            },
            colorPickerWidth: 300,
            pickerAreaHeightPercent: 0.7,
            enableAlpha: false,
            displayThumbColor: true,
            paletteType: PaletteType.hueWheel,
            labelTypes: const [],
            pickerAreaBorderRadius: const BorderRadius.all(Radius.circular(8)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Select'),
          ),
        ],
      ),
    );
  }

  void _onColorTap(String colorId) {
    List<String> newSelection = [...widget.selectedColorIds];

    if (widget.allowMultipleSelection) {
      if (newSelection.contains(colorId)) {
        newSelection.remove(colorId);
      } else {
        newSelection.add(colorId);
      }
    } else {
      newSelection = [colorId];
    }

    widget.onSelectionChanged(newSelection);
  }

  void _addCustomColor() async {
    if (_colorNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a color name')),
      );
      return;
    }

    final hexCode = '#${_customColor.value.toRadixString(16).substring(2).toUpperCase()}';
    
    try {
      final attributeService = ref.read(attributeServiceProvider);
      final customColor = await attributeService.addCustomColor(
        _colorNameController.text.trim(),
        hexCode,
      );

      if (customColor != null) {
        // Refresh the attributes to include the new custom color
        await ref.read(categoryAttributesProvider.notifier)
            .loadCategoryAttributes(widget.category);
        
        // Add the new color to selection
        final newSelection = [...widget.selectedColorIds, customColor.id];
        widget.onSelectionChanged(newSelection);

        // Reset the custom color picker
        setState(() {
          _showCustomColorPicker = false;
          _colorNameController.clear();
          _customColor = Colors.red;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Custom color added successfully')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to add custom color')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Color _hexToColor(String hexCode) {
    try {
      return Color(int.parse(hexCode.substring(1), radix: 16) + 0xFF000000);
    } catch (e) {
      return Colors.grey;
    }
  }
}
