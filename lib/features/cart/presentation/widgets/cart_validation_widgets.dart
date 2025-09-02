import 'package:flutter/material.dart';

/// Widget to display cart validation messages (errors and warnings)
class CartValidationMessagesWidget extends StatelessWidget {
  final String? error;
  final List<String> warnings;
  final VoidCallback? onDismissError;
  final VoidCallback? onDismissWarnings;

  const CartValidationMessagesWidget({
    super.key,
    this.error,
    this.warnings = const [],
    this.onDismissError,
    this.onDismissWarnings,
  });

  @override
  Widget build(BuildContext context) {
    if (error == null && warnings.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Error message
          if (error != null) _buildErrorMessage(context),

          // Warning messages
          if (warnings.isNotEmpty) _buildWarningMessages(context),
        ],
      ),
    );
  }

  Widget _buildErrorMessage(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              error!,
              style: TextStyle(
                color: Colors.red.shade700,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
          if (onDismissError != null)
            GestureDetector(
              onTap: onDismissError,
              child: Icon(Icons.close, color: Colors.red.shade700, size: 18),
            ),
        ],
      ),
    );
  }

  Widget _buildWarningMessages(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_outlined,
                color: Colors.orange.shade700,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Notice',
                  style: TextStyle(
                    color: Colors.orange.shade700,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              if (onDismissWarnings != null)
                GestureDetector(
                  onTap: onDismissWarnings,
                  child: Icon(
                    Icons.close,
                    color: Colors.orange.shade700,
                    size: 18,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          ...warnings.map(
            (warning) => Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '• $warning',
                style: TextStyle(color: Colors.orange.shade700, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact version for cart item level validation messages
class CartItemValidationWidget extends StatelessWidget {
  final String? message;
  final bool isError;

  const CartItemValidationWidget({
    super.key,
    this.message,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.isEmpty) {
      return const SizedBox.shrink();
    }

    final color = isError ? Colors.red : Colors.orange;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.shade200, width: 0.5),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.info_outline,
            color: color.shade700,
            size: 14,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              message!,
              style: TextStyle(
                color: color.shade700,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stock indicator widget
class StockIndicatorWidget extends StatelessWidget {
  final int stock;
  final int requestedQuantity;
  final bool showLabel;

  const StockIndicatorWidget({
    super.key,
    required this.stock,
    this.requestedQuantity = 0,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    if (stock <= 0) {
      return _buildIndicator(
        context,
        'Out of Stock',
        Colors.red,
        Icons.inventory_2_outlined,
      );
    }

    if (stock <= 5) {
      return _buildIndicator(
        context,
        'Low Stock ($stock left)',
        Colors.orange,
        Icons.warning_amber_outlined,
      );
    }

    if (stock <= 20) {
      return _buildIndicator(
        context,
        'Limited Stock',
        Colors.green,
        Icons.check_circle_outline,
      );
    }

    return _buildIndicator(
      context,
      'In Stock',
      Colors.green,
      Icons.check_circle,
    );
  }

  Widget _buildIndicator(
    BuildContext context,
    String label,
    Color color,
    IconData icon,
  ) {
    if (!showLabel) {
      return Icon(icon, color: color, size: 16);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
