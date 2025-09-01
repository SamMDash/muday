import 'package:flutter/material.dart';
import '../../core/design/app_design_system.dart';

/// Enhanced error states with contextual messages and better UX
class EnhancedErrorWidget extends StatelessWidget {
  /// Error message to display
  final String message;
  
  /// Callback function for retry button
  final VoidCallback? onRetry;
  
  /// Optional icon to display
  final IconData icon;
  
  /// Error type for contextual styling
  final ErrorType errorType;
  
  /// Additional action button
  final Widget? additionalAction;

  /// Constructor
  const EnhancedErrorWidget({
    super.key,
    required this.message,
    this.onRetry,
    this.icon = Icons.error_outline,
    this.errorType = ErrorType.general,
    this.additionalAction,
  });

  /// Network error constructor
  const EnhancedErrorWidget.network({
    super.key,
    this.message = 'Network connection failed',
    this.onRetry,
    this.additionalAction,
  }) : icon = Icons.wifi_off,
       errorType = ErrorType.network;

  /// Not found error constructor
  const EnhancedErrorWidget.notFound({
    super.key,
    this.message = 'Content not found',
    this.onRetry,
    this.additionalAction,
  }) : icon = Icons.search_off,
       errorType = ErrorType.notFound;

  /// Permission error constructor
  const EnhancedErrorWidget.permission({
    super.key,
    this.message = 'Permission denied',
    this.onRetry,
    this.additionalAction,
  }) : icon = Icons.lock_outline,
       errorType = ErrorType.permission;

  /// Server error constructor
  const EnhancedErrorWidget.server({
    super.key,
    this.message = 'Server error occurred',
    this.onRetry,
    this.additionalAction,
  }) : icon = Icons.server_off,
       errorType = ErrorType.server;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = _getErrorColors();
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Error icon with background
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colors.containerColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colors.primaryColor.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: Icon(
                icon,
                size: 40,
                color: colors.primaryColor,
              ),
            ),
            
            const SizedBox(height: AppDesignSystem.spaceLG),
            
            // Error title
            Text(
              _getErrorTitle(),
              style: AppDesignSystem.titleLarge.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.primaryColor,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: AppDesignSystem.spaceSM),
            
            // Error message
            Text(
              message,
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            
            const SizedBox(height: AppDesignSystem.spaceLG),
            
            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (onRetry != null) ...[
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try Again'),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primaryColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  
                  if (additionalAction != null)
                    const SizedBox(width: AppDesignSystem.spaceMD),
                ],
                
                if (additionalAction != null)
                  additionalAction!,
              ],
            ),
            
            // Helpful tips based on error type
            if (_getHelpfulTip().isNotEmpty) ...[
              const SizedBox(height: AppDesignSystem.spaceLG),
              Container(
                padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
                decoration: BoxDecoration(
                  color: colors.containerColor,
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                  border: Border.all(
                    color: colors.primaryColor.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      size: 20,
                      color: colors.primaryColor,
                    ),
                    const SizedBox(width: AppDesignSystem.spaceSM),
                    Expanded(
                      child: Text(
                        _getHelpfulTip(),
                        style: AppDesignSystem.bodySmall.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getErrorTitle() {
    switch (errorType) {
      case ErrorType.network:
        return 'Connection Problem';
      case ErrorType.notFound:
        return 'Not Found';
      case ErrorType.permission:
        return 'Access Denied';
      case ErrorType.server:
        return 'Server Issue';
      case ErrorType.general:
      default:
        return 'Something Went Wrong';
    }
  }

  String _getHelpfulTip() {
    switch (errorType) {
      case ErrorType.network:
        return 'Check your internet connection and try again';
      case ErrorType.notFound:
        return 'The content you\'re looking for might have been moved or deleted';
      case ErrorType.permission:
        return 'You don\'t have permission to access this content';
      case ErrorType.server:
        return 'Our servers are experiencing issues. Please try again later';
      case ErrorType.general:
      default:
        return '';
    }
  }

  _ErrorColors _getErrorColors() {
    switch (errorType) {
      case ErrorType.network:
        return _ErrorColors(
          primaryColor: AppDesignSystem.warning,
          containerColor: AppDesignSystem.warningContainer,
        );
      case ErrorType.notFound:
        return _ErrorColors(
          primaryColor: AppDesignSystem.info,
          containerColor: AppDesignSystem.infoContainer,
        );
      case ErrorType.permission:
        return _ErrorColors(
          primaryColor: AppDesignSystem.error,
          containerColor: AppDesignSystem.errorContainer,
        );
      case ErrorType.server:
        return _ErrorColors(
          primaryColor: AppDesignSystem.error,
          containerColor: AppDesignSystem.errorContainer,
        );
      case ErrorType.general:
      default:
        return _ErrorColors(
          primaryColor: AppDesignSystem.error,
          containerColor: AppDesignSystem.errorContainer,
        );
    }
  }
}

/// Error types for contextual styling
enum ErrorType {
  general,
  network,
  notFound,
  permission,
  server,
}

/// Helper class for error colors
class _ErrorColors {
  final Color primaryColor;
  final Color containerColor;

  const _ErrorColors({
    required this.primaryColor,
    required this.containerColor,
  });
}

/// Empty state widget for when there's no error but no content
class EmptyStateWidget extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final VoidCallback? onAction;
  final String? actionText;
  final Widget? illustration;

  const EmptyStateWidget({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.onAction,
    this.actionText,
    this.illustration,
  });

  const EmptyStateWidget.noProducts({
    super.key,
    this.title = 'No Products Found',
    this.message = 'We couldn\'t find any products matching your criteria',
    this.onAction,
    this.actionText = 'Browse All Products',
  }) : icon = Icons.shopping_bag_outlined,
       illustration = null;

  const EmptyStateWidget.noWishlist({
    super.key,
    this.title = 'Your Wishlist is Empty',
    this.message = 'Save items you love by tapping the heart icon',
    this.onAction,
    this.actionText = 'Start Shopping',
  }) : icon = Icons.favorite_outline,
       illustration = null;

  const EmptyStateWidget.noCart({
    super.key,
    this.title = 'Your Cart is Empty',
    this.message = 'Add some items to your cart to get started',
    this.onAction,
    this.actionText = 'Start Shopping',
  }) : icon = Icons.shopping_cart_outlined,
       illustration = null;

  const EmptyStateWidget.noRecentlyViewed({
    super.key,
    this.title = 'No Recently Viewed Items',
    this.message = 'Items you view will appear here for quick access',
    this.onAction,
    this.actionText = 'Explore Products',
  }) : icon = Icons.history,
       illustration = null;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Illustration or icon
            if (illustration != null)
              illustration!
            else
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppDesignSystem.surfaceVariant,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 48,
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            
            const SizedBox(height: AppDesignSystem.spaceLG),
            
            // Title
            Text(
              title,
              style: AppDesignSystem.titleLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: AppDesignSystem.spaceSM),
            
            // Message
            Text(
              message,
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            
            // Action button
            if (onAction != null && actionText != null) ...[
              const SizedBox(height: AppDesignSystem.spaceLG),
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceLG,
                    vertical: AppDesignSystem.spaceMD,
                  ),
                ),
                child: Text(actionText!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}