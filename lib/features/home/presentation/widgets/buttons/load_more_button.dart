import 'package:flutter/material.dart';
import 'package:zemen/core/utils/responsive_layout.dart';
import 'package:zemen/shared/services/logger_service.dart';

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
    final isMobile = context.isMobile;
    final isTablet = context.isTablet;
    final isDesktop = context.isDesktop;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 800 : (isTablet ? 600 : double.infinity),
        ),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: ResponsiveLayout.getHorizontalPadding(context).left, 
            vertical: isMobile ? 24 : 32
          ),
          child: ElevatedButton(
            onPressed: isLoading ? null : () {
              try {
                if (onPressed != null) onPressed!();
              } catch (e, stack) {
                LoggerService.logError('LoadMoreButton: Error on load more', error: e, stackTrace: stack);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              disabledBackgroundColor: Colors.grey,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              padding: EdgeInsets.symmetric(
                vertical: isMobile ? 16 : 20
              ),
              minimumSize: Size(double.infinity, isMobile ? 50 : 60),
            ),
            child: isLoading 
              ? SizedBox(
                  width: isMobile ? 20 : 24, 
                  height: isMobile ? 20 : 24, 
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: isMobile ? 2 : 3,
                  ),
                ) 
              : Text(
                  "Load more",
                  style: TextStyle(
                    fontSize: context.responsiveFontSize(16),
                    fontWeight: FontWeight.bold,
                  ),
                ),
          ),
        ),
      ),
    );
  }
}