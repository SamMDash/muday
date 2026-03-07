import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/presentation/widgets/color_picker.dart';

/// Enhanced color selector widget for variant creation with improved UX
/// 
/// Features:
/// - Grid-based color display with visual feedback
/// - Single selection mode with clear indication
/// - Color preview and name display
/// - Smooth selection transitions
class EnhancedColorSelector extends ConsumerStatefulWidget {
  /// The currently selected color ID (null if none selected)
  final String? selectedColorId;

  /// Callback when color selection changes
  final ValueChanged<String?> onColorChanged;

  /// Title for the color selector
  final String title;

  /// Whether the color selection is required
  final bool required;

  /// Helper text to display under the title
  final String? helperText;

  /// Color category to display ('all' for all colors)
  final String category;

  const EnhancedColorSelector({
    required this.onColorChanged,
    this.selectedColorId,
    this.title = 'Select Color',
    this.required = true,
    this.helperText,
    this.category = 'all',
  });

  @override
  ConsumerState<EnhancedColorSelector> createState() =>
      _EnhancedColorSelectorState();
}

class _EnhancedColorSelectorState extends ConsumerState<EnhancedColorSelector> {
  bool _hasInteracted = false;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with title and selection status
        Row(
          children: [
            Icon(
              Icons.palette_outlined,
              color: AppDesignSystem.primary,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: widget.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (widget.required)
                          TextSpan(
                            text: ' *',
                            style: TextStyle(
                              color: AppDesignSystem.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (widget.helperText != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        widget.helperText!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (widget.selectedColorId != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppDesignSystem.successContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_outlined,
                      size: 14,
                      color: AppDesignSystem.success,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Selected',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppDesignSystem.success,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Color picker component (wrapped ColorPicker from existing widget)
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: _hasInteracted && widget.selectedColorId == null
                  ? AppDesignSystem.error
                  : Colors.grey[200]!,
              width: _hasInteracted && widget.selectedColorId == null ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(12),
          child: ColorPicker(
            category: widget.category,
            selectedColorIds: widget.selectedColorId != null
                ? [widget.selectedColorId!]
                : [],
            onSelectionChanged: (selectedIds) {
              _hasInteracted = true;
              widget.onColorChanged(
                selectedIds.isNotEmpty ? selectedIds.last : null,
              );
            },
          ),
        ),

        // Error message if required and not selected
        if (_hasInteracted && widget.selectedColorId == null && widget.required)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(
                  Icons.error_outline,
                  size: 16,
                  color: AppDesignSystem.error,
                ),
                const SizedBox(width: 6),
                Text(
                  'Please select a color',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppDesignSystem.error,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
