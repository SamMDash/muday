import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
// import removed: '../../data/models/attribute_models.dart'
import '../../providers/attribute_provider.dart';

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
  ConsumerState<AdvancedColorPicker> createState() =>
      _AdvancedColorPickerState();
}

class _AdvancedColorPickerState extends ConsumerState<AdvancedColorPicker> {
  // Always show custom color picker UI
  Color _customColor = Colors.red;
  final TextEditingController _colorNameController = TextEditingController();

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
  void dispose() {
    _colorNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(categoryAttributesProvider);
    final availableColors = ref.watch(categoryColorsProvider);
    // Get selected color objects
    final selectedColors =
        availableColors
            .where((c) => widget.selectedColorIds.contains(c.id))
            .toList();

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add Color',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            if (selectedColors.isNotEmpty)
              SizedBox(
                height: 56,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: selectedColors.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final color = selectedColors[index];
                    final colorValue =
                        color.hexCode != null
                            ? Color(
                              int.parse(
                                    color.hexCode!.substring(1),
                                    radix: 16,
                                  ) +
                                  0xFF000000,
                            )
                            : Colors.grey;
                    return Column(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: colorValue,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Theme.of(context).colorScheme.primary,
                                  width: 2,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 18,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          color.displayName,
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    );
                  },
                ),
              ),
            if (selectedColors.isNotEmpty) const SizedBox(height: 16),
            _buildCustomColorPicker(),
          ],
        ),
      ),
    );
  }

  // Removed unused _buildColorGrid

  // Removed unused _buildColorSwatch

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
                onPressed: () {
                  // Optionally clear input or reset color
                  _colorNameController.clear();
                  setState(() {
                    _customColor = Colors.red;
                  });
                },
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _addCustomColor,
                child: const Text('OK'),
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
      builder:
          (context) => AlertDialog(
            title: const Text('Pick a Color'),
            content: SingleChildScrollView(
              child: ColorPicker(
                pickerColor: _customColor,
                onColorChanged: (Color color) {
                  setState(() {
                    _customColor = color;
                  });
                },
                colorPickerWidth: 300,
                pickerAreaHeightPercent: 0.7,
                enableAlpha: false,
                displayThumbColor: true,
                paletteType: PaletteType.hueWheel,
                labelTypes: const [],
                pickerAreaBorderRadius: const BorderRadius.all(
                  Radius.circular(8),
                ),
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

  void _addCustomColor() async {
    if (_colorNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a color name')),
      );
      return;
    }

    final hexCode =
        '#${_customColor.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

    try {
      final attributeService = ref.read(attributeServiceProvider);
      final customColor = await attributeService.addCustomColor(
        _colorNameController.text.trim(),
        hexCode,
      );

      if (customColor != null) {
        // Refresh the attributes to include the new custom color
        await ref
            .read(categoryAttributesProvider.notifier)
            .loadCategoryAttributes(widget.category);

        // Add the new color to selection and update product attributes
        final newSelection = [...widget.selectedColorIds, customColor.id];
        widget.onSelectionChanged(newSelection);
        ref
            .read(productAttributesProvider.notifier)
            .updateSelectedColors(newSelection);

        // Reset the custom color picker
        setState(() {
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // Removed unused _hexToColor
}
