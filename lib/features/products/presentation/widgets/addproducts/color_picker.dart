import 'package:zemen/core/utils/app_logger.dart';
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
    final attributesState = ref.watch(categoryAttributesProvider);
    final availableColors = ref.watch(categoryColorsProvider);
    final selectedColors =
        availableColors
            .where((c) => widget.selectedColorIds.contains(c.id))
            .toList();
    final isLoading = attributesState.isLoading;
    final hasError = attributesState.error != null;
    final showEmptyState = !isLoading && !hasError && availableColors.isEmpty;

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
            Container(
              padding: const EdgeInsets.all(AppDesignSystem.spaceSM),
              decoration: BoxDecoration(
                color: AppDesignSystem.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                border: Border.all(color: AppDesignSystem.primary),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 16,
                        color: AppDesignSystem.primary,
                      ),
                      const SizedBox(width: AppDesignSystem.spaceSM),
                      Text(
                        'Selected Colors:',
                        style: AppDesignSystem.labelMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppDesignSystem.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDesignSystem.spaceSM),
                  Wrap(
                    spacing: AppDesignSystem.spaceSM,
                    runSpacing: AppDesignSystem.spaceSM,
                    children:
                        selectedColors.map((color) {
                          final colorValue = _parseColor(color.hexCode);
                          return Chip(
                            avatar: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: colorValue,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppDesignSystem.outline,
                                  width: 1,
                                ),
                              ),
                            ),
                            label: Text(
                              color.displayName,
                              style: AppDesignSystem.bodySmall.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            onDeleted: () => _removeColor(color.id),
                            deleteIcon: const Icon(Icons.close, size: 16),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: AppDesignSystem.surface,
                          );
                        }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDesignSystem.spaceMD),
          ],
          if (isLoading) ...[
            Center(
              child: Padding(
                padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: AppDesignSystem.spaceSM),
                    Text(
                      'Loading colors...',
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDesignSystem.spaceMD),
          ] else if (hasError) ...[
            _buildErrorState(attributesState.error!),
            const SizedBox(height: AppDesignSystem.spaceMD),
          ] else if (showEmptyState) ...[
            _buildEmptyState(),
            const SizedBox(height: AppDesignSystem.spaceMD),
          ] else if (availableColors.isNotEmpty) ...[
            Divider(color: AppDesignSystem.outline),
            const SizedBox(height: AppDesignSystem.spaceSM),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Available Colors',
                  style: AppDesignSystem.labelMedium.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${availableColors.length} total',
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDesignSystem.spaceSM),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final columns =
                    width >= 640
                        ? 8
                        : width >= 420
                        ? 6
                        : 4;

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: AppDesignSystem.spaceSM,
                    mainAxisSpacing: AppDesignSystem.spaceSM,
                    childAspectRatio: 1,
                  ),
                  itemCount: availableColors.length,
                  itemBuilder: (context, index) {
                    final colorAttr = availableColors[index];
                    final color = _parseColor(colorAttr.hexCode);
                    final isSelected = widget.selectedColorIds.contains(
                      colorAttr.id,
                    );
                    return _ColorSwatch(
                      color: color,
                      name: colorAttr.displayName,
                      isSelected: isSelected,
                      onTap: () => _toggleColorSelection(colorAttr.id),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: AppDesignSystem.spaceMD),
          ],
          Wrap(
            spacing: AppDesignSystem.spaceSM,
            runSpacing: AppDesignSystem.spaceSM,
            children: [
              OutlinedButton.icon(
                onPressed: _showCustomColorDialog,
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text('Add Custom Color'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppDesignSystem.spaceSM,
                    horizontal: AppDesignSystem.spaceMD,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _showManageColorsDialog,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Manage Colors'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppDesignSystem.spaceSM,
                    horizontal: AppDesignSystem.spaceMD,
                  ),
                  foregroundColor: AppDesignSystem.error,
                  side: BorderSide(color: AppDesignSystem.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: AppDesignSystem.error.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline, color: AppDesignSystem.error),
          const SizedBox(height: AppDesignSystem.spaceSM),
          Text(
            'Could not load colors',
            style: AppDesignSystem.labelLarge.copyWith(
              color: AppDesignSystem.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDesignSystem.spaceXS),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceContainer,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: AppDesignSystem.outline),
      ),
      child: Column(
        children: [
          Icon(Icons.palette_outlined, color: AppDesignSystem.onSurfaceVariant),
          const SizedBox(height: AppDesignSystem.spaceSM),
          Text(
            'No colors available yet',
            style: AppDesignSystem.labelLarge.copyWith(
              color: AppDesignSystem.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDesignSystem.spaceXS),
          Text(
            'Add a custom color to continue.',
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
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
            title: const Text('Add Custom Color'),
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
                    autofocus: true,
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
                onPressed: () async {
                  if (nameController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Please enter a color name'),
                        backgroundColor: AppDesignSystem.error,
                      ),
                    );
                    return;
                  }

                  Navigator.pop(context);

                  final argbHex =
                      pickerColor
                          .toARGB32()
                          .toRadixString(16)
                          .padLeft(8, '0')
                          .toUpperCase();
                  final hexCode = '#${argbHex.substring(2)}';

                  // Show loading indicator
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Row(
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                            SizedBox(width: 12),
                            Text('Adding custom color...'),
                          ],
                        ),
                        duration: Duration(seconds: 3),
                      ),
                    );
                  }

                  await _addColor(nameController.text.trim(), hexCode);
                },
                child: const Text('Add'),
              ),
            ],
          ),
    );
  }

  void _showManageColorsDialog() {
    final availableColors = ref.read(categoryColorsProvider);
    final customColors =
        availableColors.where((c) => c.metadata?['isCustom'] == true).toList();

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.palette, color: AppDesignSystem.error),
                const SizedBox(width: 8),
                const Text('Manage Colors'),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (customColors.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppDesignSystem.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppDesignSystem.error),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: AppDesignSystem.error,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${customColors.length} custom color(s) found',
                              style: AppDesignSystem.bodySmall.copyWith(
                                color: AppDesignSystem.error,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _deleteAllCustomColors(context),
                            child: Text(
                              'Delete All',
                              style: TextStyle(color: AppDesignSystem.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Flexible(
                    child:
                        availableColors.isEmpty
                            ? const Padding(
                              padding: EdgeInsets.all(32.0),
                              child: Center(child: Text('No colors available')),
                            )
                            : ListView.builder(
                              shrinkWrap: true,
                              itemCount: availableColors.length,
                              itemBuilder: (context, index) {
                                final color = availableColors[index];
                                final colorValue = _parseColor(color.hexCode);
                                // Check if it's a custom color
                                final isCustom =
                                    color.metadata?['isCustom'] == true;

                                return ListTile(
                                  leading: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: colorValue,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppDesignSystem.outline,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  title: Text(color.displayName),
                                  subtitle: Text(
                                    color.hexCode ?? 'No hex code',
                                    style: AppDesignSystem.bodySmall,
                                  ),
                                  trailing:
                                      isCustom
                                          ? IconButton(
                                            icon: Icon(
                                              Icons.delete,
                                              color: AppDesignSystem.error,
                                            ),
                                            onPressed:
                                                () => _confirmDeleteColor(
                                                  context,
                                                  color.id,
                                                  color.displayName,
                                                ),
                                            tooltip: 'Delete custom color',
                                          )
                                          : Chip(
                                            label: Text(
                                              'System',
                                              style: AppDesignSystem.labelSmall,
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                );
                              },
                            ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  Future<void> _deleteAllCustomColors(BuildContext dialogContext) async {
    final availableColors = ref.read(categoryColorsProvider);
    final customColors =
        availableColors.where((c) => c.metadata?['isCustom'] == true).toList();

    if (customColors.isEmpty) {
      _showSnackBar('No custom colors to delete');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: dialogContext,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.warning, color: AppDesignSystem.error),
                const SizedBox(width: 8),
                const Text('Delete All Custom Colors?'),
              ],
            ),
            content: Text(
              'Are you sure you want to delete ALL ${customColors.length} custom color(s)?\n\nThis action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.error,
                ),
                child: const Text('Delete All'),
              ),
            ],
          ),
    );

    if (confirmed == true && mounted) {
      try {
        // Show loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Text('Deleting ${customColors.length} colors...'),
              ],
            ),
            duration: const Duration(seconds: 5),
          ),
        );

        final attributeService = ref.read(attributeServiceProvider);
        int deletedCount = 0;

        for (final color in customColors) {
          final success = await attributeService.removeCustomColor(color.id);
          if (success) {
            deletedCount++;
            // Remove from selection if it was selected
            if (widget.selectedColorIds.contains(color.id)) {
              final newSelection =
                  widget.selectedColorIds
                      .where((id) => id != color.id)
                      .toList();
              widget.onSelectionChanged(newSelection);
            }
            // Immediately remove from local state
            ref
                .read(categoryAttributesProvider.notifier)
                .removeColorFromState(color.id);
          }
        }

        if (mounted) {
          setState(() {});
          // Close manage dialog - dialogContext is captured from dialog parameter
          if (dialogContext.mounted) {
            Navigator.pop(dialogContext);
          }
          _showSnackBar('$deletedCount custom color(s) deleted successfully');
        }

        // Background sync with server
        ref
            .read(categoryAttributesProvider.notifier)
            .loadCategoryAttributes(widget.category, forceReload: true);
      } catch (e) {
        AppLogger.debug('Error deleting all custom colors: $e');
        _showSnackBar('Error deleting colors: ${e.toString()}', isError: true);
      }
    }
  }

  Future<void> _confirmDeleteColor(
    BuildContext context,
    String colorId,
    String colorName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Delete Color?'),
            content: Text(
              'Are you sure you want to delete "$colorName"?\n\nThis action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.error,
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
    );

    if (confirmed == true && mounted) {
      await _deleteColorFromServer(colorId, colorName);
    }
  }

  Future<void> _deleteColorFromServer(String colorId, String colorName) async {
    try {
      // Show loading
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                SizedBox(width: 12),
                Text('Deleting color...'),
              ],
            ),
            duration: Duration(seconds: 2),
          ),
        );
      }

      final attributeService = ref.read(attributeServiceProvider);
      final success = await attributeService.removeCustomColor(colorId);

      if (success) {
        // Remove from selection if it was selected
        if (widget.selectedColorIds.contains(colorId)) {
          final newSelection =
              widget.selectedColorIds.where((id) => id != colorId).toList();
          widget.onSelectionChanged(newSelection);
        }

        // Immediately remove from local state for instant UI update
        ref
            .read(categoryAttributesProvider.notifier)
            .removeColorFromState(colorId);

        if (mounted) {
          setState(() {});
          _showSnackBar('$colorName deleted successfully');

          // Close and reopen the manage dialog to show updated list
          Navigator.pop(context); // Close manage dialog
          await Future.delayed(const Duration(milliseconds: 100));
          _showManageColorsDialog(); // Reopen with refreshed data
        }

        // Background sync with server
        ref
            .read(categoryAttributesProvider.notifier)
            .loadCategoryAttributes(widget.category, forceReload: true);
      } else {
        _showSnackBar('Failed to delete color', isError: true);
      }
    } catch (e) {
      AppLogger.debug('Error deleting color: $e');
      _showSnackBar('Error deleting color: ${e.toString()}', isError: true);
    }
  }

  Color _parseColor(String? hexCode) {
    if (hexCode == null) return AppDesignSystem.onSurfaceVariant;
    try {
      return Color(int.parse(hexCode.substring(1), radix: 16) + 0xFF000000);
    } catch (e) {
      return AppDesignSystem.onSurfaceVariant;
    }
  }

  void _toggleColorSelection(String colorId) {
    final isCurrentlySelected = widget.selectedColorIds.contains(colorId);
    final List<String> newSelection;

    if (isCurrentlySelected) {
      // Remove from selection
      newSelection =
          widget.selectedColorIds.where((id) => id != colorId).toList();
    } else {
      // Add to selection
      newSelection = [...widget.selectedColorIds, colorId];
    }

    widget.onSelectionChanged(newSelection);
  }

  void _removeColor(String colorId) {
    final newSelection =
        widget.selectedColorIds.where((id) => id != colorId).toList();
    widget.onSelectionChanged(newSelection);
  }

  Future<void> _addColor(String name, String hexCode) async {
    try {
      AppLogger.debug('ColorPicker: Adding color - Name: $name, Hex: $hexCode');

      // Check if color already exists in the available colors
      final availableColors = ref.read(categoryColorsProvider);
      debugPrint(
        'ColorPicker: Current available colors: ${availableColors.length}',
      );

      // Try to find existing color by hex code first
      AttributeValue? existingColor;
      try {
        existingColor = availableColors.firstWhere(
          (c) => c.hexCode?.toLowerCase() == hexCode.toLowerCase(),
        );
        debugPrint(
          'ColorPicker: Found existing color: ${existingColor.displayName}',
        );
      } catch (e) {
        AppLogger.debug(
          'ColorPicker: Color does not exist yet, will create new',
        );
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
      AppLogger.debug('ColorPicker: Calling attributeService.addCustomColor');
      final attributeService = ref.read(attributeServiceProvider);
      final customColor = await attributeService.addCustomColor(name, hexCode);

      if (customColor != null) {
        debugPrint(
          'ColorPicker: Custom color added successfully: ${customColor.id}',
        );

        // Immediately add to local state for instant UI update
        ref
            .read(categoryAttributesProvider.notifier)
            .addColorToState(customColor);

        // Force a rebuild to show the new color
        if (mounted) {
          setState(() {});
        }

        // Select the newly added color
        final newSelection = [...widget.selectedColorIds, customColor.id];
        debugPrint(
          'ColorPicker: Selecting new color. New selection: $newSelection',
        );
        widget.onSelectionChanged(newSelection);

        _showSnackBar('$name color added and selected');

        // Background sync with server (don't await to keep UI responsive)
        ref
            .read(categoryAttributesProvider.notifier)
            .loadCategoryAttributes(widget.category, forceReload: true);
      } else {
        debugPrint(
          'ColorPicker: Failed to add custom color - service returned null',
        );
        _showSnackBar(
          'Unable to save custom color right now. Please try again.',
          isError: true,
        );
      }
    } catch (e, stackTrace) {
      AppLogger.debug('ColorPicker Error adding color: $e');
      AppLogger.debug('Stack trace: $stackTrace');

      final message = e.toString();
      if (message.contains('AUTH_REQUIRED')) {
        _showSnackBar(
          'Your session is active but this request was rejected. Please re-login once and try again.',
          isError: true,
        );
        return;
      }

      _showSnackBar('Unable to add color: ${e.toString()}', isError: true);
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
