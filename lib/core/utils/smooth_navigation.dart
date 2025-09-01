import 'package:flutter/material.dart';
import '../design/app_design_system.dart';

/// Enhanced navigation utilities with smooth transitions and animations
class SmoothNavigation {
  
  /// Slide transition from right to left (default)
  static Route<T> slideTransition<T extends Object?>(
    Widget page, {
    RouteSettings? settings,
    Duration duration = const Duration(milliseconds: 300),
    Offset begin = const Offset(1.0, 0.0),
    Offset end = Offset.zero,
    Curve curve = Curves.easeInOutCubic,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final slideAnimation = Tween<Offset>(
          begin: begin,
          end: end,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: curve,
        ));

        return SlideTransition(
          position: slideAnimation,
          child: child,
        );
      },
    );
  }

  /// Fade transition
  static Route<T> fadeTransition<T extends Object?>(
    Widget page, {
    RouteSettings? settings,
    Duration duration = const Duration(milliseconds: 400),
    Curve curve = Curves.easeInOut,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final fadeAnimation = Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: curve,
        ));

        return FadeTransition(
          opacity: fadeAnimation,
          child: child,
        );
      },
    );
  }

  /// Scale transition with fade
  static Route<T> scaleTransition<T extends Object?>(
    Widget page, {
    RouteSettings? settings,
    Duration duration = const Duration(milliseconds: 350),
    double beginScale = 0.8,
    Curve curve = Curves.easeOutBack,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final scaleAnimation = Tween<double>(
          begin: beginScale,
          end: 1.0,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: curve,
        ));

        final fadeAnimation = Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOut,
        ));

        return FadeTransition(
          opacity: fadeAnimation,
          child: ScaleTransition(
            scale: scaleAnimation,
            child: child,
          ),
        );
      },
    );
  }

  /// Rotation transition
  static Route<T> rotationTransition<T extends Object?>(
    Widget page, {
    RouteSettings? settings,
    Duration duration = const Duration(milliseconds: 400),
    double beginRotation = 0.1,
    Curve curve = Curves.easeInOutCubic,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final rotationAnimation = Tween<double>(
          begin: beginRotation,
          end: 0.0,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: curve,
        ));

        final fadeAnimation = Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOut,
        ));

        return FadeTransition(
          opacity: fadeAnimation,
          child: Transform.rotate(
            angle: rotationAnimation.value,
            child: child,
          ),
        );
      },
    );
  }

  /// Custom hero transition for product details
  static Route<T> heroTransition<T extends Object?>(
    Widget page, {
    RouteSettings? settings,
    Duration duration = const Duration(milliseconds: 400),
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        // Combine slide and fade for hero transitions
        final slideAnimation = Tween<Offset>(
          begin: const Offset(0.0, 0.3),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        ));

        final fadeAnimation = Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOut,
        ));

        return FadeTransition(
          opacity: fadeAnimation,
          child: SlideTransition(
            position: slideAnimation,
            child: child,
          ),
        );
      },
    );
  }

  /// Bottom sheet style transition (slide up from bottom)
  static Route<T> bottomSheetTransition<T extends Object?>(
    Widget page, {
    RouteSettings? settings,
    Duration duration = const Duration(milliseconds: 300),
    bool fullscreenDialog = false,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      fullscreenDialog: fullscreenDialog,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final slideAnimation = Tween<Offset>(
          begin: const Offset(0.0, 1.0),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        ));

        return SlideTransition(
          position: slideAnimation,
          child: child,
        );
      },
    );
  }

  /// Navigation methods using the custom transitions
  
  /// Navigate with slide transition
  static Future<T?> pushSlide<T extends Object?>(
    BuildContext context,
    Widget page, {
    Duration? duration,
    Offset? begin,
  }) {
    return Navigator.of(context).push<T>(
      slideTransition<T>(
        page,
        duration: duration ?? AppDesignSystem.durationMedium,
        begin: begin ?? const Offset(1.0, 0.0),
      ),
    );
  }

  /// Navigate with fade transition  
  static Future<T?> pushFade<T extends Object?>(
    BuildContext context,
    Widget page, {
    Duration? duration,
  }) {
    return Navigator.of(context).push<T>(
      fadeTransition<T>(
        page,
        duration: duration ?? AppDesignSystem.durationMedium,
      ),
    );
  }

  /// Navigate with scale transition
  static Future<T?> pushScale<T extends Object?>(
    BuildContext context,
    Widget page, {
    Duration? duration,
    double beginScale = 0.8,
  }) {
    return Navigator.of(context).push<T>(
      scaleTransition<T>(
        page,
        duration: duration ?? AppDesignSystem.durationMedium,
        beginScale: beginScale,
      ),
    );
  }

  /// Navigate with hero-style transition (good for product details)
  static Future<T?> pushHero<T extends Object?>(
    BuildContext context,
    Widget page, {
    Duration? duration,
  }) {
    return Navigator.of(context).push<T>(
      heroTransition<T>(
        page,
        duration: duration ?? AppDesignSystem.durationMedium,
      ),
    );
  }

  /// Navigate with bottom sheet transition
  static Future<T?> pushBottomSheet<T extends Object?>(
    BuildContext context,
    Widget page, {
    Duration? duration,
    bool fullscreenDialog = true,
  }) {
    return Navigator.of(context).push<T>(
      bottomSheetTransition<T>(
        page,
        duration: duration ?? AppDesignSystem.durationMedium,
        fullscreenDialog: fullscreenDialog,
      ),
    );
  }

  /// Replace current page with transition
  static Future<T?> pushReplacementSlide<T extends Object?, TO extends Object?>(
    BuildContext context,
    Widget page, {
    TO? result,
    Duration? duration,
  }) {
    return Navigator.of(context).pushReplacement<T, TO>(
      slideTransition<T>(
        page,
        duration: duration ?? AppDesignSystem.durationMedium,
      ),
      result: result,
    );
  }

  /// Push and remove all previous routes
  static Future<T?> pushAndRemoveUntilSlide<T extends Object?>(
    BuildContext context,
    Widget page,
    RoutePredicate predicate, {
    Duration? duration,
  }) {
    return Navigator.of(context).pushAndRemoveUntil<T>(
      slideTransition<T>(
        page,
        duration: duration ?? AppDesignSystem.durationMedium,
      ),
      predicate,
    );
  }
}

