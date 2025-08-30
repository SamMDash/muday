import 'package:flutter/material.dart';
import '../../constants/design_system.dart';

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
    final isMobile = DesignSystem.isMobile(context);

    return Container(
      margin: DesignSystem.getResponsivePadding(
        context,
      ).copyWith(top: DesignSystem.spaceMD, bottom: DesignSystem.spaceMD),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DesignSystem.radiusLG),
          child: Container(
            width: double.infinity,
            height: DesignSystem.getResponsiveValue(
              context,
              mobile: 280,
              tablet: 320,
              desktop: 360,
            ),
            decoration: BoxDecoration(
              color:
                  backgroundColor ??
                  (isDark ? DesignSystem.primary : DesignSystem.surface),
              borderRadius: BorderRadius.circular(DesignSystem.radiusLG),
              boxShadow: DesignSystem.shadowMD,
              image: imageUrl != null
                  ? DecorationImage(
                      image: NetworkImage(imageUrl!),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                        (isDark ? Colors.black : Colors.white).withValues(
                          alpha: 0.7,
                        ),
                        BlendMode.overlay,
                      ),
                    )
                  : null,
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(DesignSystem.radiusLG),
                gradient: imageUrl != null
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          (isDark ? Colors.black : Colors.white).withValues(
                            alpha: 0.8,
                          ),
                        ],
                      )
                    : null,
              ),
              padding: EdgeInsets.all(
                DesignSystem.getResponsiveValue(
                  context,
                  mobile: DesignSystem.spaceLG,
                  tablet: DesignSystem.spaceXL,
                  desktop: DesignSystem.space2XL,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style:
                        (isMobile
                                ? DesignSystem.headlineMedium
                                : DesignSystem.displaySmall)
                            .copyWith(
                              color: _getTextColor(),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                  ),
                  SizedBox(height: DesignSystem.spaceSM),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style:
                        (isMobile
                                ? DesignSystem.bodyMedium
                                : DesignSystem.bodyLarge)
                            .copyWith(
                              color: _getTextColor().withValues(alpha: 0.8),
                            ),
                  ),
                  SizedBox(height: DesignSystem.spaceLG),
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
      return isDark ? DesignSystem.onPrimary : DesignSystem.onBackground;
    }
    return isDark ? DesignSystem.onPrimary : DesignSystem.onSurface;
  }

  Widget _buildButton(BuildContext context) {
    final isMobile = DesignSystem.isMobile(context);

    return Container(
      height: isMobile
          ? DesignSystem.buttonHeightSM
          : DesignSystem.buttonHeight,
      decoration: BoxDecoration(
        color: isDark ? DesignSystem.background : DesignSystem.primary,
        borderRadius: BorderRadius.circular(DesignSystem.radiusFull),
        boxShadow: DesignSystem.shadowSM,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DesignSystem.radiusFull),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: DesignSystem.getResponsiveValue(
                context,
                mobile: DesignSystem.spaceLG,
                tablet: DesignSystem.spaceXL,
                desktop: DesignSystem.space2XL,
              ),
            ),
            child: Center(
              child: Text(
                buttonText,
                style:
                    (isMobile
                            ? DesignSystem.labelMedium
                            : DesignSystem.labelLarge)
                        .copyWith(
                          color: isDark
                              ? DesignSystem.onSurface
                              : DesignSystem.onPrimary,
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
