import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../providers/attribute_provider.dart';

/// Modern color picker widget with visual swatches and custom color support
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
      padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: AppDesignSystem.spaceMD),
          if (selectedColors.isNotEmpty) ...[
            _buildSelectedColors(selectedColors),
            const SizedBox(height: AppDesignSystem.spaceMD),
          ],
          _buildPredefinedColors(),
          const SizedBox(height: AppDesignSystem.spaceMD),
          _buildCustomColorSection(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Icon(Icons.palette_outlined, color: AppDesignSystem.primary, size: 24),
        const SizedBox(width: AppDesignSystem.spaceSM),
        Text(
          'Colors',
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppDesignSystem.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedColors(List selectedColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Selected Colors',
          style: AppDesignSystem.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppDesignSystem.spaceSM),
        Wrap(
          spacing: AppDesignSystem.spaceSM,
          runSpacing: AppDesignSystem.spaceSM,
          children:
              selectedColors
                  .map((color) => _buildSelectedColorChip(color))
                  .toList(),
        ),
      ],
    );
  }

  Widget _buildSelectedColorChip(color) {
    final colorValue =
        color.hexCode != null
            ? Color(
              int.parse(color.hexCode!.substring(1), radix: 16) + 0xFF000000,
            )
            : AppDesignSystem.onSurfaceVariant;

    return Material(
      borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDesignSystem.spaceMD,
          vertical: AppDesignSystem.spaceSM,
        ),
        decoration: BoxDecoration(
          color: AppDesignSystem.surfaceContainer,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
          border: Border.all(color: AppDesignSystem.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: colorValue,
                shape: BoxShape.circle,
                border: Border.all(color: AppDesignSystem.outline),
              ),
            ),
            const SizedBox(width: AppDesignSystem.spaceSM),
            Text(
              color.displayName,
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w500,
                color: AppDesignSystem.onSurface,
              ),
            ),
            const SizedBox(width: AppDesignSystem.spaceSM),
            InkWell(
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
              onTap: () => _removeColor(color.id),
              child: Icon(
                Icons.close_rounded,
                size: 16,
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPredefinedColors() {
    const predefinedColors = [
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Selection',
          style: AppDesignSystem.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppDesignSystem.spaceSM),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 6,
            crossAxisSpacing: AppDesignSystem.spaceSM,
            mainAxisSpacing: AppDesignSystem.spaceSM,
            childAspectRatio: 1,
          ),
          itemCount: predefinedColors.length,
          itemBuilder: (context, index) {
            final colorData = predefinedColors[index];
            final color = Color(
              int.parse(colorData['hex']!.substring(1), radix: 16) + 0xFF000000,
            );
            final isSelected = _isColorSelected(colorData['hex']!);

            return Material(
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                onTap:
                    () => _addPredefinedColor(
                      colorData['name']!,
                      colorData['hex']!,
                    ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusMD,
                    ),
                    border: Border.all(
                      color:
                          isSelected
                              ? AppDesignSystem.primary
                              : AppDesignSystem.outline,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child:
                      isSelected
                          ? Icon(
                            Icons.check_rounded,
                            color: _getContrastColor(color),
                            size: 20,
                          )
                          : null,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCustomColorSection() {
    return Container(
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceContainer,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        border: Border.all(color: AppDesignSystem.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.color_lens_outlined,
                color: AppDesignSystem.onSurfaceVariant,
                size: 20,
              ),
              const SizedBox(width: AppDesignSystem.spaceSM),
              Text(
                'Custom Color',
                style: AppDesignSystem.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppDesignSystem.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          Row(
            children: [
              Material(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                  onTap: _showColorPickerDialog,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: _customColor,
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusMD,
                      ),
                      border: Border.all(color: AppDesignSystem.outline),
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      color: _getContrastColor(_customColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppDesignSystem.spaceMD),
              Expanded(
                child: Column(
                  children: [
                    TextField(
                      controller: _colorNameController,
                      decoration: InputDecoration(
                        labelText: 'Color Name',
                        hintText: 'e.g., Sunset Orange',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppDesignSystem.radiusMD,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.spaceMD,
                          vertical: AppDesignSystem.spaceSM,
                        ),
                      ),
                      style: AppDesignSystem.bodyMedium,
                    ),
                    const SizedBox(height: AppDesignSystem.spaceSM),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _resetCustomColor,
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppDesignSystem.radiusMD,
                                ),
                              ),
                            ),
                            child: Text(
                              'Reset',
                              style: AppDesignSystem.bodyMedium.copyWith(
                                color: AppDesignSystem.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppDesignSystem.spaceSM),
                        Expanded(
                          child: FilledButton(
                            onPressed: _addCustomColor,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppDesignSystem.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppDesignSystem.radiusMD,
                                ),
                              ),
                            ),
                            child: Text(
                              'Add Color',
                              style: AppDesignSystem.bodyMedium.copyWith(
                                color: AppDesignSystem.onPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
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
          (context) => Dialog(
            backgroundColor: AppDesignSystem.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusXL),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400, maxHeight: 600),
              padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildColorDialogHeader(),
                  const SizedBox(height: AppDesignSystem.spaceMD),
                  Flexible(
                    child: SingleChildScrollView(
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
                        pickerAreaBorderRadius: BorderRadius.circular(
                          AppDesignSystem.radiusLG,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDesignSystem.spaceLG),
                  _buildColorDialogActions(),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildColorDialogHeader() {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _customColor,
            shape: BoxShape.circle,
            border: Border.all(color: AppDesignSystem.outline),
          ),
        ),
        const SizedBox(width: AppDesignSystem.spaceMD),
        Expanded(
          child: Text(
            'Pick a Color',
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

  Widget _buildColorDialogActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
              ),
              padding: const EdgeInsets.symmetric(
                vertical: AppDesignSystem.spaceMD,
              ),
            ),
            child: Text(
              'Cancel',
              style: AppDesignSystem.bodyLarge.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppDesignSystem.spaceMD),
        Expanded(
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: AppDesignSystem.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
              ),
              padding: const EdgeInsets.symmetric(
                vertical: AppDesignSystem.spaceMD,
              ),
            ),
            child: Text(
              'Select',
              style: AppDesignSystem.bodyLarge.copyWith(
                color: AppDesignSystem.onPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _removeColor(String colorId) {
    final newSelection =
        widget.selectedColorIds.where((id) => id != colorId).toList();
    widget.onSelectionChanged(newSelection);
  }

  bool _isColorSelected(String hexCode) {
    final availableColors = ref.read(categoryColorsProvider);
    return availableColors
        .where(
          (c) => c.hexCode == hexCode && widget.selectedColorIds.contains(c.id),
        )
        .isNotEmpty;
  }

  void _addPredefinedColor(String name, String hexCode) async {
    try {
      final attributeService = ref.read(attributeServiceProvider);
      final customColor = await attributeService.addCustomColor(name, hexCode);

      if (customColor != null) {
        await ref
            .read(categoryAttributesProvider.notifier)
            .loadCategoryAttributes(widget.category);

        final newSelection = [...widget.selectedColorIds, customColor.id];
        widget.onSelectionChanged(newSelection);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$name color added successfully'),
              backgroundColor: AppDesignSystem.success,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding color: $e'),
            backgroundColor: AppDesignSystem.error,
          ),
        );
      }
    }
  }

  void _resetCustomColor() {
    _colorNameController.clear();
    setState(() {
      _customColor = Colors.red;
    });
  }

  Color _getContrastColor(Color color) {
    // Calculate the relative luminance
    final luminance =
        (0.299 * color.red + 0.587 * color.green + 0.114 * color.blue) / 255;
    return luminance > 0.5 ? Colors.black : Colors.white;
  }

  void _addCustomColor() async {
    if (_colorNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter a color name'),
          backgroundColor: AppDesignSystem.warning,
        ),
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
        await ref
            .read(categoryAttributesProvider.notifier)
            .loadCategoryAttributes(widget.category);

        final newSelection = [...widget.selectedColorIds, customColor.id];
        widget.onSelectionChanged(newSelection);

        _resetCustomColor();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Custom color added successfully'),
              backgroundColor: AppDesignSystem.success,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Failed to add custom color'),
              backgroundColor: AppDesignSystem.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppDesignSystem.error,
          ),
        );
      }
    }
  }
}