/// Enhanced page transitions for specific use cases
class NavigationTransitions {
  
  /// Smooth back transition
  static void popWithTransition(BuildContext context, {
    Duration duration = const Duration(milliseconds: 200),
  }) {
    Navigator.of(context).pop();
  }

  /// Pop with result and custom timing
  static void popWithResult<T extends Object?>(
    BuildContext context, 
    T result, {
    Duration? delay,
  }) {
    if (delay != null) {
      Future.delayed(delay, () => Navigator.of(context).pop(result));
    } else {
      Navigator.of(context).pop(result);
    }
  }

  /// Show custom modal with smooth transitions
  static Future<T?> showSmoothModal<T extends Object?>(
    BuildContext context,
    Widget child, {
    bool barrierDismissible = true,
    Color? barrierColor,
    String? barrierLabel,
    Duration transitionDuration = const Duration(milliseconds: 300),
  }) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor ?? Colors.black.withValues(alpha: 0.5),
      barrierLabel: barrierLabel,
      transitionDuration: transitionDuration,
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final scaleAnimation = Tween<double>(
          begin: 0.8,
          end: 1.0,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
        ));

        final fadeAnimation = Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOut,
        ));

        return FadeTransition(
          opacity: fadeAnimation,
          child: ScaleTransition(
            scale: scaleAnimation,
            child: child,
          ),
        );
      },
      pageBuilder: (context, animation, secondaryAnimation) {
        return child;
      },
    );
  }

  /// Show smooth bottom sheet
  static Future<T?> showSmoothBottomSheet<T extends Object?>(
    BuildContext context,
    Widget child, {
    bool isScrollControlled = false,
    bool isDismissible = true,
    bool enableDrag = true,
    Color? backgroundColor,
    double? elevation,
    ShapeBorder? shape,
    Clip? clipBehavior,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: backgroundColor,
      elevation: elevation,
      shape: shape ??
          const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppDesignSystem.radiusLG),
            ),
          ),
      clipBehavior: clipBehavior,
      transitionAnimationController: null,
      builder: (context) => child,
    );
  }
}