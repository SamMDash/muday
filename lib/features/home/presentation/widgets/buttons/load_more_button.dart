import 'package:flutter/material.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';

/// LoadMoreButton displays a button to load more items, with loading indicator.
/// Uses LoggerService for error handling.
class LoadMoreButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;

  const LoadMoreButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = AppDesignSystem.isMobile(context);
    final isTablet = AppDesignSystem.isTablet(context);
    final isDesktop = AppDesignSystem.isDesktop(context);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 800 : (isTablet ? 600 : double.infinity),
        ),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppDesignSystem.spaceLG,
            vertical:
                isMobile ? AppDesignSystem.spaceMD : AppDesignSystem.spaceLG,
          ),
          child: Semantics(
            button: true,
            enabled: !isLoading,
            label: 'Load more products',
            child: AnimatedSwitcher(
              duration: AppDesignSystem.animationFast,
              child: ElevatedButton(
                key: ValueKey<bool>(isLoading),
                onPressed:
                    isLoading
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppDesignSystem.primary,
                  disabledBackgroundColor: AppDesignSystem.surfaceVariant,
                  foregroundColor: AppDesignSystem.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusFull,
                    ),
                  ),
                  padding: EdgeInsets.symmetric(
                    vertical:
                        isMobile
                            ? AppDesignSystem.spaceMD
                            : AppDesignSystem.spaceLG,
                  ),
                  minimumSize: Size(double.infinity, isMobile ? 48 : 56),
                ),
                child:
                    isLoading
                        ? SizedBox(
                          width: isMobile ? 20 : 24,
                          height: isMobile ? 20 : 24,
                          child: CircularProgressIndicator(
                            color: AppDesignSystem.onPrimary,
                            strokeWidth: isMobile ? 2 : 3,
                          ),
                        )
                        : Text(
                          "Load more",
                          style: AppDesignSystem.bodyLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppDesignSystem.onPrimary,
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
