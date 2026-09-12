import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/data/models/attribute_models.dart';

/// Enhanced size selector widget for variant creation with improved UX
///
/// Features:
/// - Chip-based size display with clear selection states
/// - Size grouping by category (optional)
/// - Animated selection transitions
/// - Loading and empty states
/// - Validation feedback with error messages
class EnhancedSizeSelector extends ConsumerStatefulWidget {
  /// The currently selected size ID (null if none selected)
  final String? selectedSizeId;

  /// List of available sizes to display
  final List<dynamic> availableSizes;

  /// Callback when size selection changes
  final ValueChanged<String?> onSizeChanged;

  /// Title for the size selector
  final String title;

  /// Whether the size selection is required
  final bool required;

  /// Helper text to display under the title
  final String? helperText;

  /// Whether sizes are currently loading
  final bool isLoading;

  /// Custom size display builder function
  final String Function(dynamic size)? sizeDisplayBuilder;

  const EnhancedSizeSelector({
    super.key,
    required this.availableSizes,
    required this.onSizeChanged,
    this.selectedSizeId,
    this.title = 'Select Size',
    this.required = true,
    this.helperText,
    this.isLoading = false,
    this.sizeDisplayBuilder,
  });

  @override
  ConsumerState<EnhancedSizeSelector> createState() =>
      _EnhancedSizeSelectorState();
}

class _EnhancedSizeSelectorState extends ConsumerState<EnhancedSizeSelector>
    with SingleTickerProviderStateMixin {
  bool _hasInteracted = false;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  String _getSizeDisplay(dynamic size) {
    if (widget.sizeDisplayBuilder != null) {
      return widget.sizeDisplayBuilder!(size);
    }

    if (size is AttributeValue) {
      return size.displayName.isNotEmpty ? size.displayName : size.value;
    }

    // Default behavior: try to access displayName or name properties
    if (size is Map && size.containsKey('displayName')) {
      return size['displayName'] as String;
    }
    if (size is Map && size.containsKey('name')) {
      return size['name'] as String;
    }

    // Fallback to toString
    return size.toString();
  }

  String _getSizeId(dynamic size) {
    if (size is AttributeValue) {
      return size.id;
    }

    if (size is Map && size.containsKey('id')) {
      return size['id'] as String;
    }
    return size.toString();
  }

  @override
  Widget build(BuildContext context) {
    final isError =
        _hasInteracted && widget.selectedSizeId == null && widget.required;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with title and selection status
        Row(
          children: [
            Icon(
              Icons.straighten_outlined,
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
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ),
                ],
              ),
            ),
            if (widget.selectedSizeId != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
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

        // Size selector content
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: isError ? AppDesignSystem.error : Colors.grey[200]!,
              width: isError ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
            color: Colors.grey[50],
          ),
          padding: const EdgeInsets.all(16),
          child:
              widget.isLoading
                  ? SizedBox(
                    height: 60,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppDesignSystem.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Loading sizes...',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  : widget.availableSizes.isEmpty
                  ? SizedBox(
                    height: 60,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.grey[400],
                            size: 20,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No sizes available for this category',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  : Wrap(
                    spacing: 8,
                    runSpacing: 10,
                    children:
                        widget.availableSizes.map((size) {
                          final sizeId = _getSizeId(size);
                          final sizeDisplay = _getSizeDisplay(size);
                          final isSelected = widget.selectedSizeId == sizeId;

                          return GestureDetector(
                            onTap: () {
                              _hasInteracted = true;
                              widget.onSizeChanged(sizeId);
                              _animationController.forward(from: 0);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color:
                                      isSelected
                                          ? AppDesignSystem.primary
                                          : Colors.grey[300]!,
                                  width: isSelected ? 2 : 1,
                                ),
                                borderRadius: BorderRadius.circular(10),
                                color:
                                    isSelected
                                        ? AppDesignSystem.surfaceContainer
                                        : Colors.white,
                                boxShadow:
                                    isSelected
                                        ? [
                                          BoxShadow(
                                            color: AppDesignSystem.primary
                                                .withValues(alpha: 0.1),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                        : null,
                              ),
                              child: Text(
                                sizeDisplay,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight:
                                      isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                  color:
                                      isSelected
                                          ? AppDesignSystem.primary
                                          : Colors.grey[800],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                  ),
        ),

        // Error message if required and not selected
        if (isError)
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
                  'Please select a size',
                  style: TextStyle(fontSize: 12, color: AppDesignSystem.error),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
