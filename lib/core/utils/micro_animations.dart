import 'package:flutter/material.dart';
import '../design/app_design_system.dart';

/// Micro-animations for interactive elements to enhance user experience
class MicroAnimations {
  
  /// Animated button with hover and tap effects
  static Widget animatedButton({
    required Widget child,
    required VoidCallback? onPressed,
    Duration duration = const Duration(milliseconds: 150),
    double scaleOnTap = 0.95,
    double scaleOnHover = 1.02,
    bool enableHover = true,
    BorderRadius? borderRadius,
    Color? backgroundColor,
    EdgeInsets? padding,
  }) {
    return _AnimatedButtonWidget(
      onPressed: onPressed,
      duration: duration,
      scaleOnTap: scaleOnTap,
      scaleOnHover: scaleOnHover,
      enableHover: enableHover,
      borderRadius: borderRadius,
      backgroundColor: backgroundColor,
      padding: padding,
      child: child,
    );
  }

  /// Animated icon with rotation or scale effect
  static Widget animatedIcon({
    required IconData icon,
    required bool isActive,
    Duration duration = const Duration(milliseconds: 200),
    double size = 24.0,
    Color? color,
    Color? activeColor,
    double rotationAngle = 0.0, // in radians, use pi for 180 degrees
    double scaleActive = 1.2,
  }) {
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeInOutBack,
      child: AnimatedRotation(
        turns: isActive ? rotationAngle / (2 * 3.14159) : 0.0,
        duration: duration,
        child: AnimatedScale(
          scale: isActive ? scaleActive : 1.0,
          duration: duration,
          child: Icon(
            icon,
            size: size,
            color: isActive ? (activeColor ?? AppDesignSystem.primary) : color,
          ),
        ),
      ),
    );
  }

  /// Animated card with hover effect
  static Widget animatedCard({
    required Widget child,
    Duration duration = const Duration(milliseconds: 200),
    double elevation = 2.0,
    double hoverElevation = 8.0,
    Color? color,
    BorderRadius? borderRadius,
    EdgeInsets? padding,
    EdgeInsets? margin,
    VoidCallback? onTap,
    bool enableHover = true,
  }) {
    return _AnimatedCardWidget(
      duration: duration,
      elevation: elevation,
      hoverElevation: hoverElevation,
      color: color,
      borderRadius: borderRadius,
      padding: padding,
      margin: margin,
      onTap: onTap,
      enableHover: enableHover,
      child: child,
    );
  }

  /// Animated list item with slide in effect
  static Widget slideInListItem({
    required Widget child,
    required int index,
    Duration delay = const Duration(milliseconds: 100),
    Duration duration = const Duration(milliseconds: 300),
    Offset begin = const Offset(0.3, 0.0),
    Curve curve = Curves.easeOutCubic,
  }) {
    return TweenAnimationBuilder(
      duration: duration + (delay * index),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      curve: curve,
      builder: (context, double value, child) {
        return Transform.translate(
          offset: Offset(begin.dx * (1 - value), begin.dy * (1 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  /// Animated counter with number transition
  static Widget animatedCounter({
    required int count,
    Duration duration = const Duration(milliseconds: 300),
    TextStyle? textStyle,
    String prefix = '',
    String suffix = '',
  }) {
    return TweenAnimationBuilder<int>(
      duration: duration,
      tween: IntTween(end: count),
      builder: (context, value, child) {
        return Text(
          '$prefix$value$suffix',
          style: textStyle ?? AppDesignSystem.titleMedium,
        );
      },
    );
  }

  /// Animated progress indicator
  static Widget animatedProgress({
    required double progress, // 0.0 to 1.0
    Duration duration = const Duration(milliseconds: 500),
    Color? color,
    Color? backgroundColor,
    double height = 4.0,
    BorderRadius? borderRadius,
  }) {
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeInOut,
      child: LinearProgressIndicator(
        value: progress,
        backgroundColor: backgroundColor ?? AppDesignSystem.surfaceVariant,
        valueColor: AlwaysStoppedAnimation<Color>(
          color ?? AppDesignSystem.primary,
        ),
        minHeight: height,
      ),
    );
  }

  /// Animated toggle switch
  static Widget animatedToggle({
    required bool isOn,
    required ValueChanged<bool> onChanged,
    Duration duration = const Duration(milliseconds: 200),
    Color? activeColor,
    Color? inactiveColor,
    double width = 50.0,
    double height = 30.0,
  }) {
    return _AnimatedToggleWidget(
      isOn: isOn,
      onChanged: onChanged,
      duration: duration,
      activeColor: activeColor ?? AppDesignSystem.primary,
      inactiveColor: inactiveColor ?? AppDesignSystem.outline,
      width: width,
      height: height,
    );
  }

  /// Animated shimmer effect
  static Widget shimmerEffect({
    required Widget child,
    Color? baseColor,
    Color? highlightColor,
    Duration duration = const Duration(milliseconds: 1500),
  }) {
    return TweenAnimationBuilder<double>(
      duration: duration,
      tween: Tween<double>(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                baseColor ?? AppDesignSystem.surfaceVariant,
                highlightColor ?? AppDesignSystem.surface,
                baseColor ?? AppDesignSystem.surfaceVariant,
              ],
              stops: [
                0.0,
                value,
                1.0,
              ],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: child,
    );
  }
}

/// Internal animated button widget
class _AnimatedButtonWidget extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Duration duration;
  final double scaleOnTap;
  final double scaleOnHover;
  final bool enableHover;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final EdgeInsets? padding;

  const _AnimatedButtonWidget({
    required this.child,
    required this.onPressed,
    required this.duration,
    required this.scaleOnTap,
    required this.scaleOnHover,
    required this.enableHover,
    this.borderRadius,
    this.backgroundColor,
    this.padding,
  });

  @override
  State<_AnimatedButtonWidget> createState() => _AnimatedButtonWidgetState();
}

class _AnimatedButtonWidgetState extends State<_AnimatedButtonWidget> {
  bool _isHovered = false;
  bool _isTapped = false;

  @override
  Widget build(BuildContext context) {
    double scale = 1.0;
    if (_isTapped) {
      scale = widget.scaleOnTap;
    } else if (_isHovered && widget.enableHover) {
      scale = widget.scaleOnHover;
    }

    return MouseRegion(
      onEnter: widget.enableHover ? (_) => setState(() => _isHovered = true) : null,
      onExit: widget.enableHover ? (_) => setState(() => _isHovered = false) : null,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isTapped = true),
        onTapUp: (_) => setState(() => _isTapped = false),
        onTapCancel: () => setState(() => _isTapped = false),
        onTap: widget.onPressed,
        child: AnimatedScale(
          scale: scale,
          duration: widget.duration,
          curve: Curves.easeInOut,
          child: AnimatedContainer(
            duration: widget.duration,
            padding: widget.padding ?? const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: widget.backgroundColor ?? AppDesignSystem.primary,
              borderRadius: widget.borderRadius ?? 
                  BorderRadius.circular(AppDesignSystem.radiusMD),
              boxShadow: _isHovered && widget.enableHover
                  ? AppDesignSystem.shadowMD
                  : AppDesignSystem.shadowSM,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Internal animated card widget
class _AnimatedCardWidget extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final double elevation;
  final double hoverElevation;
  final Color? color;
  final BorderRadius? borderRadius;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final VoidCallback? onTap;
  final bool enableHover;

  const _AnimatedCardWidget({
    required this.child,
    required this.duration,
    required this.elevation,
    required this.hoverElevation,
    this.color,
    this.borderRadius,
    this.padding,
    this.margin,
    this.onTap,
    required this.enableHover,
  });

  @override
  State<_AnimatedCardWidget> createState() => _AnimatedCardWidgetState();
}

class _AnimatedCardWidgetState extends State<_AnimatedCardWidget> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: widget.enableHover ? (_) => setState(() => _isHovered = true) : null,
      onExit: widget.enableHover ? (_) => setState(() => _isHovered = false) : null,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: widget.duration,
          margin: widget.margin,
          padding: widget.padding,
          decoration: BoxDecoration(
            color: widget.color ?? AppDesignSystem.surface,
            borderRadius: widget.borderRadius ?? 
                BorderRadius.circular(AppDesignSystem.radiusMD),
            boxShadow: [
              BoxShadow(
                color: AppDesignSystem.primary.withValues(alpha: 0.1),
                blurRadius: _isHovered && widget.enableHover 
                    ? widget.hoverElevation 
                    : widget.elevation,
                offset: Offset(0, _isHovered && widget.enableHover ? 4 : 2),
              ),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Internal animated toggle widget
class _AnimatedToggleWidget extends StatelessWidget {
  final bool isOn;
  final ValueChanged<bool> onChanged;
  final Duration duration;
  final Color activeColor;
  final Color inactiveColor;
  final double width;
  final double height;

  const _AnimatedToggleWidget({
    required this.isOn,
    required this.onChanged,
    required this.duration,
    required this.activeColor,
    required this.inactiveColor,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!isOn),
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeInOut,
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: isOn ? activeColor : inactiveColor,
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: duration,
              curve: Curves.easeInOut,
              alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: height - 4,
                height: height - 4,
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular((height - 4) / 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}