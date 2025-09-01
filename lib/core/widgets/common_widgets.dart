import 'package:flutter/material.dart';
import '../design/app_design_system.dart';

/// Common reusable widgets for consistent UI across the application
/// These widgets implement the design system and provide standardized components

// ===========================================================================
// BUTTONS
// ===========================================================================

/// Primary action button with consistent styling
class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isDisabled;
  final AppButtonSize size;
  final AppButtonVariant variant;
  final Widget? icon;
  final bool fullWidth;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.isDisabled = false,
    this.size = AppButtonSize.medium,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final isInteractive = !isDisabled && !isLoading && onPressed != null;
    
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      height: _getButtonHeight(),
      child: ElevatedButton(
        onPressed: isInteractive ? onPressed : null,
        style: _getButtonStyle(),
        child: isLoading
            ? SizedBox(
                width: AppAppDesignSystem.iconSizeSM,
                height: AppAppDesignSystem.iconSizeSM,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getTextColor(),
                  ),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    icon!,
                    SizedBox(width: AppAppDesignSystem.spaceSM),
                  ],
                  Text(text),
                ],
              ),
      ),
    );
  }

  double _getButtonHeight() {
    switch (size) {
      case AppButtonSize.small:
        return AppAppDesignSystem.buttonHeightSM;
      case AppButtonSize.medium:
        return AppAppDesignSystem.buttonHeightMD;
      case AppButtonSize.large:
        return AppAppDesignSystem.buttonHeightLG;
    }
  }

  ButtonStyle _getButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: _getBackgroundColor(),
      foregroundColor: _getTextColor(),
      disabledBackgroundColor: AppAppDesignSystem.disabled,
      disabledForegroundColor: AppAppDesignSystem.onSurfaceVariant,
      elevation: variant == AppButtonVariant.primary ? 2 : 0,
      shadowColor: AppAppDesignSystem.primary.withValues(alpha: 0.2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppAppDesignSystem.radiusMD),
        side: variant == AppButtonVariant.outline
            ? const BorderSide(color: AppAppDesignSystem.outline)
            : BorderSide.none,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: _getHorizontalPadding(),
        vertical: AppAppDesignSystem.spaceSM,
      ),
    );
  }

  Color _getBackgroundColor() {
    switch (variant) {
      case AppButtonVariant.primary:
        return AppAppDesignSystem.primary;
      case AppButtonVariant.secondary:
        return AppAppDesignSystem.surfaceContainer;
      case AppButtonVariant.outline:
        return Colors.transparent;
      case AppButtonVariant.ghost:
        return Colors.transparent;
    }
  }

  Color _getTextColor() {
    switch (variant) {
      case AppButtonVariant.primary:
        return AppAppDesignSystem.onPrimary;
      case AppButtonVariant.secondary:
      case AppButtonVariant.outline:
      case AppButtonVariant.ghost:
        return AppAppDesignSystem.onSurface;
    }
  }

  double _getHorizontalPadding() {
    switch (size) {
      case AppButtonSize.small:
        return AppAppDesignSystem.spaceMD;
      case AppButtonSize.medium:
        return AppAppDesignSystem.spaceLG;
      case AppButtonSize.large:
        return AppAppDesignSystem.spaceXL;
    }
  }
}

enum AppButtonSize { small, medium, large }
enum AppButtonVariant { primary, secondary, outline, ghost }

// ===========================================================================
// INPUT FIELDS
// ===========================================================================

/// Standardized text input field
class AppTextField extends StatefulWidget {
  final String? label;
  final String? hint;
  final String? errorText;
  final String? helperText;
  final TextEditingController? controller;
  final String? initialValue;
  final bool isRequired;
  final bool isEnabled;
  final bool obscureText;
  final bool autofocus;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final int? maxLength;
  final int? maxLines;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;

  const AppTextField({
    super.key,
    this.label,
    this.hint,
    this.errorText,
    this.helperText,
    this.controller,
    this.initialValue,
    this.isRequired = false,
    this.isEnabled = true,
    this.obscureText = false,
    this.autofocus = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.done,
    this.maxLength,
    this.maxLines = 1,
    this.prefixIcon,
    this.suffixIcon,
    this.onTap,
    this.onChanged,
    this.onSubmitted,
    this.validator,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text.rich(
            TextSpan(
              text: widget.label!,
              style: AppAppDesignSystem.labelMedium,
              children: widget.isRequired
                  ? [
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(color: AppAppDesignSystem.error),
                      ),
                    ]
                  : null,
            ),
          ),
          SizedBox(height: AppAppDesignSystem.spaceSM),
        ],
        TextFormField(
          controller: widget.controller,
          initialValue: widget.initialValue,
          enabled: widget.isEnabled,
          obscureText: _obscureText,
          autofocus: widget.autofocus,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          maxLength: widget.maxLength,
          maxLines: widget.maxLines,
          validator: widget.validator,
          onTap: widget.onTap,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onSubmitted,
          style: AppAppDesignSystem.bodyMedium,
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: AppAppDesignSystem.bodyMedium.copyWith(
              color: AppAppDesignSystem.onSurfaceVariant,
            ),
            errorText: widget.errorText,
            helperText: widget.helperText,
            prefixIcon: widget.prefixIcon,
            suffixIcon: _buildSuffixIcon(),
            counterText: widget.maxLength != null ? null : '',
            filled: true,
            fillColor: AppAppDesignSystem.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppAppDesignSystem.radiusMD),
              borderSide: const BorderSide(color: AppAppDesignSystem.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppAppDesignSystem.radiusMD),
              borderSide: const BorderSide(color: AppAppDesignSystem.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppAppDesignSystem.radiusMD),
              borderSide: const BorderSide(
                color: AppAppDesignSystem.primary,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppAppDesignSystem.radiusMD),
              borderSide: const BorderSide(color: AppAppDesignSystem.error),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppAppDesignSystem.spaceMD,
              vertical: AppAppDesignSystem.spaceSM,
            ),
          ),
        ),
      ],
    );
  }

  Widget? _buildSuffixIcon() {
    if (widget.obscureText) {
      return IconButton(
        icon: Icon(
          _obscureText ? Icons.visibility : Icons.visibility_off,
          color: AppAppDesignSystem.onSurfaceVariant,
          size: AppAppDesignSystem.iconSizeMD,
        ),
        onPressed: () {
          setState(() {
            _obscureText = !_obscureText;
          });
        },
      );
    }
    return widget.suffixIcon;
  }
}

