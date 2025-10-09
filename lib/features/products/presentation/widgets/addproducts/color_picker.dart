import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart'
    as flutter_colorpicker;
import '../../../../../core/design/app_design_system.dart';
import '../../providers/attribute_provider.dart';
import '../../../data/models/attribute_models.dart';

/// Simplified color picker widget
class ColorPicker extends ConsumerStatefulWidget {
  final String category;
  final List<String> selectedColorIds;
  final ValueChanged<List<String>> onSelectionChanged;

  const ColorPicker({
    super.key,
    required this.category,
    required this.selectedColorIds,
    required this.onSelectionChanged,
  });

  @override
  ConsumerState<ColorPicker> createState() => _ColorPickerState();
}

class _ColorPickerState extends ConsumerState<ColorPicker> {
  static const _colorPalette = [
    {'name': 'Black', 'hex': '#000000'},
    {'name': 'White', 'hex': '#FFFFFF'},
    {'name': 'Red', 'hex': '#F44336'},
    {'name': 'Blue', 'hex': '#2196F3'},
    {'name': 'Green', 'hex': '#4CAF50'},
    {'name': 'Yellow', 'hex': '#FFEB3B'},
    {'name': 'Orange', 'hex': '#FF9800'},
    {'name': 'Purple', 'hex': '#9C27B0'},
    {'name': 'Pink', 'hex': '#E91E63'},
    {'name': 'Brown', 'hex': '#795548'},
    {'name': 'Grey', 'hex': '#9E9E9E'},
    {'name': 'Navy', 'hex': '#000080'},
  ];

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
    ref.watch(categoryAttributesProvider);
    final availableColors = ref.watch(categoryColorsProvider);
    final selectedColors =
        availableColors
            .where((c) => widget.selectedColorIds.contains(c.id))
            .toList();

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
          Row(
            children: [
              Icon(
                Icons.palette_outlined,
                color: AppDesignSystem.primary,
                size: 20,
              ),
              const SizedBox(width: AppDesignSystem.spaceSM),
              Text(
                'Colors',
                style: AppDesignSystem.titleSmall.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (selectedColors.isNotEmpty) ...[
                const SizedBox(width: AppDesignSystem.spaceSM),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceSM,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.primary,
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusFull,
                    ),
                  ),
                  child: Text(
                    '${selectedColors.length}',
                    style: AppDesignSystem.labelSmall.copyWith(
                      color: AppDesignSystem.onPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          if (selectedColors.isNotEmpty) ...[
            Wrap(
              spacing: AppDesignSystem.spaceSM,
              runSpacing: AppDesignSystem.spaceSM,
              children:
                  selectedColors.map((color) {
                    final colorValue = _parseColor(color.hexCode);
                    return Chip(
                      avatar: CircleAvatar(
                        backgroundColor: colorValue,
                        radius: 10,
                      ),
                      label: Text(
                        color.displayName,
                        style: AppDesignSystem.bodySmall,
                      ),
                      onDeleted: () => _removeColor(color.id),
                      deleteIcon: const Icon(Icons.close, size: 16),
                      visualDensity: VisualDensity.compact,
                    );
                  }).toList(),
            ),
            const SizedBox(height: AppDesignSystem.spaceMD),
          ],
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6,
              crossAxisSpacing: AppDesignSystem.spaceSM,
              mainAxisSpacing: AppDesignSystem.spaceSM,
              childAspectRatio: 1,
            ),
            itemCount: _colorPalette.length,
            itemBuilder: (context, index) {
              final colorData = _colorPalette[index];
              final color = _parseColor(colorData['hex']!);
              final isSelected = _isColorSelected(colorData['hex']!);
              return _ColorSwatch(
                color: color,
                name: colorData['name']!,
                isSelected: isSelected,
                onTap: () => _addColor(colorData['name']!, colorData['hex']!),
              );
            },
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _showCustomColorDialog,
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: const Text('Add Custom Color'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  vertical: AppDesignSystem.spaceSM,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCustomColorDialog() {
    Color pickerColor = Colors.red;
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Custom Color'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  flutter_colorpicker.ColorPicker(
                    pickerColor: pickerColor,
                    onColorChanged: (color) => pickerColor = color,
                    colorPickerWidth: 300,
                    pickerAreaHeightPercent: 0.7,
                    enableAlpha: false,
                    displayThumbColor: true,
                    paletteType: flutter_colorpicker.PaletteType.hueWheel,
                    labelTypes: const [],
                  ),
                  const SizedBox(height: AppDesignSystem.spaceMD),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Color Name',
                      hintText: 'e.g., Sunset Orange',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (nameController.text.trim().isEmpty) {
                    _showSnackBar('Please enter a color name', isError: true);
                    return;
                  }
                  final hexCode =
                      '#${pickerColor.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
                  _addColor(nameController.text.trim(), hexCode);
                  Navigator.pop(context);
                },
                child: const Text('Add'),
              ),
            ],
          ),
    );
  }

  Color _parseColor(String? hexCode) {
    if (hexCode == null) return AppDesignSystem.onSurfaceVariant;
    try {
      return Color(int.parse(hexCode.substring(1), radix: 16) + 0xFF000000);
    } catch (e) {
      return AppDesignSystem.onSurfaceVariant;
    }
  }

  bool _isColorSelected(String hexCode) {
    final availableColors = ref.read(categoryColorsProvider);
    return availableColors.any(
      (c) => c.hexCode == hexCode && widget.selectedColorIds.contains(c.id),
    );
  }

  void _removeColor(String colorId) {
    final newSelection =
        widget.selectedColorIds.where((id) => id != colorId).toList();
    widget.onSelectionChanged(newSelection);
  }

  Future<void> _addColor(String name, String hexCode) async {
    try {
      // Check if color already exists in the available colors
      final availableColors = ref.read(categoryColorsProvider);

      // Try to find existing color by hex code first
      AttributeValue? existingColor;
      try {
        existingColor = availableColors.firstWhere(
          (c) => c.hexCode?.toLowerCase() == hexCode.toLowerCase(),
        );
      } catch (e) {
        // Color doesn't exist, which is fine
      }

      // If color exists, just select it instead of creating duplicate
      if (existingColor != null) {
        if (!widget.selectedColorIds.contains(existingColor.id)) {
          final newSelection = [...widget.selectedColorIds, existingColor.id];
          widget.onSelectionChanged(newSelection);
          _showSnackBar('${existingColor.displayName} color selected');
        } else {
          _showSnackBar('Color already selected');
        }
        return;
      }

      // Color doesn't exist, try to add as custom color
      final attributeService = ref.read(attributeServiceProvider);
      final customColor = await attributeService.addCustomColor(name, hexCode);

      if (customColor != null) {
        await ref
            .read(categoryAttributesProvider.notifier)
            .loadCategoryAttributes(widget.category);
        final newSelection = [...widget.selectedColorIds, customColor.id];
        widget.onSelectionChanged(newSelection);
        _showSnackBar('$name color added successfully');
      } else {
        _showSnackBar('Failed to add color', isError: true);
      }
    } catch (e) {
      _showSnackBar('Unable to add color', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? AppDesignSystem.error : AppDesignSystem.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  final Color color;
  final String name;
  final bool isSelected;
  final VoidCallback onTap;

  const _ColorSwatch({
    required this.color,
    required this.name,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: name,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            border: Border.all(
              color:
                  isSelected
                      ? AppDesignSystem.primary
                      : AppDesignSystem.outline,
              width: isSelected ? 2.5 : 1,
            ),
            boxShadow:
                isSelected
                    ? [
                      BoxShadow(
                        color: AppDesignSystem.primary.withValues(alpha: 0.3),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ]
                    : null,
          ),
          child:
              isSelected
                  ? Icon(
                    Icons.check_rounded,
                    color: _getContrastColor(color),
                    size: 18,
                  )
                  : null,
        ),
      ),
    );
  }

  Color _getContrastColor(Color color) {
    final red = (color.r * 255.0).round() & 0xff;
    final green = (color.g * 255.0).round() & 0xff;
    final blue = (color.b * 255.0).round() & 0xff;
    final luminance = (0.299 * red + 0.587 * green + 0.114 * blue) / 255;
    return luminance > 0.5 ? Colors.black : Colors.white;
  }
}
