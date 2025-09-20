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
    // isMobile handled inside _BannerContent where needed
    return Container(
      margin: AppDesignSystem.getResponsivePadding(
        context,
      ).copyWith(top: AppDesignSystem.spaceMD, bottom: AppDesignSystem.spaceMD),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            try {
              onTap();
            } catch (e, stack) {
              LoggerService.logError(
                'BannerBase: Error on banner tap',
                error: e,
                stackTrace: stack,
              );
            }
          },
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
          child: _BannerContent(
            title: title,
            subtitle: subtitle,
            buttonBuilder: _buildButton,
            imageUrl: imageUrl,
            backgroundColor: backgroundColor,
            isDark: isDark,
          ),
        ),
      ),
    );
  }

  /// Builds the banner button with error handling for tap events.
  Widget _buildButton(BuildContext context) {
    final isMobile = AppDesignSystem.isMobile(context);
    return Container(
      height:
          isMobile
              ? AppDesignSystem.buttonHeightSM
              : AppDesignSystem.buttonHeight,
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
              LoggerService.logError(
                'BannerBase: Error on button tap',
                error: e,
                stackTrace: stack,
              );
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
                      color:
                          isDark
                              ? AppDesignSystem.onSurface
                              : AppDesignSystem.onPrimary,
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

// Extracted content widget to keep BannerBase small and support animated scale
class _BannerContent extends StatefulWidget {
  final String title;
  final String subtitle;
  final Widget Function(BuildContext) buttonBuilder;
  final String? imageUrl;
  final Color? backgroundColor;
  final bool isDark;

  const _BannerContent({
    required this.title,
    required this.subtitle,
    required this.buttonBuilder,
    this.imageUrl,
    this.backgroundColor,
    this.isDark = false,
  });

  @override
  State<_BannerContent> createState() => _BannerContentState();
}

class _BannerContentState extends State<_BannerContent> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppDesignSystem.isMobile(context);
    final height = AppDesignSystem.getResponsiveValue(
      context,
      mobile: 280.0,
      tablet: 320.0,
      desktop: 360.0,
    );

    return AnimatedScale(
      scale: _pressed ? 0.995 : 1.0,
      duration: AppDesignSystem.animationFast,
      child: Container(
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          color:
              widget.backgroundColor ??
              (widget.isDark
                  ? AppDesignSystem.primary
                  : AppDesignSystem.surface),
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
          boxShadow: AppDesignSystem.shadowMD,
          image:
              widget.imageUrl != null
                  ? DecorationImage(
                    image: NetworkImage(widget.imageUrl!),
                    fit: BoxFit.cover,
                  )
                  : null,
        ),
        child: GestureDetector(
          onTapDown: (_) => _setPressed(true),
          onTapCancel: () => _setPressed(false),
          onTapUp: (_) => _setPressed(false),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
              gradient:
                  widget.imageUrl != null
                      ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.6, 1.0],
                        colors: [
                          Colors.transparent,
                          (widget.isDark ? Colors.black : Colors.white)
                              .withValues(alpha: 0.32),
                          (widget.isDark ? Colors.black : Colors.white)
                              .withValues(alpha: 0.85),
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
                  widget.title,
                  textAlign: TextAlign.center,
                  style: (isMobile
                          ? AppDesignSystem.headlineMedium
                          : AppDesignSystem.displaySmall)
                      .copyWith(
                        color:
                            widget.isDark
                                ? AppDesignSystem.onPrimary
                                : AppDesignSystem.onSurface,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                ),
                SizedBox(height: AppDesignSystem.spaceSM),
                Text(
                  widget.subtitle,
                  textAlign: TextAlign.center,
                  style: (isMobile
                          ? AppDesignSystem.bodyMedium
                          : AppDesignSystem.bodyLarge)
                      .copyWith(
                        color: (widget.isDark
                                ? AppDesignSystem.onPrimary
                                : AppDesignSystem.onSurface)
                            .withValues(alpha: 0.85),
                      ),
                ),
                SizedBox(height: AppDesignSystem.spaceLG),
                widget.buttonBuilder(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
