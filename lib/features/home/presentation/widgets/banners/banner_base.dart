import 'package:flutter/material.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';

/// BannerBase is a reusable base widget for promotional banners.
/// Uses AppDesignSystem for design and LoggerService for error handling.
class BannerBase extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onTap;
  final String? imageUrl;
  final Color? backgroundColor;
  final bool isDark;

  const BannerBase({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onTap,
    this.imageUrl,
    this.backgroundColor,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = AppDesignSystem.isMobile(context);
    return Container(
      margin: AppDesignSystem.getResponsivePadding(context).copyWith(
        top: AppDesignSystem.spaceMD,
        bottom: AppDesignSystem.spaceMD,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            try {
              onTap();
            } catch (e, stack) {
              LoggerService.logError('BannerBase: Error on banner tap', error: e, stackTrace: stack);
            }
          },
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
          child: Container(
            width: double.infinity,
            height: AppDesignSystem.getResponsiveValue(
              context,
              mobile: 280,
              tablet: 320,
              desktop: 360,
            ),
            decoration: BoxDecoration(
              color: backgroundColor ?? 
                     (isDark ? AppDesignSystem.primary : AppDesignSystem.surface),
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
              boxShadow: AppDesignSystem.shadowMD,
              image: imageUrl != null
                  ? DecorationImage(
                      image: NetworkImage(imageUrl!),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                        (isDark ? Colors.black : Colors.white).withValues(alpha: 0.7),
                        BlendMode.overlay,
                      ),
                    )
                  : null,
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                gradient: imageUrl != null
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,                        colors: [
                          Colors.transparent,
                          (isDark ? Colors.black : Colors.white).withValues(alpha: 0.8),
                        ],
                      )
                    : null,
              ),
              padding: EdgeInsets.all(
                AppDesignSystem.getResponsiveValue(
                  context,
                  mobile: AppDesignSystem.spaceLG,
                  tablet: AppDesignSystem.spaceXL,
                  desktop: AppDesignSystem.space2XL,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: (isMobile 
                        ? AppDesignSystem.headlineMedium 
                        : AppDesignSystem.displaySmall)
                        .copyWith(
                      color: _getTextColor(),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(height: AppDesignSystem.spaceSM),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: (isMobile 
                        ? AppDesignSystem.bodyMedium 
                        : AppDesignSystem.bodyLarge)                        .copyWith(
                      color: _getTextColor().withValues(alpha: 0.8),
                    ),
                  ),
                  SizedBox(height: AppDesignSystem.spaceLG),
                  _buildButton(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getTextColor() {
    if (imageUrl != null) {
      return isDark ? AppDesignSystem.onPrimary : AppDesignSystem.onBackground;
    }
    return isDark ? AppDesignSystem.onPrimary : AppDesignSystem.onSurface;
  }

  /// Builds the banner button with error handling for tap events.
  Widget _buildButton(BuildContext context) {
    final isMobile = AppDesignSystem.isMobile(context);
    return Container(
      height: isMobile ? AppDesignSystem.buttonHeightSM : AppDesignSystem.buttonHeight,
      decoration: BoxDecoration(
        color: isDark ? AppDesignSystem.background : AppDesignSystem.primary,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
        boxShadow: AppDesignSystem.shadowSM,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            try {
              onTap();
            } catch (e, stack) {
              LoggerService.logError('BannerBase: Error on button tap', error: e, stackTrace: stack);
            }
          },
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.getResponsiveValue(
                context,
                mobile: AppDesignSystem.spaceLG,
                tablet: AppDesignSystem.spaceXL,
                desktop: AppDesignSystem.space2XL,
              ),
            ),
            child: Center(
              child: Text(
                buttonText,
                style: (isMobile 
                    ? AppDesignSystem.labelMedium 
                    : AppDesignSystem.labelLarge)
                    .copyWith(
                  color: isDark ? AppDesignSystem.onSurface : AppDesignSystem.onPrimary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