// ===========================================================================
// CARDS
// ===========================================================================

/// Standard card component with consistent styling
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final List<BoxShadow>? boxShadow;
  final BorderRadius? borderRadius;
  final Border? border;
  final VoidCallback? onTap;
  final bool isInteractive;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.boxShadow,
    this.borderRadius,
    this.border,
    this.onTap,
    this.isInteractive = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget card = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppAppDesignSystem.surface,
        borderRadius: borderRadius ?? 
            BorderRadius.circular(AppAppDesignSystem.radiusLG),
        boxShadow: boxShadow ?? AppAppDesignSystem.shadowSM,
        border: border,
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(AppAppDesignSystem.spaceMD),
        child: child,
      ),
    );

    if (onTap != null || isInteractive) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius ?? 
              BorderRadius.circular(AppAppDesignSystem.radiusLG),
          child: card,
        ),
      );
    }

    return card;
  }
}

// ===========================================================================
// LOADING STATES
// ===========================================================================

/// Standardized loading indicator
class AppLoading extends StatelessWidget {
  final String? message;
  final double? size;
  final Color? color;

  const AppLoading({
    super.key,
    this.message,
    this.size,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size ?? AppAppDesignSystem.iconSize2XL,
            height: size ?? AppAppDesignSystem.iconSize2XL,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(
                color ?? AppAppDesignSystem.primary,
              ),
            ),
          ),
          if (message != null) ...[
            SizedBox(height: AppAppDesignSystem.spaceMD),
            Text(
              message!,
              style: AppAppDesignSystem.bodyMedium.copyWith(
                color: AppAppDesignSystem.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

/// Skeleton loading placeholder
class AppSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const AppSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
  });

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppAppDesignSystem.durationMedium,
      vsync: this,
    );
    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: AppAppDesignSystem.surfaceContainer
                .withValues(alpha: _animation.value),
            borderRadius: widget.borderRadius ??
                BorderRadius.circular(AppAppDesignSystem.radiusSM),
          ),
        );
      },
    );
  }
}

// ===========================================================================
// EMPTY STATES
// ===========================================================================

/// Standardized empty state component
class AppEmptyState extends StatelessWidget {
  final String title;
  final String? description;
  final Widget? icon;
  final String? actionText;
  final VoidCallback? onAction;

  const AppEmptyState({
    super.key,
    required this.title,
    this.description,
    this.icon,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppAppDesignSystem.spaceXL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              icon!,
              SizedBox(height: AppAppDesignSystem.spaceLG),
            ],
            Text(
              title,
              style: AppAppDesignSystem.headlineSmall,
              textAlign: TextAlign.center,
            ),
            if (description != null) ...[
              SizedBox(height: AppAppDesignSystem.spaceSM),
              Text(
                description!,
                style: AppAppDesignSystem.bodyMedium.copyWith(
                  color: AppAppDesignSystem.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionText != null && onAction != null) ...[
              SizedBox(height: AppAppDesignSystem.spaceLG),
              AppButton(
                text: actionText!,
                onPressed: onAction,
                variant: AppButtonVariant.outline,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// SPACING HELPERS
// ===========================================================================

/// Consistent spacing widgets
class AppSpacing {
  static const Widget xs = SizedBox(
    width: AppAppDesignSystem.spaceXS,
    height: AppAppDesignSystem.spaceXS,
  );
  
  static const Widget sm = SizedBox(
    width: AppAppDesignSystem.spaceSM,
    height: AppAppDesignSystem.spaceSM,
  );
  
  static const Widget md = SizedBox(
    width: AppAppDesignSystem.spaceMD,
    height: AppAppDesignSystem.spaceMD,
  );
  
  static const Widget lg = SizedBox(
    width: AppAppDesignSystem.spaceLG,
    height: AppAppDesignSystem.spaceLG,
  );
  
  static const Widget xl = SizedBox(
    width: AppAppDesignSystem.spaceXL,
    height: AppAppDesignSystem.spaceXL,
  );

  static Widget custom(double size) => SizedBox(width: size, height: size);
  static Widget width(double width) => SizedBox(width: width);
  static Widget height(double height) => SizedBox(height: height);
}

// ===========================================================================
// RESPONSIVE HELPERS
// ===========================================================================

/// Responsive layout builder
class AppResponsive extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;

  const AppResponsive({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AppAppDesignSystem.breakpointDesktop) {
          return desktop ?? tablet ?? mobile;
        } else if (constraints.maxWidth >= AppAppDesignSystem.breakpointTablet) {
          return tablet ?? mobile;
        } else {
          return mobile;
        }
      },
    );
  }
}
