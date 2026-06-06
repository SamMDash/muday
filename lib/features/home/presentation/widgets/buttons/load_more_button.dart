import 'package:flutter/material.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';

/// LoadMoreButton displays a button to load more items, with loading indicator.
/// Uses LoggerService for error handling.
class LoadMoreButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool hasMore;

  const LoadMoreButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.hasMore = true,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = AppDesignSystem.isMobile(context);
    final isTablet = AppDesignSystem.isTablet(context);
    final isDesktop = AppDesignSystem.isDesktop(context);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 480 : (isTablet ? 360 : 300),
        ),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal:
                isMobile ? AppDesignSystem.spaceSM : AppDesignSystem.spaceMD,
            vertical: AppDesignSystem.spaceXS,
          ),
          child: Semantics(
            button: true,
            enabled: !isLoading,
            label: 'Load more products',
            child: AnimatedSwitcher(
              duration: AppDesignSystem.animationFast,
              child: OutlinedButton(
                key: ValueKey<bool>(isLoading),
                onPressed: (isLoading || !hasMore)
                    ? null
                    : () {
                        try {
                          if (onPressed != null) onPressed!();
                        } catch (e, stack) {
                          LoggerService.logError(
                            'LoadMoreButton: Error on load more',
                            error: e,
                            stackTrace: stack,
                          );
                        }
                      },
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppDesignSystem.surfaceVariant,
                  foregroundColor: AppDesignSystem.primary,
                  side: BorderSide(
                    color: AppDesignSystem.primary.withValues(alpha: 0.12),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusFull,
                    ),
                  ),
                  padding: EdgeInsets.symmetric(
                    vertical: AppDesignSystem.spaceXS,
                    horizontal: AppDesignSystem.spaceMD,
                  ),
                  minimumSize: Size(double.infinity, isMobile ? 34 : 36),
                ),
                child:
                    isLoading
                        ? SizedBox(
                            width: isMobile ? 14 : 16,
                            height: isMobile ? 14 : 16,
                            child: CircularProgressIndicator(
                              color: AppDesignSystem.primary,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            hasMore ? 'Load more' : 'No more products',
                            style: AppDesignSystem.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                              color: hasMore
                                  ? AppDesignSystem.primary
                                  : AppDesignSystem.onSurfaceVariant,
                            ),
                          ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
