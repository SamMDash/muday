import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import '../../services/cart_validation_service.dart';

/// Inline warning widget shown under a cart item if its stock status is invalid.
class CartItemStockWarning extends StatelessWidget {
  final CartItemValidationResult? validationResult;

  const CartItemStockWarning({
    super.key,
    required this.validationResult,
  });

  @override
  Widget build(BuildContext context) {
    if (validationResult == null || (validationResult!.isValid && validationResult!.isVerified)) {
      return const SizedBox.shrink();
    }

    final isUnavailable = validationResult!.isListingUnavailable;
    final isOutOfStock = validationResult!.isOutOfStock;
    final text = !validationResult!.isVerified
        ? 'CURRENT LISTING STATUS COULD NOT BE VERIFIED — RETRY WHEN ONLINE'
        : isUnavailable
            ? 'LISTING NO LONGER AVAILABLE — IT MAY BE PAUSED, UNDER REVIEW, OR REMOVED'
            : isOutOfStock
                ? 'SOLD OR OUT OF STOCK'
                : 'ONLY ${validationResult!.availableStock} LEFT IN STOCK (SAVED: ${validationResult!.item.quantity})';

    final textColor = validationResult!.isUnavailable && validationResult!.isVerified
        ? AppDesignSystem.error
        : AppDesignSystem.warning;
    final containerColor = validationResult!.isUnavailable && validationResult!.isVerified
        ? AppDesignSystem.errorContainer.withValues(alpha: 0.8)
        : AppDesignSystem.warningContainer.withValues(alpha: 0.8);
    final icon = validationResult!.isUnavailable && validationResult!.isVerified
        ? Icons.error_outline_rounded
        : Icons.warning_amber_rounded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: textColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: textColor,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppDesignSystem.labelSmall.copyWith(
                color: textColor,
                fontWeight: FontWeight.w700,
                fontSize: 10,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Alert warning banner displayed at the top of the cart item list when there
/// are stock validation errors.
class CartValidationBanner extends StatelessWidget {
  final CartValidationResult validationResult;
  final VoidCallback? onFixQuantities;

  const CartValidationBanner({
    super.key,
    required this.validationResult,
    this.onFixQuantities,
  });

  @override
  Widget build(BuildContext context) {
    if (validationResult.isValid) {
      return const SizedBox.shrink();
    }

    final hasUnavailable = validationResult.itemResults.any((r) => r.isListingUnavailable);
    final count = validationResult.invalidItems.length;

    final hasUnverified = validationResult.itemResults.any((r) => !r.isVerified);
    final message = hasUnverified
        ? 'Current listing availability could not be verified for some saved items. Their saved details are retained; reconnect and refresh before increasing quantities or contacting sellers.'
        : hasUnavailable
            ? '$count saved listing(s) are no longer publicly available or have a stock issue. Keep them saved, or remove them; contact actions are disabled until a listing is active again.'
            : 'Some saved listings exceed their currently reported stock. Reduce quantities or confirm availability directly with the sellers.';

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.warningContainer.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppDesignSystem.warning.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warning.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppDesignSystem.warning,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.warmBrownDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (onFixQuantities != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.bottomRight,
              child: TextButton.icon(
                onPressed: onFixQuantities,
                icon: Icon(
                  Icons.auto_fix_high_rounded,
                  size: 16,
                  color: AppDesignSystem.warning,
                ),
                label: Text(
                  'Auto-Adjust Quantities',
                  style: AppDesignSystem.labelMedium.copyWith(
                    color: AppDesignSystem.warning,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  backgroundColor: AppDesignSystem.warning.withValues(alpha: 0.1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
