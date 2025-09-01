import 'package:flutter/material.dart';
import '../design/app_design_system.dart';
import '../utils/micro_animations.dart';

/// Modern button system with various styles and animations
class ModernButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final ModernButtonStyle style;
  final ModernButtonSize size;
  final Widget? icon;
  final bool isLoading;
  final bool enableAnimation;
  final double? width;
  final EdgeInsets? padding;

  const ModernButton({
    super.key,
    required this.text,
    this.onPressed,
    this.style = ModernButtonStyle.primary,
    this.size = ModernButtonSize.medium,
    this.icon,
    this.isLoading = false,
    this.enableAnimation = true,
    this.width,
    this.padding,
  });

  const ModernButton.primary({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.enableAnimation = true,
    this.width,
    this.padding,
  }) : style = ModernButtonStyle.primary,
       size = ModernButtonSize.medium;

  const ModernButton.secondary({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.enableAnimation = true,
    this.width,
    this.padding,
  }) : style = ModernButtonStyle.secondary,
       size = ModernButtonSize.medium;

  const ModernButton.outline({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.enableAnimation = true,
    this.width,
    this.padding,
  }) : style = ModernButtonStyle.outline,
       size = ModernButtonSize.medium;

  const ModernButton.ghost({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.enableAnimation = true,
    this.width,
    this.padding,
  }) : style = ModernButtonStyle.ghost,
       size = ModernButtonSize.medium;

  const ModernButton.small({
    super.key,
    required this.text,
    this.onPressed,
    this.style = ModernButtonStyle.primary,
    this.icon,
    this.isLoading = false,
    this.enableAnimation = true,
    this.width,
    this.padding,
  }) : size = ModernButtonSize.small;

  const ModernButton.large({
    super.key,
    required this.text,
    this.onPressed,
    this.style = ModernButtonStyle.primary,
    this.icon,
    this.isLoading = false,
    this.enableAnimation = true,
    this.width,
    this.padding,
  }) : size = ModernButtonSize.large;

  @override
  Widget build(BuildContext context) {
    final isInteractive = onPressed != null && !isLoading;
    final buttonStyle = _getButtonStyle();
    
    Widget button = Container(
      width: width,
      height: _getButtonHeight(),
      padding: padding ?? _getPadding(),
      decoration: BoxDecoration(
        color: buttonStyle.backgroundColor,
        border: buttonStyle.border,
        borderRadius: BorderRadius.circular(buttonStyle.borderRadius),
        gradient: buttonStyle.gradient,
        boxShadow: buttonStyle.boxShadow,
      ),
      child: _buildButtonContent(),
    );

    if (enableAnimation && isInteractive) {
      return MicroAnimations.animatedButton(
        onPressed: onPressed,
        scaleOnTap: 0.95,
        scaleOnHover: 1.02,
        enableHover: AppDesignSystem.supportsHover(context),
        borderRadius: BorderRadius.circular(buttonStyle.borderRadius),
        backgroundColor: Colors.transparent,
        padding: EdgeInsets.zero,
        child: button,
      );
    }

    return GestureDetector(
      onTap: isInteractive ? onPressed : null,
      child: Opacity(
        opacity: isInteractive ? 1.0 : 0.6,
        child: button,
      ),
    );
  }

  Widget _buildButtonContent() {
    if (isLoading) {
      return Center(
        child: SizedBox(
          width: _getIconSize(),
          height: _getIconSize(),
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(_getTextColor()),
          ),
        ),
      );
    }

    if (icon != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          icon!,
          SizedBox(width: AppDesignSystem.spaceSM),
          Text(
            text,
            style: _getTextStyle(),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    }

    return Center(
      child: Text(
        text,
        style: _getTextStyle(),
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
    );
  }

  double _getButtonHeight() {
    switch (size) {
      case ModernButtonSize.small:
        return AppDesignSystem.buttonHeightSM;
      case ModernButtonSize.medium:
        return AppDesignSystem.buttonHeightMD;
      case ModernButtonSize.large:
        return AppDesignSystem.buttonHeightLG;
    }
  }

  EdgeInsets _getPadding() {
    switch (size) {
      case ModernButtonSize.small:
        return const EdgeInsets.symmetric(
          horizontal: AppDesignSystem.spaceMD,
          vertical: AppDesignSystem.spaceSM,
        );
      case ModernButtonSize.medium:
        return const EdgeInsets.symmetric(
          horizontal: AppDesignSystem.spaceLG,
          vertical: AppDesignSystem.spaceMD,
        );
      case ModernButtonSize.large:
        return const EdgeInsets.symmetric(
          horizontal: AppDesignSystem.spaceXL,
          vertical: AppDesignSystem.spaceMD,
        );
    }
  }

  double _getIconSize() {
    switch (size) {
      case ModernButtonSize.small:
        return AppDesignSystem.iconSizeSM;
      case ModernButtonSize.medium:
        return AppDesignSystem.iconSizeMD;
      case ModernButtonSize.large:
        return AppDesignSystem.iconSizeLG;
    }
  }

  TextStyle _getTextStyle() {
    final baseStyle = switch (size) {
      ModernButtonSize.small => AppDesignSystem.bodySmall,
      ModernButtonSize.medium => AppDesignSystem.bodyMedium,
      ModernButtonSize.large => AppDesignSystem.titleMedium,
    };

    return baseStyle.copyWith(
      color: _getTextColor(),
      fontWeight: FontWeight.w600,
    );
  }

  Color _getTextColor() {
    switch (style) {
      case ModernButtonStyle.primary:
        return AppDesignSystem.onPrimary;
      case ModernButtonStyle.secondary:
        return AppDesignSystem.onSurface;
      case ModernButtonStyle.outline:
        return AppDesignSystem.primary;
      case ModernButtonStyle.ghost:
        return AppDesignSystem.primary;
      case ModernButtonStyle.success:
        return Colors.white;
      case ModernButtonStyle.warning:
        return Colors.white;
      case ModernButtonStyle.danger:
        return Colors.white;
    }
  }

  _ButtonStyle _getButtonStyle() {
    switch (style) {
      case ModernButtonStyle.primary:
        return _ButtonStyle(
          backgroundColor: AppDesignSystem.primary,
          borderRadius: AppDesignSystem.radiusMD,
          boxShadow: AppDesignSystem.shadowSM,
        );
      case ModernButtonStyle.secondary:
        return _ButtonStyle(
          backgroundColor: AppDesignSystem.surfaceVariant,
          borderRadius: AppDesignSystem.radiusMD,
          boxShadow: AppDesignSystem.shadowSM,
        );
      case ModernButtonStyle.outline:
        return _ButtonStyle(
          backgroundColor: Colors.transparent,
          border: Border.all(
            color: AppDesignSystem.primary,
            width: 1.5,
          ),
          borderRadius: AppDesignSystem.radiusMD,
        );
      case ModernButtonStyle.ghost:
        return _ButtonStyle(
          backgroundColor: Colors.transparent,
          borderRadius: AppDesignSystem.radiusMD,
        );
      case ModernButtonStyle.success:
        return _ButtonStyle(
          backgroundColor: AppDesignSystem.success,
          borderRadius: AppDesignSystem.radiusMD,
          boxShadow: [
            BoxShadow(
              color: AppDesignSystem.success.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        );
      case ModernButtonStyle.warning:
        return _ButtonStyle(
          backgroundColor: AppDesignSystem.warning,
          borderRadius: AppDesignSystem.radiusMD,
          boxShadow: [
            BoxShadow(
              color: AppDesignSystem.warning.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        );
      case ModernButtonStyle.danger:
        return _ButtonStyle(
          backgroundColor: AppDesignSystem.error,
          borderRadius: AppDesignSystem.radiusMD,
          boxShadow: [
            BoxShadow(
              color: AppDesignSystem.error.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        );
    }
  }
}

/// Modern Icon Button
class ModernIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final ModernButtonStyle style;
  final ModernButtonSize size;
  final bool isLoading;
  final bool enableAnimation;
  final String? tooltip;

  const ModernIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.style = ModernButtonStyle.primary,
    this.size = ModernButtonSize.medium,
    this.isLoading = false,
    this.enableAnimation = true,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final isInteractive = onPressed != null && !isLoading;
    final buttonSize = _getButtonSize();
    final iconSize = _getIconSize();
    
    Widget button = Container(
      width: buttonSize,
      height: buttonSize,
      decoration: BoxDecoration(
        color: _getBackgroundColor(),
        borderRadius: BorderRadius.circular(buttonSize / 2),
        boxShadow: _getBoxShadow(),
      ),
      child: isLoading
          ? Center(
              child: SizedBox(
                width: iconSize * 0.7,
                height: iconSize * 0.7,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(_getIconColor()),
                ),
              ),
            )
          : Icon(
              icon,
              size: iconSize,
              color: _getIconColor(),
            ),
    );

    if (enableAnimation && isInteractive) {
      button = MicroAnimations.animatedButton(
        onPressed: onPressed,
        scaleOnTap: 0.9,
        scaleOnHover: 1.05,
        enableHover: AppDesignSystem.supportsHover(context),
        borderRadius: BorderRadius.circular(buttonSize / 2),
        backgroundColor: Colors.transparent,
        padding: EdgeInsets.zero,
        child: button,
      );
    } else {
      button = GestureDetector(
        onTap: isInteractive ? onPressed : null,
        child: Opacity(
          opacity: isInteractive ? 1.0 : 0.6,
          child: button,
        ),
      );
    }

    if (tooltip != null) {
      return Tooltip(
        message: tooltip!,
        child: button,
      );
    }

    return button;
  }

  double _getButtonSize() {
    switch (size) {
      case ModernButtonSize.small:
        return 32.0;
      case ModernButtonSize.medium:
        return 40.0;
      case ModernButtonSize.large:
        return 48.0;
    }
  }

  double _getIconSize() {
    switch (size) {
      case ModernButtonSize.small:
        return AppDesignSystem.iconSizeSM;
      case ModernButtonSize.medium:
        return AppDesignSystem.iconSizeMD;
      case ModernButtonSize.large:
        return AppDesignSystem.iconSizeLG;
    }
  }

  Color _getBackgroundColor() {
    switch (style) {
      case ModernButtonStyle.primary:
        return AppDesignSystem.primary;
      case ModernButtonStyle.secondary:
        return AppDesignSystem.surfaceVariant;
      case ModernButtonStyle.outline:
        return Colors.transparent;
      case ModernButtonStyle.ghost:
        return AppDesignSystem.surface.withValues(alpha: 0.8);
      case ModernButtonStyle.success:
        return AppDesignSystem.success;
      case ModernButtonStyle.warning:
        return AppDesignSystem.warning;
      case ModernButtonStyle.danger:
        return AppDesignSystem.error;
    }
  }

  Color _getIconColor() {
    switch (style) {
      case ModernButtonStyle.primary:
        return AppDesignSystem.onPrimary;
      case ModernButtonStyle.secondary:
        return AppDesignSystem.onSurface;
      case ModernButtonStyle.outline:
        return AppDesignSystem.primary;
      case ModernButtonStyle.ghost:
        return AppDesignSystem.onSurface;
      case ModernButtonStyle.success:
      case ModernButtonStyle.warning:
      case ModernButtonStyle.danger:
        return Colors.white;
    }
  }

  List<BoxShadow> _getBoxShadow() {
    if (style == ModernButtonStyle.ghost || style == ModernButtonStyle.outline) {
      return [];
    }
    return AppDesignSystem.shadowSM;
  }
}

/// Button styles
enum ModernButtonStyle {
  primary,
  secondary,
  outline,
  ghost,
  success,
  warning,
  danger,
}

/// Button sizes
enum ModernButtonSize {
  small,
  medium,
  large,
}

/// Internal button style data
class _ButtonStyle {
  final Color? backgroundColor;
  final Border? border;
  final double borderRadius;
  final Gradient? gradient;
  final List<BoxShadow>? boxShadow;

  const _ButtonStyle({
    this.backgroundColor,
    this.border,
    required this.borderRadius,
    this.gradient,
    this.boxShadow,
  });
}